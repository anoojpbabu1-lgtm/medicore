import 'package:material_ui/material_ui.dart';
import '../models/medicine.dart';
import '../models/order.dart';
import '../models/prescription.dart';
import '../models/user_profile.dart';
import '../theme/app_colors.dart';

/// Initial customer profile, addresses, orders, prescriptions, and landing content.
const UserProfile initialUserProfile = UserProfile(
  id: 'usr_maya_01',
  fullName: 'Maya Sharma',
  email: 'maya.sharma@example.com',
  phone: '+91 98765 43210',
  memberSince: 'Member since Jan 2025',
);

const List<DeliveryAddress> initialAddresses = [
  DeliveryAddress(
    id: 'addr_home',
    label: 'Home',
    street: '670 Maple Ave, Indiranagar',
    city: 'Bengaluru',
    pincode: '560038',
    phone: '+91 98765 43210',
    isDefault: true,
  ),
  DeliveryAddress(
    id: 'addr_work',
    label: 'Work',
    street: 'Level 6, Orion Tech Park, MG Road',
    city: 'Bengaluru',
    pincode: '560001',
    phone: '+91 98765 43210',
  ),
  DeliveryAddress(
    id: 'addr_parents',
    label: 'Parents',
    street: '42 Greenview Villas, Koramangala',
    city: 'Bengaluru',
    pincode: '560034',
    phone: '+91 98451 11904',
  ),
];

const List<PrescriptionAttachment> availableSamplePrescriptionFiles = [
  PrescriptionAttachment(
    id: 'rx_tpl_1',
    fileName: 'Dr_Ananya_Rao_Rx_Antibiotic.jpg',
    fileType: 'image',
    fileSizeLabel: '1.2 MB',
    doctorName: 'Dr. Ananya Rao, MD',
    clinicName: 'St. Martha Wellness Clinic',
    dateLabel: '13 Dec 2026',
    notes: 'Amoxicillin 500 mg (15 caps) + Paracetamol 500 mg SOS',
    suggestedMedicineIds: ['amoxicillin_500', 'paracetamol_500'],
    previewAccentColor: AppColors.primary,
  ),
  PrescriptionAttachment(
    id: 'rx_tpl_2',
    fileName: 'Pulmonary_Care_Rx_Inhaler.pdf',
    fileType: 'pdf',
    fileSizeLabel: '420 KB',
    doctorName: 'Dr. Vikram Sethi, Pulmonologist',
    clinicName: 'Metro Respiratory Institute',
    dateLabel: '12 Dec 2026',
    notes: 'Albuterol HFA 100 mcg Inhaler (1 unit) • Augmentin 625 Duo (10 tabs)',
    suggestedMedicineIds: ['albuterol_hfa', 'augmentin_625'],
    previewAccentColor: Color(0xFF1A84BD),
  ),
  PrescriptionAttachment(
    id: 'rx_tpl_3',
    fileName: 'Endocrine_Followup_Metformin.png',
    fileType: 'image',
    fileSizeLabel: '890 KB',
    doctorName: 'Dr. Kavitha Nair, Diabetologist',
    clinicName: 'Lotus Care Hospital',
    dateLabel: '10 Dec 2026',
    notes: 'Metformin 500 mg SR (20 tabs) + Vitamin D3 60000 IU weekly',
    suggestedMedicineIds: ['metformin_500', 'vitamin_d3'],
    previewAccentColor: AppColors.success,
  ),
];

final List<PrescriptionRecord> initialPrescriptions = [
  PrescriptionRecord(
    id: 'RX-4091',
    attachment: availableSamplePrescriptionFiles[0],
    uploadedAt: '13 Dec 2026, 09:40 AM',
    status: PrescriptionStatus.verified,
    pharmacyName: 'CarePlus Pharmacy',
    reviewerNote: 'Verified by Pharmacist R. Nair • Valid for 15 days',
  ),
  PrescriptionRecord(
    id: 'RX-3984',
    attachment: availableSamplePrescriptionFiles[1],
    uploadedAt: '11 Dec 2026, 06:15 PM',
    status: PrescriptionStatus.pendingVerification,
    pharmacyName: 'MediLife Chemist',
    reviewerNote: 'In pharmacist review queue (~5 mins remaining)',
  ),
];

final List<CustomerOrder> initialOrders = [
  CustomerOrder(
    id: 'MC-2026-8492',
    pharmacyId: 'careplus',
    pharmacyName: 'CarePlus Pharmacy',
    pharmacyAddress: '142 Indiranagar 100ft Rd, Bengaluru',
    pharmacyPhone: '+91 80 4123 9010',
    items: const [
      OrderLineItem(
        medicineId: 'amoxicillin_500',
        medicineName: 'Amoxicillin 500 mg',
        strength: '500 mg • 15 capsules',
        unitPrice: 115,
        quantity: 1,
        visualType: MedicineVisualType.capsuleBlister,
        accentColor: Color(0xFF5D2EC0),
      ),
      OrderLineItem(
        medicineId: 'paracetamol_500',
        medicineName: 'Paracetamol 500 mg',
        strength: '500 mg • 15 tablets',
        unitPrice: 35,
        quantity: 2,
        visualType: MedicineVisualType.tabletBox,
        accentColor: AppColors.primary,
      ),
    ],
    subtotal: 185,
    deliveryFee: 19,
    discount: 20,
    total: 184,
    paymentMethod: PaymentMethod.upi,
    paymentStatus: 'Paid via UPI',
    deliveryAddress: '670 Maple Ave, Indiranagar, Bengaluru - 560038',
    customerName: 'Maya Sharma',
    customerPhone: '+91 98765 43210',
    placedAt: 'Today, 12:18 PM',
    estimatedDeliveryLabel: '14 mins away',
    currentStage: OrderStage.outForDelivery,
    attachedPrescriptionId: 'RX-4091',
  ),
  CustomerOrder(
    id: 'MC-2026-8310',
    pharmacyId: 'medilife',
    pharmacyName: 'MediLife Chemist',
    pharmacyAddress: '54 Residency Plaza, Bengaluru',
    pharmacyPhone: '+91 80 4092 8821',
    items: const [
      OrderLineItem(
        medicineId: 'vitamin_d3',
        medicineName: 'Vitamin D3',
        strength: '60000 IU • 30 softgels',
        unitPrice: 335,
        quantity: 1,
        visualType: MedicineVisualType.vitaminBottle,
        accentColor: AppColors.primary,
      ),
    ],
    subtotal: 335,
    deliveryFee: 0,
    discount: 0,
    total: 335,
    paymentMethod: PaymentMethod.card,
    paymentStatus: 'Paid via Card',
    deliveryAddress: '670 Maple Ave, Indiranagar, Bengaluru - 560038',
    customerName: 'Maya Sharma',
    customerPhone: '+91 98765 43210',
    placedAt: '10 Dec 2026, 04:45 PM',
    estimatedDeliveryLabel: 'Delivered in 22 mins',
    currentStage: OrderStage.delivered,
  ),
];

const List<AppNotification> initialNotifications = [
  AppNotification(
    id: 'notif_1',
    title: 'Order #MC-2026-8492 is Out for Delivery',
    body: 'Rohan Mehta picked up your medicines from CarePlus Pharmacy. Arriving in ~14 mins.',
    timeAgo: '4 mins ago',
    isRead: false,
    category: 'order',
    relatedOrderId: 'MC-2026-8492',
  ),
  AppNotification(
    id: 'notif_2',
    title: 'Prescription #RX-4091 Verified',
    body: 'Pharmacist verified your prescription from Dr. Ananya Rao. Ready for quick checkout.',
    timeAgo: '2 hrs ago',
    isRead: false,
    category: 'rx',
  ),
  AppNotification(
    id: 'notif_3',
    title: 'Save 20% with code MEDI20',
    body: 'Apply MEDI20 in your cart for up to ₹150 off across verified local pharmacies.',
    timeAgo: 'Yesterday',
    isRead: true,
    category: 'offer',
  ),
];

/// Special promotional codes that work interactively in Cart & Checkout.
class PromoOffer {
  const PromoOffer({
    required this.code,
    required this.title,
    required this.description,
    required this.badge,
  });

  final String code;
  final String title;
  final String description;
  final String badge;
}

const List<PromoOffer> samplePromoOffers = [
  PromoOffer(
    code: 'MEDI20',
    title: 'Flat 20% Off Orders',
    description: 'Save up to ₹150 on medicines from any nearby pharmacy.',
    badge: 'POPULAR',
  ),
  PromoOffer(
    code: 'FREEDEL',
    title: 'Zero Delivery Fee',
    description: 'Waives delivery charges regardless of order subtotal.',
    badge: 'EXPRESS',
  ),
  PromoOffer(
    code: 'CARE10',
    title: '10% Wellness Bonus',
    description: 'Instant 10% discount on orders ₹150 or more.',
    badge: 'WELLNESS',
  ),
];

/// Marketing/landing content for desktop and home sections.
class TestimonialItem {
  const TestimonialItem({
    required this.name,
    required this.neighborhood,
    required this.rating,
    required this.quote,
    required this.orderTag,
  });

  final String name;
  final String neighborhood;
  final double rating;
  final String quote;
  final String orderTag;
}

const List<TestimonialItem> sampleTestimonials = [
  TestimonialItem(
    name: 'Ananya Deshmukh',
    neighborhood: 'Indiranagar, Bengaluru',
    rating: 5.0,
    quote:
        'Being able to compare Paracetamol and antibiotic prices across three local pharmacies saved me ₹65 and arrived in 17 minutes.',
    orderTag: 'Verified Order • CarePlus Pharmacy',
  ),
  TestimonialItem(
    name: 'Karthik Rao',
    neighborhood: 'Koramangala, Bengaluru',
    rating: 4.9,
    quote:
        'Uploaded my dad’s diabetes prescription on Medi Core and a licensed pharmacist approved it within minutes. Super smooth tracking!',
    orderTag: 'Verified Rx Order • MediLife Chemist',
  ),
  TestimonialItem(
    name: 'Priya Menon',
    neighborhood: 'MG Road, Bengaluru',
    rating: 5.0,
    quote:
        'Cleanest healthcare experience I have used. No cluttered banners, honest stock counts, and clear delivery updates at every step.',
    orderTag: 'Verified Order • ABC Medicals',
  ),
];
