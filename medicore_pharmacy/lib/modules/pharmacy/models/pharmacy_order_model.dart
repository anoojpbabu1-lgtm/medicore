import 'package:cloud_firestore/cloud_firestore.dart';

class PharmacyOrderItem {
  final String medicineId;
  final String medicineName;
  final String strength;
  final double unitPrice;
  final int quantity;
  final bool isVerified;
  final bool isUnavailable;

  const PharmacyOrderItem({
    required this.medicineId,
    required this.medicineName,
    required this.strength,
    required this.unitPrice,
    required this.quantity,
    this.isVerified = false,
    this.isUnavailable = false,
  });

  factory PharmacyOrderItem.fromMap(Map<String, dynamic> map) {
    return PharmacyOrderItem(
      medicineId: (map['medicineId'] as String?) ?? '',
      medicineName: (map['medicineName'] as String?) ?? 'Medicine',
      strength: (map['strength'] as String?) ?? '',
      unitPrice: ((map['unitPrice'] as num?) ?? 0).toDouble(),
      quantity: (map['quantity'] as int?) ?? 1,
      isVerified: map['isVerified'] == true,
      isUnavailable: map['isUnavailable'] == true,
    );
  }

  Map<String, dynamic> toMap() => {
        'medicineId': medicineId,
        'medicineName': medicineName,
        'strength': strength,
        'unitPrice': unitPrice,
        'quantity': quantity,
        'isVerified': isVerified,
        'isUnavailable': isUnavailable,
      };

  String get displayLabel {
    final s = strength.trim().isNotEmpty ? ' $strength' : '';
    return '$medicineName$s × $quantity';
  }
}

class PharmacyOrderRecord {
  final String id;
  final String customerUid;
  final String customerName;
  final String customerPhone;
  final String deliveryAddress;
  final String pharmacyId;
  final String pharmacyName;
  final List<PharmacyOrderItem> items;
  final double subtotal;
  final double deliveryFee;
  final double discount;
  final double total;
  final String paymentMethod;
  final String paymentStatus;
  final String status;
  final int stageIndex;
  final String placedAtLabel;
  final DateTime? createdAt;
  final String? attachedPrescriptionId;
  final String rxStatus; // 'not_required', 'pending', 'approved', 'rejected', 'reupload_requested'
  final String? rxImageUrl;
  final String? rxDoctorName;
  final String? rxRegNumber;
  final String? rxRejectionReason;
  final Map<String, bool> preparationChecklist;
  final bool sealAndInvoiceChecked;
  final String? deliveryPartnerUid;
  final String deliveryPartnerName;
  final String deliveryPartnerPhone;
  final String? handoverOtp;
  final String? deliveryStatus;

  const PharmacyOrderRecord({
    required this.id,
    required this.customerUid,
    required this.customerName,
    required this.customerPhone,
    required this.deliveryAddress,
    required this.pharmacyId,
    required this.pharmacyName,
    required this.items,
    required this.subtotal,
    required this.deliveryFee,
    required this.discount,
    required this.total,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.status,
    required this.stageIndex,
    required this.placedAtLabel,
    this.createdAt,
    this.attachedPrescriptionId,
    required this.rxStatus,
    this.rxImageUrl,
    this.rxDoctorName,
    this.rxRegNumber,
    this.rxRejectionReason,
    this.preparationChecklist = const {},
    this.sealAndInvoiceChecked = false,
    this.deliveryPartnerUid,
    required this.deliveryPartnerName,
    required this.deliveryPartnerPhone,
    this.handoverOtp,
    this.deliveryStatus,
  });

  bool get needsRx =>
      (attachedPrescriptionId != null && attachedPrescriptionId!.isNotEmpty) ||
      (rxImageUrl != null && rxImageUrl!.isNotEmpty) ||
      rxStatus == 'pending' ||
      rxStatus == 'reupload_requested';

  bool get isRxVerified => rxStatus == 'approved';

  bool get isNew => status == 'Placed';
  bool get isPreparing => status == 'Confirmed' || status == 'Preparing';
  bool get isReadyForPickup => status == 'Ready for Pickup';
  bool get isOutForDelivery => status == 'Out for Delivery';
  bool get isCompleted => status == 'Delivered';
  bool get isCancelled => status == 'Cancelled';
  bool get hasAssignedAgent =>
      deliveryPartnerUid != null && deliveryPartnerUid!.isNotEmpty;

  String get itemsSummary => items.map((e) => e.displayLabel).join(' · ');

  factory PharmacyOrderRecord.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data();
    final rawItems = (d['items'] as List<dynamic>?) ?? const [];
    final items = rawItems
        .whereType<Map>()
        .map((m) => PharmacyOrderItem.fromMap(Map<String, dynamic>.from(m)))
        .toList();

    final attachedRx = d['attachedPrescriptionId'] as String?;
    final rxImg = d['rxImageUrl'] as String?;
    final rawRxStatus = (d['rxStatus'] as String?)?.trim();
    final resolvedRxStatus = rawRxStatus != null && rawRxStatus.isNotEmpty
        ? rawRxStatus
        : ((attachedRx != null && attachedRx.isNotEmpty) ||
                (rxImg != null && rxImg.isNotEmpty)
            ? 'pending'
            : 'not_required');

    final ts = d['createdAt'];
    DateTime? createdAt;
    if (ts is Timestamp) {
      createdAt = ts.toDate();
    }

    final rawChecklist = d['preparationChecklist'];
    final checklist = <String, bool>{};
    if (rawChecklist is Map) {
      for (final entry in rawChecklist.entries) {
        checklist[entry.key.toString()] = entry.value == true;
      }
    }

    return PharmacyOrderRecord(
      id: (d['id'] as String?) ?? doc.id,
      customerUid: (d['customerUid'] as String?) ?? '',
      customerName: (d['customerName'] as String?) ?? 'Customer',
      customerPhone: (d['customerPhone'] as String?) ?? '',
      deliveryAddress: (d['deliveryAddress'] as String?) ?? '',
      pharmacyId: (d['pharmacyId'] as String?) ?? '',
      pharmacyName: (d['pharmacyName'] as String?) ?? 'Pharmacy',
      items: items,
      subtotal: ((d['subtotal'] as num?) ?? 0).toDouble(),
      deliveryFee: ((d['deliveryFee'] as num?) ?? 0).toDouble(),
      discount: ((d['discount'] as num?) ?? 0).toDouble(),
      total: ((d['total'] as num?) ?? 0).toDouble(),
      paymentMethod: (d['paymentMethod'] as String?) ?? 'UPI',
      paymentStatus: (d['paymentStatus'] as String?) ?? 'Paid',
      status: (d['status'] as String?) ?? 'Placed',
      stageIndex: (d['stageIndex'] as int?) ?? 0,
      placedAtLabel: (d['placedAtLabel'] as String?) ?? 'Just now',
      createdAt: createdAt,
      attachedPrescriptionId: attachedRx,
      rxStatus: resolvedRxStatus,
      rxImageUrl: rxImg,
      rxDoctorName: d['rxDoctorName'] as String?,
      rxRegNumber: d['rxRegNumber'] as String?,
      rxRejectionReason: d['rxRejectionReason'] as String?,
      preparationChecklist: checklist,
      sealAndInvoiceChecked: d['sealAndInvoiceChecked'] == true,
      deliveryPartnerUid: d['deliveryPartnerUid'] as String?,
      deliveryPartnerName:
          (d['deliveryPartnerName'] as String?) ?? 'Unassigned',
      deliveryPartnerPhone: (d['deliveryPartnerPhone'] as String?) ?? '',
      handoverOtp: d['handoverOtp'] as String?,
      deliveryStatus: d['deliveryStatus'] as String?,
    );
  }
}

class PharmacyProfile {
  final String uid;
  final String name;
  final String ownerName;
  final String address;
  final String phone;
  final String email;
  final String licenceNumber;
  final bool isStoreOpen;
  final String approvalStatus;

  const PharmacyProfile({
    required this.uid,
    required this.name,
    required this.ownerName,
    required this.address,
    required this.phone,
    required this.email,
    required this.licenceNumber,
    required this.isStoreOpen,
    required this.approvalStatus,
  });

  factory PharmacyProfile.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return PharmacyProfile(
      uid: doc.id,
      name: (d['name'] as String?) ?? 'Medi Core Pharmacy',
      ownerName: (d['ownerName'] as String?) ?? '',
      address: (d['address'] as String?) ?? 'Verified Partner',
      phone: (d['phone'] as String?) ?? '',
      email: (d['email'] as String?) ?? '',
      licenceNumber: (d['licenceNumber'] as String?) ?? 'Pending',
      isStoreOpen: d['isStoreOpen'] != false,
      approvalStatus: (d['approvalStatus'] as String?) ?? 'approved',
    );
  }
}

class DeliveryAgentSummary {
  final String uid;
  final String name;
  final String phone;
  final String vehicle;
  final double rating;
  final int completedDeliveries;
  final bool isOnline;
  final String? partnerId;
  final double? distanceKm;

  const DeliveryAgentSummary({
    required this.uid,
    required this.name,
    required this.phone,
    required this.vehicle,
    required this.rating,
    required this.completedDeliveries,
    required this.isOnline,
    this.partnerId,
    this.distanceKm,
  });

  factory DeliveryAgentSummary.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data();
    return DeliveryAgentSummary(
      uid: doc.id,
      name: (d['name'] as String?) ?? 'Delivery Partner',
      phone: (d['phone'] as String?) ?? '',
      vehicle: (d['vehicle'] as String?) ?? 'Two-Wheeler',
      rating: ((d['rating'] as num?) ?? 4.9).toDouble(),
      completedDeliveries: (d['completedDeliveries'] as int?) ?? 0,
      isOnline: d['isOnline'] == true,
      partnerId: d['partnerId'] as String?,
      distanceKm: (d['distanceKm'] as num?)?.toDouble(),
    );
  }
}

class OrderChatMessage {
  final String id;
  final String senderUid;
  final String senderRole; // 'pharmacy' or 'delivery_partner'
  final String senderName;
  final String text;
  final DateTime? createdAt;

  const OrderChatMessage({
    required this.id,
    required this.senderUid,
    required this.senderRole,
    required this.senderName,
    required this.text,
    this.createdAt,
  });

  factory OrderChatMessage.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data();
    final ts = d['createdAt'];
    return OrderChatMessage(
      id: doc.id,
      senderUid: (d['senderUid'] as String?) ?? '',
      senderRole: (d['senderRole'] as String?) ?? '',
      senderName: (d['senderName'] as String?) ?? '',
      text: (d['text'] as String?) ?? '',
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}
