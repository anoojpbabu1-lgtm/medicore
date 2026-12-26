enum ApprovalStatus { pending, approved, rejected }

class ApprovalRequest {
  final String name;
  final String detail;
  final String documents;
  final bool isPharmacy; // false = delivery partner
  ApprovalStatus status;

  ApprovalRequest({
    required this.name,
    required this.detail,
    required this.documents,
    required this.isPharmacy,
    this.status = ApprovalStatus.pending,
  });
}

class AdminOrder {
  final String id;
  final String customer;
  final String pharmacy;
  final String deliveryPartner;
  final String date;
  final double total;
  final String paymentMethod;
  final String paymentStatus;
  String status;

  AdminOrder({
    required this.id,
    required this.customer,
    required this.pharmacy,
    this.deliveryPartner = 'Unassigned',
    this.date = '12 Dec · 10:15 AM',
    required this.total,
    this.paymentMethod = 'UPI',
    this.paymentStatus = 'Paid',
    required this.status,
  });
}

class AppUser {
  final String name;
  final String email;
  final String role;
  bool blocked;

  AppUser({
    required this.name,
    required this.email,
    required this.role,
    this.blocked = false,
  });
}

class AdminMedicine {
  final String id;
  final String name;
  final String category;
  final String pharmacy;
  final bool requiresRx;
  double price;
  int stock;

  AdminMedicine({
    required this.id,
    required this.name,
    required this.category,
    required this.pharmacy,
    required this.requiresRx,
    required this.price,
    required this.stock,
  });

  String get availability {
    if (stock <= 0) return 'Out of Stock';
    if (stock < 20) return 'Low Stock';
    return 'In Stock';
  }
}

class AdminNotificationItem {
  final String id;
  final String title;
  final String description;
  final String type; // pharmacy, stock, payment, delivery, system
  final String timeAgo;
  bool read;

  AdminNotificationItem({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.timeAgo,
    this.read = false,
  });
}

class SupportTicket {
  final String id;
  final String customer;
  final String subject;
  final String priority; // High, Medium, Low
  final String date;
  String status; // Open, Pending, Resolved

  SupportTicket({
    required this.id,
    required this.customer,
    required this.subject,
    required this.priority,
    required this.date,
    required this.status,
  });
}
