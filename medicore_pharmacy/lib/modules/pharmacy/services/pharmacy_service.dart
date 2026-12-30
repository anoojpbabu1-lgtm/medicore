import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/pharmacy_order_model.dart';

class PharmacyService {
  PharmacyService._();
  static final PharmacyService instance = PharmacyService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<PharmacyProfile?> watchPharmacyProfile(String uid) {
    return _db.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return PharmacyProfile.fromDoc(doc);
    });
  }

  Future<void> setStoreOpen(String uid, bool isOpen) async {
    await _db.collection('users').doc(uid).update({
      'isStoreOpen': isOpen,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Streams orders belonging to this pharmacy (matching UID or pharmacy name).
  Stream<List<PharmacyOrderRecord>> watchOrders({
    required String pharmacyUid,
    required String pharmacyName,
  }) {
    final normalizedName = pharmacyName.trim().toLowerCase();
    return _db.collection('orders').snapshots().map((snap) {
      final list = snap.docs
          .map(PharmacyOrderRecord.fromDoc)
          .where((o) {
            if (o.pharmacyId == pharmacyUid) return true;
            if (normalizedName.isNotEmpty &&
                o.pharmacyName.trim().toLowerCase() == normalizedName) {
              return true;
            }
            return false;
          })
          .toList();
      list.sort((a, b) {
        final aTime = a.createdAt;
        final bTime = b.createdAt;
        if (aTime != null && bTime != null) return bTime.compareTo(aTime);
        return b.id.compareTo(a.id);
      });
      return list;
    });
  }

  Future<void> acceptOrder(
    PharmacyOrderRecord order, {
    bool verifyRx = false,
  }) async {
    final updates = <String, dynamic>{
      'status': 'Confirmed',
      'stageIndex': 1,
      'estimatedDeliveryLabel': '18-22 mins',
      'acceptedAt': FieldValue.serverTimestamp(),
    };
    if (verifyRx || order.needsRx) {
      updates['rxStatus'] = 'approved';
      updates['rxVerifiedAt'] = FieldValue.serverTimestamp();
    }
    await _db.collection('orders').doc(order.id).update(updates);

    await _createNotification(
      recipientUid: order.customerUid,
      title: 'Order #${order.id} Accepted',
      body: '${order.pharmacyName} confirmed your order and is preparing it.',
      type: 'order',
      orderId: order.id,
    );
  }

  Future<void> declineOrder(
    PharmacyOrderRecord order, {
    String reason = 'Items unavailable at pharmacy',
  }) async {
    final updates = <String, dynamic>{
      'status': 'Cancelled',
      'estimatedDeliveryLabel': 'Cancelled',
      'declineReason': reason,
      'cancelledAt': FieldValue.serverTimestamp(),
    };
    if (order.paymentStatus == 'Paid') {
      updates['paymentStatus'] = 'Refunded';
    }
    await _db.collection('orders').doc(order.id).update(updates);

    await _createNotification(
      recipientUid: order.customerUid,
      title: 'Order #${order.id} Declined',
      body: '${order.pharmacyName} could not fulfill this order: $reason',
      type: 'order',
      orderId: order.id,
    );
  }

  // --- Phase 2: Prescription Verification ---

  Future<void> verifyPrescription({
    required PharmacyOrderRecord order,
    required String pharmacyUid,
    required String decision, // 'approved', 'rejected', 'reupload_requested'
    String? reason,
  }) async {
    final orderRef = _db.collection('orders').doc(order.id);
    final updates = <String, dynamic>{
      'rxStatus': decision,
      'rxVerifiedBy': pharmacyUid,
      'rxVerifiedAt': FieldValue.serverTimestamp(),
    };

    if (decision == 'approved') {
      updates['status'] = 'Confirmed';
      updates['stageIndex'] = 1;
      updates['estimatedDeliveryLabel'] = '18-22 mins';
      updates['rxRejectionReason'] = FieldValue.delete();
    } else if (decision == 'rejected') {
      updates['status'] = 'Cancelled';
      updates['rxRejectionReason'] = reason ?? 'Prescription could not be verified.';
      if (order.paymentStatus == 'Paid') {
        updates['paymentStatus'] = 'Refunded';
      }
    } else if (decision == 'reupload_requested') {
      updates['rxRejectionReason'] =
          reason ?? 'Please upload a clearer prescription photo.';
    }

    await orderRef.update(updates);

    // Record verification log in `prescriptions` collection if applicable.
    final rxId = order.attachedPrescriptionId ?? 'rx_${order.id}';
    await _db.collection('prescriptions').doc(rxId).set({
      'id': rxId,
      'orderId': order.id,
      'pharmacyId': pharmacyUid,
      'customerUid': order.customerUid,
      'verificationStatus': decision,
      'rejectionReason': reason,
      'verifiedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final notifTitle = switch (decision) {
      'approved' => 'Prescription Approved (#${order.id})',
      'rejected' => 'Prescription Rejected (#${order.id})',
      _ => 'New Prescription Requested (#${order.id})',
    };
    final notifBody = switch (decision) {
      'approved' =>
        '${order.pharmacyName} verified your prescription and is preparing your medicines.',
      'rejected' =>
        '${order.pharmacyName} rejected your prescription: ${reason ?? 'Invalid or unclear Rx'}.',
      _ =>
        '${order.pharmacyName} requested a new prescription upload: ${reason ?? 'Unclear image'}.',
    };

    await _createNotification(
      recipientUid: order.customerUid,
      title: notifTitle,
      body: notifBody,
      type: 'rx',
      orderId: order.id,
    );
  }

  // --- Phase 2: Order Preparation ---

  Future<void> updatePreparationChecklist({
    required String orderId,
    required Map<String, bool> checklist,
    required bool sealAndInvoiceChecked,
  }) async {
    await _db.collection('orders').doc(orderId).update({
      'status': 'Preparing',
      'preparationChecklist': checklist,
      'sealAndInvoiceChecked': sealAndInvoiceChecked,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markMedicineUnavailable({
    required PharmacyOrderRecord order,
    required String medicineName,
  }) async {
    await _db.collection('orders').doc(order.id).update({
      'unavailableItems': FieldValue.arrayUnion([medicineName]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await _createNotification(
      recipientUid: order.customerUid,
      title: 'Stock Update (#${order.id})',
      body: '$medicineName is currently unavailable at ${order.pharmacyName}.',
      type: 'order',
      orderId: order.id,
    );
  }

  Future<void> markReadyForPickup(PharmacyOrderRecord order) async {
    await _db.collection('orders').doc(order.id).update({
      'status': 'Ready for Pickup',
      'stageIndex': 2,
      'estimatedDeliveryLabel': '15-18 mins',
      'readyForPickupAt': FieldValue.serverTimestamp(),
    });

    await _createNotification(
      recipientUid: order.customerUid,
      title: 'Order #${order.id} Ready for Pickup',
      body: '${order.pharmacyName} has packed and sealed your order.',
      type: 'order',
      orderId: order.id,
    );
  }

  // --- Phase 2: Delivery Agent Assignment & Chat ---

  Stream<List<DeliveryAgentSummary>> watchAvailableAgents() {
    return _db
        .collection('users')
        .where('role', whereIn: ['delivery_partner', 'delivery'])
        .snapshots()
        .map((snap) {
          final agents = snap.docs
              .where((d) =>
                  (d.data()['approvalStatus'] as String?) == 'approved' &&
                  d.data()['blocked'] != true)
              .map(DeliveryAgentSummary.fromDoc)
              .toList();
          agents.sort((a, b) {
            if (a.isOnline != b.isOnline) return a.isOnline ? -1 : 1;
            return b.rating.compareTo(a.rating);
          });
          return agents;
        });
  }

  /// Atomically assigns a delivery partner using a Firestore transaction.
  Future<String> assignDeliveryAgent({
    required PharmacyOrderRecord order,
    required DeliveryAgentSummary agent,
  }) async {
    final otp = (1000 + Random.secure().nextInt(9000)).toString();
    final orderRef = _db.collection('orders').doc(order.id);

    await _db.runTransaction((tx) async {
      final snap = await tx.get(orderRef);
      if (!snap.exists) {
        throw Exception('Order #${order.id} no longer exists.');
      }
      final data = snap.data()!;
      final existingUid = (data['deliveryPartnerUid'] as String?) ?? '';
      if (existingUid.isNotEmpty && existingUid != agent.uid) {
        throw Exception(
          'This order is already assigned to ${data['deliveryPartnerName'] ?? 'another partner'}.',
        );
      }
      tx.update(orderRef, {
        'deliveryPartnerUid': agent.uid,
        'deliveryPartnerName': agent.name,
        'deliveryPartnerPhone': agent.phone,
        'handoverOtp': otp,
        'deliveryStatus': 'assigned',
        'assignedAt': FieldValue.serverTimestamp(),
      });
    });

    await _createNotification(
      recipientUid: agent.uid,
      title: 'New Delivery Assigned (#${order.id})',
      body: 'Pickup from ${order.pharmacyName} → ${order.customerName}.',
      type: 'delivery',
      orderId: order.id,
    );

    return otp;
  }

  Future<void> pingAgentReady(PharmacyOrderRecord order) async {
    final agentUid = order.deliveryPartnerUid;
    if (agentUid == null || agentUid.isEmpty) return;
    await _createNotification(
      recipientUid: agentUid,
      title: 'Order #${order.id} Ready at Counter',
      body:
          '${order.pharmacyName} says your pickup is packed and ready. OTP: ${order.handoverOtp ?? ''}',
      type: 'delivery',
      orderId: order.id,
    );
  }

  Stream<List<OrderChatMessage>> watchOrderChat(String orderId) {
    return _db
        .collection('order_chats')
        .doc(orderId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map(OrderChatMessage.fromDoc).toList());
  }

  Future<void> sendChatMessage({
    required String orderId,
    required String senderUid,
    required String senderName,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    await _db
        .collection('order_chats')
        .doc(orderId)
        .collection('messages')
        .add({
      'senderUid': senderUid,
      'senderRole': 'pharmacy',
      'senderName': senderName,
      'text': trimmed,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Map<String, dynamic>>> watchNotifications(String uid) {
    return _db
        .collection('notifications')
        .where('recipientUid', isEqualTo: uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) {
        final data = d.data();
        return <String, dynamic>{
          'id': d.id,
          ...data,
        };
      }).toList();
      list.sort((a, b) {
        final aTs = a['createdAt'];
        final bTs = b['createdAt'];
        if (aTs is Timestamp && bTs is Timestamp) {
          return bTs.compareTo(aTs);
        }
        return 0;
      });
      return list;
    });
  }

  Future<void> markNotificationRead(String notifId) async {
    await _db.collection('notifications').doc(notifId).update({
      'isRead': true,
    });
  }

  Stream<List<Map<String, dynamic>>> watchInventory(String pharmacyUid) {
    return _db
        .collection('users')
        .doc(pharmacyUid)
        .collection('inventory')
        .orderBy('name')
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => <String, dynamic>{'id': d.id, ...d.data()})
            .toList());
  }

  Future<void> addInventoryItem({
    required String pharmacyUid,
    required String name,
    required int stock,
    required double price,
    required String expiry,
  }) async {
    await _db
        .collection('users')
        .doc(pharmacyUid)
        .collection('inventory')
        .add({
      'name': name.trim(),
      'stock': stock,
      'price': price,
      'expiry': expiry.trim().isEmpty ? '-' : expiry.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateInventoryStock({
    required String pharmacyUid,
    required String itemId,
    required int stock,
  }) async {
    await _db
        .collection('users')
        .doc(pharmacyUid)
        .collection('inventory')
        .doc(itemId)
        .update({
      'stock': stock,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteInventoryItem({
    required String pharmacyUid,
    required String itemId,
  }) async {
    await _db
        .collection('users')
        .doc(pharmacyUid)
        .collection('inventory')
        .doc(itemId)
        .delete();
  }

  Future<void> _createNotification({
    required String recipientUid,
    required String title,
    required String body,
    required String type,
    required String orderId,
  }) async {
    if (recipientUid.isEmpty) return;
    await _db.collection('notifications').add({
      'recipientUid': recipientUid,
      'title': title,
      'body': body,
      'type': type,
      'orderId': orderId,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
