import 'package:flutter/foundation.dart';
import '../models/admin_models.dart';

// One shared object. Pages listen to it and redraw when it changes.
// Demo store for modules not yet backed by Firestore collections.
class AdminStore extends ChangeNotifier {
  AdminStore._();
  static final AdminStore instance = AdminStore._();

  // Approvals fallback list (live approvals use Cloud Firestore `users`)
  final List<ApprovalRequest> approvals = [
    ApprovalRequest(
      name: 'Wellness Pharmacy',
      detail: 'Drug licence KL-20481 · Kochi',
      documents: 'Licence + shop photo uploaded',
      isPharmacy: true,
    ),
    ApprovalRequest(
      name: 'GreenCross Medicals',
      detail: 'Drug licence KL-33712 · Thrissur',
      documents: 'Licence uploaded',
      isPharmacy: true,
    ),
    ApprovalRequest(
      name: 'Arun Kumar',
      detail: 'Bike KL-07-CD-5521 · Kochi',
      documents: 'Driving licence + vehicle RC uploaded',
      isPharmacy: false,
    ),
    ApprovalRequest(
      name: 'Sneha Nair',
      detail: 'Scooter KL-08-EF-7788 · Thrissur',
      documents: 'Driving licence uploaded',
      isPharmacy: false,
    ),
  ];

  final List<AdminOrder> orders = [
    AdminOrder(
      id: '#MC-98421',
      customer: 'Priya Sharma',
      pharmacy: 'Apollo Care',
      deliveryPartner: 'Vikram Rathore',
      date: '12 Dec · 10:42 AM',
      total: 645,
      paymentMethod: 'UPI',
      paymentStatus: 'Paid',
      status: 'Out for Delivery',
    ),
    AdminOrder(
      id: '#MC-98420',
      customer: 'Rohan Verma',
      pharmacy: 'MediPlus Wellness',
      deliveryPartner: 'Amit Kulkarni',
      date: '12 Dec · 10:15 AM',
      total: 1280,
      paymentMethod: 'Card',
      paymentStatus: 'Paid',
      status: 'Delivered',
    ),
    AdminOrder(
      id: '#MC-98419',
      customer: 'Ananya Iyer',
      pharmacy: 'CarePlus Chemist',
      deliveryPartner: 'Unassigned',
      date: '12 Dec · 09:58 AM',
      total: 390,
      paymentMethod: 'COD',
      paymentStatus: 'Pending',
      status: 'Ready for Pickup',
    ),
    AdminOrder(
      id: '#MC-98418',
      customer: 'Kabir Nair',
      pharmacy: 'MediLife Chemist',
      deliveryPartner: 'Sandeep Joshi',
      date: '12 Dec · 09:20 AM',
      total: 540,
      paymentMethod: 'UPI',
      paymentStatus: 'Refunded',
      status: 'Cancelled',
    ),
    AdminOrder(
      id: '#MC-98417',
      customer: 'Maya Lin',
      pharmacy: 'Health Care Medicals',
      deliveryPartner: 'Vikram Rathore',
      date: '11 Dec · 07:10 PM',
      total: 225,
      paymentMethod: 'UPI',
      paymentStatus: 'Paid',
      status: 'Placed',
    ),
  ];

  final List<AppUser> users = [
    AppUser(name: 'Priya Sharma', email: 'priya@mail.com', role: 'Customer'),
    AppUser(name: 'Rohan Verma', email: 'rohan@mail.com', role: 'Customer'),
    AppUser(
      name: 'CarePlus Pharmacy',
      email: 'careplus@shop.com',
      role: 'Pharmacy',
    ),
    AppUser(name: 'Vishnu R', email: 'vishnu@rider.com', role: 'Delivery'),
  ];

  final List<AdminMedicine> medicines = [
    AdminMedicine(
      id: 'MED-101',
      name: 'Paracetamol 500 mg',
      category: 'OTC · Pain Relief',
      pharmacy: 'CarePlus Pharmacy',
      requiresRx: false,
      price: 35,
      stock: 480,
    ),
    AdminMedicine(
      id: 'MED-102',
      name: 'Amoxicillin 500 mg',
      category: 'Antibiotic · Rx Required',
      pharmacy: 'MediLife Chemist',
      requiresRx: true,
      price: 115,
      stock: 14,
    ),
    AdminMedicine(
      id: 'MED-103',
      name: 'Albuterol HFA',
      category: 'Respiratory · Rx Required',
      pharmacy: 'Apollo Care',
      requiresRx: true,
      price: 245,
      stock: 0,
    ),
    AdminMedicine(
      id: 'MED-104',
      name: 'Vitamin D3 2000 IU',
      category: 'OTC · Supplements',
      pharmacy: 'CarePlus Pharmacy',
      requiresRx: false,
      price: 340,
      stock: 195,
    ),
    AdminMedicine(
      id: 'MED-105',
      name: 'Metformin 500 mg SR',
      category: 'Diabetes · Rx Required',
      pharmacy: 'Health Care Medicals',
      requiresRx: true,
      price: 82,
      stock: 11,
    ),
  ];

  final List<AdminNotificationItem> notifications = [
    AdminNotificationItem(
      id: 'N-1',
      title: 'New Pharmacy Application',
      description:
          'MediLife Chemist submitted drug licence documents for review.',
      type: 'pharmacy',
      timeAgo: '2 mins ago',
    ),
    AdminNotificationItem(
      id: 'N-2',
      title: 'Low Medicine Stock Alert',
      description:
          'Amoxicillin 500 mg has only 14 strips remaining at MediLife Chemist.',
      type: 'stock',
      timeAgo: '18 mins ago',
    ),
    AdminNotificationItem(
      id: 'N-3',
      title: 'Payment Failure (#MC-98418)',
      description:
          'UPI gateway timeout for ₹540.00 order. Refund initiated to customer.',
      type: 'payment',
      timeAgo: '45 mins ago',
    ),
    AdminNotificationItem(
      id: 'N-4',
      title: 'Partner KYC Submitted',
      description:
          'Sandeep Joshi uploaded driving licence and RC documents.',
      type: 'delivery',
      timeAgo: '1 hour ago',
    ),
    AdminNotificationItem(
      id: 'N-5',
      title: 'Firebase Auth & Firestore Sync Active',
      description:
          'User accounts and partner approvals are synced live with Cloud Firestore.',
      type: 'system',
      timeAgo: '3 hours ago',
      read: true,
    ),
  ];

  final List<SupportTicket> tickets = [
    SupportTicket(
      id: '#TKT-2041',
      customer: 'Priya Sharma',
      subject: 'Missing strip in #MC-98412',
      priority: 'High',
      date: '12 Dec',
      status: 'Open',
    ),
    SupportTicket(
      id: '#TKT-2039',
      customer: 'Kabir Nair',
      subject: 'UPI refund not credited',
      priority: 'Medium',
      date: '11 Dec',
      status: 'Pending',
    ),
    SupportTicket(
      id: '#TKT-2034',
      customer: 'Rohan Verma',
      subject: 'Prescription upload clarification',
      priority: 'Low',
      date: '10 Dec',
      status: 'Resolved',
    ),
  ];

  // Settings state (local prototype preferences)
  double baseDeliveryFee = 25;
  double freeDeliveryAbove = 499;
  bool codEnabled = true;
  bool twoFactorEnabled = true;

  int get pendingCount =>
      approvals.where((a) => a.status == ApprovalStatus.pending).length;

  int get unreadNotificationsCount =>
      notifications.where((n) => !n.read).length;

  void setApproval(ApprovalRequest a, ApprovalStatus s) {
    a.status = s;
    notifyListeners();
  }

  void toggleBlock(AppUser u) {
    u.blocked = !u.blocked;
    notifyListeners();
  }

  void updateOrderStatus(AdminOrder order, String newStatus) {
    order.status = newStatus;
    notifyListeners();
  }

  void restockMedicine(AdminMedicine med, int addQty) {
    med.stock += addQty;
    notifyListeners();
  }

  void addMedicine(AdminMedicine med) {
    medicines.insert(0, med);
    notifyListeners();
  }

  void markAllNotificationsRead() {
    for (final n in notifications) {
      n.read = true;
    }
    notifyListeners();
  }

  void updateTicketStatus(SupportTicket ticket, String newStatus) {
    ticket.status = newStatus;
    notifyListeners();
  }

  void updateDeliverySettings({
    required double baseFee,
    required double freeAbove,
    required bool cod,
    required bool twoFactor,
  }) {
    baseDeliveryFee = baseFee;
    freeDeliveryAbove = freeAbove;
    codEnabled = cod;
    twoFactorEnabled = twoFactor;
    notifyListeners();
  }
}
