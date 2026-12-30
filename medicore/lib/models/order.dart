import 'package:material_ui/material_ui.dart';
import 'medicine.dart';

/// Five-step order delivery lifecycle.
enum OrderStage {
  placed,
  confirmed,
  preparing,
  outForDelivery,
  delivered,
}

extension OrderStageX on OrderStage {
  String get title => switch (this) {
    OrderStage.placed => 'Order Placed',
    OrderStage.confirmed => 'Confirmed',
    OrderStage.preparing => 'Preparing',
    OrderStage.outForDelivery => 'Out for Delivery',
    OrderStage.delivered => 'Delivered',
  };

  String get subtitle => switch (this) {
    OrderStage.placed => 'Your order has been received by the pharmacy.',
    OrderStage.confirmed => 'Pharmacist reviewed and confirmed stock availability.',
    OrderStage.preparing => 'Medicines are being sealed in tamper-proof packaging.',
    OrderStage.outForDelivery => 'Delivery partner is on the way to your address.',
    OrderStage.delivered => 'Delivered safely at your doorstep.',
  };

  int get stepIndex => OrderStage.values.indexOf(this);
}

/// Supported checkout payment methods.
enum PaymentMethod {
  upi,
  card,
  cod,
}

extension PaymentMethodX on PaymentMethod {
  String get label => switch (this) {
    PaymentMethod.upi => 'UPI',
    PaymentMethod.card => 'Debit / Credit Card',
    PaymentMethod.cod => 'Cash on Delivery',
  };

  String get description => switch (this) {
    PaymentMethod.upi => 'GPay, PhonePe, Paytm or any UPI ID',
    PaymentMethod.card => 'Visa, Mastercard, RuPay (Demo Checkout)',
    PaymentMethod.cod => 'Pay with cash or UPI scanner at delivery',
  };
}

/// Snapshot line item inside a placed customer order.
class OrderLineItem {
  const OrderLineItem({
    required this.medicineId,
    required this.medicineName,
    required this.strength,
    required this.unitPrice,
    required this.quantity,
    required this.visualType,
    required this.accentColor,
  });

  final String medicineId;
  final String medicineName;
  final String strength;
  final double unitPrice;
  final int quantity;
  final MedicineVisualType visualType;
  final Color accentColor;

  double get lineTotal => unitPrice * quantity;
}

/// Full customer order entity shown in My Orders and Order Tracking.
class CustomerOrder {
  const CustomerOrder({
    required this.id,
    required this.pharmacyId,
    required this.pharmacyName,
    required this.pharmacyAddress,
    required this.pharmacyPhone,
    required this.items,
    required this.subtotal,
    required this.deliveryFee,
    required this.discount,
    required this.total,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.deliveryAddress,
    required this.customerName,
    required this.customerPhone,
    required this.placedAt,
    required this.estimatedDeliveryLabel,
    required this.currentStage,
    this.attachedPrescriptionId,
    this.deliveryPartnerName = 'Rohan Mehta',
    this.deliveryPartnerPhone = '+91 98450 22190',
    this.deliveryPartnerLat,
    this.deliveryPartnerLng,
    this.rxStatus,
    this.handoverOtp,
    this.deliveryOtp,
    this.liveStatus,
    this.declineReason,
  });

  final String id;
  final String pharmacyId;
  final String pharmacyName;
  final String pharmacyAddress;
  final String pharmacyPhone;
  final List<OrderLineItem> items;
  final double subtotal;
  final double deliveryFee;
  final double discount;
  final double total;
  final PaymentMethod paymentMethod;
  final String paymentStatus;
  final String deliveryAddress;
  final String customerName;
  final String customerPhone;
  final String placedAt;
  final String estimatedDeliveryLabel;
  final OrderStage currentStage;
  final String? attachedPrescriptionId;
  final String deliveryPartnerName;
  final String deliveryPartnerPhone;
  final double? deliveryPartnerLat;
  final double? deliveryPartnerLng;
  final String? rxStatus;
  final String? handoverOtp;
  final String? deliveryOtp;
  final String? liveStatus;
  final String? declineReason;

  bool get isCancelled =>
      (liveStatus ?? '').trim().toLowerCase() == 'cancelled' ||
      estimatedDeliveryLabel.trim().toLowerCase() == 'cancelled' ||
      paymentStatus.trim().toLowerCase() == 'refunded';

  int get totalItemCount =>
      items.fold<int>(0, (sum, item) => sum + item.quantity);

  CustomerOrder copyWith({
    OrderStage? currentStage,
    String? estimatedDeliveryLabel,
    String? paymentStatus,
  }) {
    return CustomerOrder(
      id: id,
      pharmacyId: pharmacyId,
      pharmacyName: pharmacyName,
      pharmacyAddress: pharmacyAddress,
      pharmacyPhone: pharmacyPhone,
      items: items,
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      discount: discount,
      total: total,
      paymentMethod: paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      deliveryAddress: deliveryAddress,
      customerName: customerName,
      customerPhone: customerPhone,
      placedAt: placedAt,
      estimatedDeliveryLabel:
          estimatedDeliveryLabel ?? this.estimatedDeliveryLabel,
      currentStage: currentStage ?? this.currentStage,
      attachedPrescriptionId: attachedPrescriptionId,
      deliveryPartnerName: deliveryPartnerName,
      deliveryPartnerPhone: deliveryPartnerPhone,
      deliveryPartnerLat: deliveryPartnerLat,
      deliveryPartnerLng: deliveryPartnerLng,
      rxStatus: rxStatus,
      handoverOtp: handoverOtp,
      deliveryOtp: deliveryOtp,
      liveStatus: liveStatus,
      declineReason: declineReason,
    );
  }
}
