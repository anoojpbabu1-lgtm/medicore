import 'package:cloud_firestore/cloud_firestore.dart';

class DeliveryPartnerProfile {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String vehicle;
  final String partnerId;
  final bool isOnline;
  final double rating;
  final int completedDeliveries;
  final String approvalStatus;

  const DeliveryPartnerProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.vehicle,
    required this.partnerId,
    required this.isOnline,
    required this.rating,
    required this.completedDeliveries,
    required this.approvalStatus,
  });

  String get firstName {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.isNotEmpty && parts.first.isNotEmpty ? parts.first : 'Partner';
  }

  factory DeliveryPartnerProfile.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data() ?? const {};
    return DeliveryPartnerProfile(
      uid: doc.id,
      name: (d['name'] as String?) ?? 'Delivery Partner',
      email: (d['email'] as String?) ?? '',
      phone: (d['phone'] as String?) ?? '',
      vehicle: (d['vehicle'] as String?) ?? 'Two-Wheeler',
      partnerId: (d['partnerId'] as String?) ?? 'MC-DP',
      isOnline: d['isOnline'] == true,
      rating: ((d['rating'] as num?) ?? 4.94).toDouble(),
      completedDeliveries: (d['completedDeliveries'] as int?) ?? 0,
      approvalStatus: (d['approvalStatus'] as String?) ?? 'approved',
    );
  }
}

class DeliveryOrderRecord {
  final String id;
  final String customerUid;
  final String customerName;
  final String customerPhone;
  final String deliveryAddress;
  final String pharmacyId;
  final String pharmacyName;
  final String pharmacyAddress;
  final String pharmacyPhone;
  final int itemCount;
  final double total;
  final double deliveryFee;
  final double bonusAmount;
  final double distanceKm;
  final String etaLabel;
  final String paymentMethod;
  final String paymentStatus;
  final String status; // 'Ready for Pickup', 'Out for Delivery', 'Delivered', etc.
  final String deliveryStatus; // 'available', 'assigned', 'accepted', 'arrived_pharmacy', 'picked_up', 'out_for_delivery', 'reached_customer', 'delivered'
  final String? deliveryPartnerUid;
  final String? handoverOtp;
  final String? deliveryOtp;
  final String placedAtLabel;
  final DateTime? createdAt;
  final Map<String, DateTime> stageTimestamps;

  const DeliveryOrderRecord({
    required this.id,
    required this.customerUid,
    required this.customerName,
    required this.customerPhone,
    required this.deliveryAddress,
    required this.pharmacyId,
    required this.pharmacyName,
    required this.pharmacyAddress,
    required this.pharmacyPhone,
    required this.itemCount,
    required this.total,
    required this.deliveryFee,
    required this.bonusAmount,
    required this.distanceKm,
    required this.etaLabel,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.status,
    required this.deliveryStatus,
    this.deliveryPartnerUid,
    this.handoverOtp,
    this.deliveryOtp,
    required this.placedAtLabel,
    this.createdAt,
    this.stageTimestamps = const {},
  });

  double get partnerEarnings => deliveryFee + bonusAmount;

  bool get isAvailable =>
      (deliveryPartnerUid == null || deliveryPartnerUid!.isEmpty) &&
      status == 'Ready for Pickup';

  bool get isNewRequest =>
      isAvailable || deliveryStatus == 'assigned';

  bool get isAccepted => deliveryStatus == 'accepted';

  bool get isActiveDelivery =>
      deliveryStatus == 'arrived_pharmacy' ||
      deliveryStatus == 'picked_up' ||
      deliveryStatus == 'out_for_delivery' ||
      deliveryStatus == 'reached_customer';

  bool get isCompleted =>
      status == 'Delivered' || deliveryStatus == 'delivered';

  bool get isCancelled => status == 'Cancelled';

  bool get canReject =>
      deliveryStatus == 'assigned' || isAvailable;

  String get displayStatusLabel => switch (deliveryStatus) {
        'assigned' => 'New Request',
        'accepted' => 'Accepted',
        'arrived_pharmacy' => 'At Pharmacy',
        'picked_up' => 'Picked Up',
        'out_for_delivery' => 'Out for Delivery',
        'reached_customer' => 'Reached Customer',
        'delivered' => 'Delivered',
        _ => status,
      };

  factory DeliveryOrderRecord.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data();
    final rawItems = (d['items'] as List<dynamic>?) ?? const [];
    final ts = d['createdAt'];

    final rawStageTs = d['deliveryTimestamps'];
    final stageTimestamps = <String, DateTime>{};
    if (rawStageTs is Map) {
      for (final entry in rawStageTs.entries) {
        if (entry.value is Timestamp) {
          stageTimestamps[entry.key.toString()] =
              (entry.value as Timestamp).toDate();
        }
      }
    }

    final partnerUid = d['deliveryPartnerUid'] as String?;
    final rawDeliveryStatus = (d['deliveryStatus'] as String?)?.trim();
    final resolvedDeliveryStatus =
        rawDeliveryStatus != null && rawDeliveryStatus.isNotEmpty
            ? rawDeliveryStatus
            : (partnerUid == null || partnerUid.isEmpty
                ? 'available'
                : (d['status'] == 'Delivered' ? 'delivered' : 'assigned'));

    final fee = ((d['deliveryFee'] as num?) ?? 45).toDouble();

    return DeliveryOrderRecord(
      id: (d['id'] as String?) ?? doc.id,
      customerUid: (d['customerUid'] as String?) ?? '',
      customerName: (d['customerName'] as String?) ?? 'Customer',
      customerPhone: (d['customerPhone'] as String?) ?? '',
      deliveryAddress: (d['deliveryAddress'] as String?) ?? '',
      pharmacyId: (d['pharmacyId'] as String?) ?? '',
      pharmacyName: (d['pharmacyName'] as String?) ?? 'Medi Core Pharmacy',
      pharmacyAddress: (d['pharmacyAddress'] as String?) ?? '',
      pharmacyPhone: (d['pharmacyPhone'] as String?) ?? '',
      itemCount: rawItems.length,
      total: ((d['total'] as num?) ?? 0).toDouble(),
      deliveryFee: fee > 0 ? fee : 45.0,
      bonusAmount: ((d['bonusAmount'] as num?) ?? 0).toDouble(),
      distanceKm: ((d['distanceKm'] as num?) ?? 2.1).toDouble(),
      etaLabel: (d['estimatedDeliveryLabel'] as String?) ?? '15 mins',
      paymentMethod: (d['paymentMethod'] as String?) ?? 'UPI',
      paymentStatus: (d['paymentStatus'] as String?) ?? 'Paid',
      status: (d['status'] as String?) ?? 'Placed',
      deliveryStatus: resolvedDeliveryStatus,
      deliveryPartnerUid: partnerUid,
      handoverOtp: d['handoverOtp'] as String?,
      deliveryOtp: d['deliveryOtp'] as String?,
      placedAtLabel: (d['placedAtLabel'] as String?) ?? 'Just now',
      createdAt: ts is Timestamp ? ts.toDate() : null,
      stageTimestamps: stageTimestamps,
    );
  }
}

class PayoutTransaction {
  final String id;
  final String orderId;
  final double deliveryFee;
  final double bonusAmount;
  final double amount;
  final String status; // 'Paid', 'Pending'
  final DateTime? createdAt;

  const PayoutTransaction({
    required this.id,
    required this.orderId,
    required this.deliveryFee,
    required this.bonusAmount,
    required this.amount,
    required this.status,
    this.createdAt,
  });

  factory PayoutTransaction.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data();
    final ts = d['createdAt'];
    return PayoutTransaction(
      id: (d['id'] as String?) ?? doc.id,
      orderId: (d['orderId'] as String?) ?? '',
      deliveryFee: ((d['deliveryFee'] as num?) ?? 0).toDouble(),
      bonusAmount: ((d['bonusAmount'] as num?) ?? 0).toDouble(),
      amount: ((d['amount'] as num?) ?? 0).toDouble(),
      status: (d['status'] as String?) ?? 'Pending',
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}

class SupportTicketRecord {
  final String id;
  final String partnerUid;
  final String partnerName;
  final String subject;
  final String category;
  final String description;
  final String priority;
  final String status; // 'Open', 'Pending', 'Resolved'
  final String? adminReply;
  final DateTime? createdAt;

  const SupportTicketRecord({
    required this.id,
    required this.partnerUid,
    required this.partnerName,
    required this.subject,
    required this.category,
    required this.description,
    required this.priority,
    required this.status,
    this.adminReply,
    this.createdAt,
  });

  factory SupportTicketRecord.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data();
    final ts = d['createdAt'];
    return SupportTicketRecord(
      id: (d['id'] as String?) ?? doc.id,
      partnerUid: (d['partnerUid'] as String?) ?? '',
      partnerName: (d['partnerName'] as String?) ?? 'Partner',
      subject: (d['subject'] as String?) ?? '',
      category: (d['category'] as String?) ?? 'General',
      description: (d['description'] as String?) ?? '',
      priority: (d['priority'] as String?) ?? 'Medium',
      status: (d['status'] as String?) ?? 'Open',
      adminReply: d['adminReply'] as String?,
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}
