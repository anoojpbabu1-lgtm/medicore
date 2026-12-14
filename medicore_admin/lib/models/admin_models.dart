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
  final double total;
  final String status;

  AdminOrder({
    required this.id,
    required this.customer,
    required this.pharmacy,
    required this.total,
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