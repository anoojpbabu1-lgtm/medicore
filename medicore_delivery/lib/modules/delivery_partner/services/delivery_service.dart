import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/delivery_models.dart';

class DeliveryService {
  DeliveryService._();
  static final DeliveryService instance = DeliveryService._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<DeliveryPartnerProfile?> watchProfile(String uid) {
    return _db.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return DeliveryPartnerProfile.fromDoc(doc);
    });
  }

  Future<void> setOnlineStatus(String uid, bool isOnline) async {
    await _db.collection('users').doc(uid).update({
      'isOnline': isOnline,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updatePartnerLocation({
    required String uid,
    required double latitude,
    required double longitude,
    String? orderId,
  }) async {
    await _db.collection('users').doc(uid).update({
      'latitude': latitude,
      'longitude': longitude,
      'locationUpdatedAt': FieldValue.serverTimestamp(),
    });
    if (orderId != null && orderId.isNotEmpty) {
      await _db.collection('orders').doc(orderId).update({
        'deliveryPartnerLat': latitude,
        'deliveryPartnerLng': longitude,
        'locationUpdatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  /// Streams orders assigned to this partner OR unassigned orders Ready for Pickup.
  /// Uses two filtered queries so Firestore security rules are satisfied.
  Stream<List<DeliveryOrderRecord>> watchOrders(String partnerUid) {
    final controller = StreamController<List<DeliveryOrderRecord>>();
    final Map<String, DeliveryOrderRecord> assignedMap = {};
    final Map<String, DeliveryOrderRecord> readyMap = {};

    void emit() {
      final merged = <String, DeliveryOrderRecord>{
        ...readyMap,
        ...assignedMap,
      };
      final list = merged.values.toList()
        ..sort((a, b) {
          final aTime = a.createdAt;
          final bTime = b.createdAt;
          if (aTime != null && bTime != null) return bTime.compareTo(aTime);
          return b.id.compareTo(a.id);
        });
      if (!controller.isClosed) {
        controller.add(list);
      }
    }

    final subAssigned = _db
        .collection('orders')
        .where('deliveryPartnerUid', isEqualTo: partnerUid)
        .snapshots()
        .listen((snap) {
      assignedMap
        ..clear()
        ..addEntries(
          snap.docs.map((d) {
            final record = DeliveryOrderRecord.fromDoc(d);
            return MapEntry(record.id, record);
          }),
        );
      emit();
    }, onError: (Object e, StackTrace st) {
      if (!controller.isClosed) controller.addError(e, st);
    });

    final subReady = _db
        .collection('orders')
        .where('status', isEqualTo: 'Ready for Pickup')
        .snapshots()
        .listen((snap) {
      readyMap
        ..clear()
        ..addEntries(
          snap.docs.map(DeliveryOrderRecord.fromDoc).where((o) => o.isAvailable).map(
                (o) => MapEntry(o.id, o),
              ),
        );
      emit();
    }, onError: (Object e, StackTrace st) {
      if (!controller.isClosed) controller.addError(e, st);
    });

    controller.onCancel = () async {
      await subAssigned.cancel();
      await subReady.cancel();
    };

    return controller.stream;
  }

  /// Atomically accepts a delivery order using a Firestore transaction.
  Future<void> acceptOrder({
    required DeliveryOrderRecord order,
    required DeliveryPartnerProfile profile,
  }) async {
    final orderRef = _db.collection('orders').doc(order.id);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(orderRef);
      if (!snap.exists) {
        throw Exception('Order #${order.id} no longer exists.');
      }
      final data = snap.data()!;
      final currentPartner = (data['deliveryPartnerUid'] as String?) ?? '';
      if (currentPartner.isNotEmpty && currentPartner != profile.uid) {
        throw Exception(
          'This order was already accepted by another delivery partner.',
        );
      }
      final currentDeliveryStatus = (data['deliveryStatus'] as String?) ?? '';
      if (currentDeliveryStatus == 'accepted' &&
          currentPartner == profile.uid) {
        return;
      }

      final existingOtp = (data['handoverOtp'] as String?)?.trim() ?? '';
      final otp = existingOtp.isNotEmpty
          ? existingOtp
          : (1000 + Random.secure().nextInt(9000)).toString();

      tx.update(orderRef, {
        'deliveryPartnerUid': profile.uid,
        'deliveryPartnerName': profile.name,
        'deliveryPartnerPhone': profile.phone,
        'handoverOtp': otp,
        'deliveryStatus': 'accepted',
        'deliveryTimestamps.accepted': FieldValue.serverTimestamp(),
      });
    });

    await _createNotification(
      recipientUid: order.customerUid,
      title: 'Delivery Partner Assigned (#${order.id})',
      body:
          '${profile.name} accepted your delivery and is heading to ${order.pharmacyName}.',
      type: 'delivery',
      orderId: order.id,
    );

    if (order.pharmacyId.isNotEmpty) {
      await _createNotification(
        recipientUid: order.pharmacyId,
        title: 'Rider Accepted (#${order.id})',
        body: '${profile.name} accepted pickup for ${order.customerName}.',
        type: 'delivery',
        orderId: order.id,
      );
    }
  }

  /// Rejects an assigned/queued delivery order where permitted.
  Future<void> rejectOrder(DeliveryOrderRecord order, String partnerUid) async {
    if (!order.canReject) {
      throw Exception('Cannot reject an order after pickup has started.');
    }
    if (order.deliveryPartnerUid == partnerUid) {
      await _db.collection('orders').doc(order.id).update({
        'deliveryPartnerUid': FieldValue.delete(),
        'deliveryPartnerName': 'Unassigned',
        'deliveryPartnerPhone': '',
        'deliveryStatus': 'available',
      });
    }
  }

  /// Advances the 6-stage delivery progress tracker and records timestamps.
  Future<void> advanceDeliveryStage({
    required DeliveryOrderRecord order,
    required DeliveryPartnerProfile profile,
    required String nextStage,
    String? otpInput,
  }) async {
    if (nextStage == 'picked_up') {
      final expectedOtp = order.handoverOtp?.trim() ?? '';
      if (expectedOtp.isNotEmpty && otpInput?.trim() != expectedOtp) {
        throw Exception('Invalid pickup OTP. Please check with the pharmacy.');
      }
    } else if (nextStage == 'delivered') {
      final expectedOtp = order.deliveryOtp?.trim() ?? '';
      if (expectedOtp.isNotEmpty && otpInput?.trim() != expectedOtp) {
        throw Exception('Invalid delivery OTP. Please ask the customer for their 4-digit OTP.');
      }
    }

    final updates = <String, dynamic>{
      'deliveryStatus': nextStage,
      'deliveryTimestamps.$nextStage': FieldValue.serverTimestamp(),
    };

    if (nextStage == 'out_for_delivery') {
      updates['status'] = 'Out for Delivery';
      updates['stageIndex'] = 3;
      updates['estimatedDeliveryLabel'] = '10 mins away';
    } else if (nextStage == 'delivered') {
      updates['status'] = 'Delivered';
      updates['stageIndex'] = 4;
      updates['estimatedDeliveryLabel'] = 'Delivered just now';
      if (order.paymentMethod.toUpperCase().contains('CASH') ||
          order.paymentMethod.toUpperCase().contains('COD') ||
          order.paymentStatus == 'Pending') {
        updates['paymentStatus'] = 'Paid';
      }
    }

    await _db.collection('orders').doc(order.id).update(updates);

    if (nextStage == 'delivered') {
      await _db.collection('users').doc(profile.uid).update({
        'completedDeliveries': FieldValue.increment(1),
        'totalEarnings': FieldValue.increment(order.partnerEarnings),
      });

      await _db.collection('payout_transactions').doc('txn_${order.id}').set({
        'id': 'TXN-${order.id}',
        'orderId': order.id,
        'partnerUid': profile.uid,
        'deliveryFee': order.deliveryFee,
        'bonusAmount': order.bonusAmount,
        'amount': order.partnerEarnings,
        'status': 'Paid',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    final notifMsg = switch (nextStage) {
      'arrived_pharmacy' => '${profile.name} arrived at ${order.pharmacyName}.',
      'picked_up' => '${profile.name} picked up your medicines.',
      'out_for_delivery' => 'Your order #${order.id} is out for delivery!',
      'reached_customer' => '${profile.name} has reached your delivery location.',
      'delivered' => 'Order #${order.id} delivered safely. Thank you for choosing Medi Core!',
      _ => null,
    };

    if (notifMsg != null) {
      await _createNotification(
        recipientUid: order.customerUid,
        title: 'Delivery Update (#${order.id})',
        body: notifMsg,
        type: 'delivery',
        orderId: order.id,
      );
    }

    if (order.pharmacyId.isNotEmpty &&
        (nextStage == 'arrived_pharmacy' ||
            nextStage == 'picked_up' ||
            nextStage == 'delivered')) {
      final pharmacyMsg = switch (nextStage) {
        'arrived_pharmacy' => '${profile.name} arrived at your pharmacy counter for #${order.id}.',
        'picked_up' => '${profile.name} picked up order #${order.id}.',
        _ => '${profile.name} completed delivery of order #${order.id}.',
      };
      await _createNotification(
        recipientUid: order.pharmacyId,
        title: 'Order #${order.id} Update',
        body: pharmacyMsg,
        type: 'delivery',
        orderId: order.id,
      );
    }
  }

  Stream<List<Map<String, dynamic>>> watchOrderChat(String orderId) {
    return _db
        .collection('order_chats')
        .doc(orderId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => <String, dynamic>{'id': d.id, ...d.data()})
            .toList());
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
      'senderRole': 'delivery_partner',
      'senderName': senderName,
      'text': trimmed,
      'createdAt': FieldValue.serverTimestamp(),
    });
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

  // --- Phase 5: Earnings, Support & Profile ---

  Stream<List<PayoutTransaction>> watchPayoutTransactions(String partnerUid) {
    return _db
        .collection('payout_transactions')
        .where('partnerUid', isEqualTo: partnerUid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(PayoutTransaction.fromDoc).toList();
      list.sort((a, b) {
        final at = a.createdAt;
        final bt = b.createdAt;
        if (at != null && bt != null) return bt.compareTo(at);
        return b.id.compareTo(a.id);
      });
      return list;
    });
  }

  Stream<List<SupportTicketRecord>> watchSupportTickets(String partnerUid) {
    return _db
        .collection('support_tickets')
        .where('partnerUid', isEqualTo: partnerUid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map(SupportTicketRecord.fromDoc).toList();
      list.sort((a, b) {
        final at = a.createdAt;
        final bt = b.createdAt;
        if (at != null && bt != null) return bt.compareTo(at);
        return b.id.compareTo(a.id);
      });
      return list;
    });
  }

  Future<void> submitSupportTicket({
    required DeliveryPartnerProfile profile,
    required String subject,
    required String category,
    required String description,
    String priority = 'Medium',
  }) async {
    final ticketId = 'TKT-${DateTime.now().millisecondsSinceEpoch % 100000}';
    await _db.collection('support_tickets').doc(ticketId).set({
      'id': ticketId,
      'partnerUid': profile.uid,
      'partnerName': profile.name,
      'customer': profile.name,
      'subject': subject.trim(),
      'category': category,
      'description': description.trim(),
      'priority': priority,
      'status': 'Open',
      'role': 'delivery_partner',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateProfileDetails({
    required String uid,
    required String name,
    required String phone,
    required String vehicle,
  }) async {
    await _db.collection('users').doc(uid).update({
      'name': name.trim(),
      'phone': phone.trim(),
      'vehicle': vehicle.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
