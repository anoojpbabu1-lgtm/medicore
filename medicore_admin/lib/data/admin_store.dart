import 'package:flutter/foundation.dart';
import '../models/admin_models.dart';

// One shared object. Pages listen to it and redraw when it changes.
// Fake data for now. Later each list comes from the Django API.
class AdminStore extends ChangeNotifier {
  AdminStore._();
  static final AdminStore instance = AdminStore._();

  // GET /api/admin/approvals/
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

  // GET /api/admin/orders/
  final List<AdminOrder> orders = [
    AdminOrder(id: '#MC-98421', customer: 'Priya Sharma', pharmacy: 'CarePlus Pharmacy', total: 185, status: 'Placed'),
    AdminOrder(id: '#MC-98420', customer: 'Rohan Verma', pharmacy: 'MediLife Chemist', total: 340, status: 'Packed'),
    AdminOrder(id: '#MC-98419', customer: 'Anita Joseph', pharmacy: 'CarePlus Pharmacy', total: 125, status: 'Picked up'),
    AdminOrder(id: '#MC-98418', customer: 'Maya Lin', pharmacy: 'Health Care Medicals', total: 560, status: 'Delivered'),
    AdminOrder(id: '#MC-98417', customer: 'Kiran Das', pharmacy: 'MediLife Chemist', total: 95, status: 'Cancelled'),
  ];

  // GET /api/admin/users/
  final List<AppUser> users = [
    AppUser(name: 'Priya Sharma', email: 'priya@mail.com', role: 'Customer'),
    AppUser(name: 'Rohan Verma', email: 'rohan@mail.com', role: 'Customer'),
    AppUser(name: 'CarePlus Pharmacy', email: 'careplus@shop.com', role: 'Pharmacy'),
    AppUser(name: 'Vishnu R', email: 'vishnu@rider.com', role: 'Delivery'),
  ];

  int get pendingCount =>
      approvals.where((a) => a.status == ApprovalStatus.pending).length;

  void setApproval(ApprovalRequest a, ApprovalStatus s) {
    a.status = s;
    notifyListeners();
    // TODO: PATCH /api/admin/approvals/{id}/  {"approval_status": "APPROVED"}
  }

  void toggleBlock(AppUser u) {
    u.blocked = !u.blocked;
    notifyListeners();
    // TODO: PATCH /api/admin/users/{id}/  {"is_active": false}
  }
}