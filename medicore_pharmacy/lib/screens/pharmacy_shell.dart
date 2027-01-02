import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import '../core/app_colors.dart';
import '../modules/pharmacy/models/pharmacy_order_model.dart';
import '../modules/pharmacy/screens/connect_agent_page.dart';
import '../modules/pharmacy/screens/pharmacy_dashboard_page.dart';
import '../modules/pharmacy/screens/preparing_orders_page.dart';
import '../modules/pharmacy/screens/verify_rx_page.dart';
import '../modules/pharmacy/services/pharmacy_service.dart';
import '../services/auth_service.dart';
import '../shared/widgets/rx_fullscreen_viewer.dart';
import '../shared/widgets/status_badge.dart';
import 'login_screen.dart';

class PharmacyShell extends StatefulWidget {
  const PharmacyShell({super.key});

  @override
  State<PharmacyShell> createState() => _PharmacyShellState();
}

class _PharmacyShellState extends State<PharmacyShell> {
  int _tab = 0;
  PharmacyOrderRecord? _focusedOrder;
  final Set<String> _knownOrderIds = <String>{};
  bool _initialOrdersLoaded = false;
  bool _showingNewOrderDialog = false;
  final Set<String> _knownRxIds = <String>{};
  bool _initialRxLoaded = false;
  bool _showingNewRxDialog = false;

  Widget _buildRxPreview(String url) => buildRxImageWidget(
        url,
        fit: BoxFit.cover,
        fallback: () => const Center(
          child: Icon(
            Icons.broken_image_outlined,
            color: AppColors.secondaryText,
          ),
        ),
      );

  void _checkForNewPrescriptions(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    if (!_initialRxLoaded) {
      _knownRxIds.addAll(docs.map((d) => d.id));
      _initialRxLoaded = true;
      return;
    }

    final incoming = docs
        .where((d) =>
            (d.data()['status'] as String? ?? 'pending') == 'pending' &&
            !_knownRxIds.contains(d.id))
        .toList();
    _knownRxIds.addAll(docs.map((d) => d.id));

    if (incoming.isEmpty || _showingNewRxDialog) return;

    final doc = incoming.first;
    final d = doc.data();
    final rxId = (d['id'] as String?) ?? doc.id;
    final customerName = (d['customerName'] as String?) ?? 'Customer';
    final doctorName = (d['doctorName'] as String?) ?? 'Doctor';
    final notes = (d['notes'] as String?) ?? '';
    final rxImageUrl = (d['rxImageUrl'] as String?) ?? '';

    _showingNewRxDialog = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        _showingNewRxDialog = false;
        return;
      }
      showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => Dialog(
          backgroundColor: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.lightPurple,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.medical_information_rounded,
                          color: AppColors.primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'New Prescription Received!',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Prescription #$rxId',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text.rich(
                    TextSpan(
                      text: 'Customer: ',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.primaryText,
                      ),
                      children: [
                        TextSpan(
                          text: customerName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Doctor: $doctorName${notes.isNotEmpty ? ' • $notes' : ''}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  if (rxImageUrl.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () => openRxFullScreenViewer(
                        ctx,
                        title: 'Prescription · #$rxId',
                        subtitle: '$customerName • $doctorName',
                        imageUrl: rxImageUrl,
                      ),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              height: 180,
                              width: double.infinity,
                              child: _buildRxPreview(rxImageUrl),
                            ),
                          ),
                          Positioned(
                            right: 8,
                            bottom: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryText
                                    .withValues(alpha: 0.8),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.fullscreen_rounded,
                                    size: 16,
                                    color: AppColors.white,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Full Screen & Zoom',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: () async {
                            Navigator.of(ctx).pop();
                            await doc.reference.update({
                              'status': 'approved',
                              'reviewedAt': FieldValue.serverTimestamp(),
                            });
                          },
                          style: ButtonStyle(
                            backgroundColor: WidgetStateProperty.resolveWith((states) {
                              if (states.contains(WidgetState.pressed)) {
                                return const Color(0xFF146640);
                              }
                              if (states.contains(WidgetState.hovered)) {
                                return const Color(0xFF187A4D);
                              }
                              return AppColors.success;
                            }),
                            foregroundColor:
                                const WidgetStatePropertyAll(AppColors.white),
                            padding: const WidgetStatePropertyAll(
                              EdgeInsets.symmetric(vertical: 14),
                            ),
                            shape: const WidgetStatePropertyAll(StadiumBorder()),
                          ),
                          child: const Text(
                            'Approve Rx',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () async {
                            Navigator.of(ctx).pop();
                            await doc.reference.update({
                              'status': 'rejected',
                              'reviewedAt': FieldValue.serverTimestamp(),
                            });
                          },
                          style: ButtonStyle(
                            backgroundColor: WidgetStateProperty.resolveWith((states) {
                              if (states.contains(WidgetState.pressed)) {
                                return const Color(0xFF962828);
                              }
                              if (states.contains(WidgetState.hovered)) {
                                return const Color(0xFFB33232);
                              }
                              return AppColors.error;
                            }),
                            foregroundColor:
                                const WidgetStatePropertyAll(AppColors.white),
                            padding: const WidgetStatePropertyAll(
                              EdgeInsets.symmetric(vertical: 14),
                            ),
                            shape: const WidgetStatePropertyAll(StadiumBorder()),
                          ),
                          child: const Text(
                            'Reject',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ).whenComplete(() {
        _showingNewRxDialog = false;
      });
    });
  }

  void _checkForNewOrders(List<PharmacyOrderRecord> orders) {
    if (!_initialOrdersLoaded) {
      _knownOrderIds.addAll(orders.map((o) => o.id));
      _initialOrdersLoaded = true;
      return;
    }

    final incoming = orders
        .where((o) => o.isNew && !_knownOrderIds.contains(o.id))
        .toList();
    _knownOrderIds.addAll(orders.map((o) => o.id));

    if (incoming.isEmpty || _showingNewOrderDialog) return;

    final newest = incoming.first;
    _showingNewOrderDialog = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        _showingNewOrderDialog = false;
        return;
      }
      showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => Dialog(
          backgroundColor: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.lightPurple,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.notifications_active_rounded,
                          color: AppColors.primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'New Order Received!',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          'Order #${newest.id}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      Text(
                        '₹${newest.total.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text.rich(
                    TextSpan(
                      text: 'Customer: ',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.primaryText,
                      ),
                      children: [
                        TextSpan(
                          text: newest.customerName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    newest.itemsSummary,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  if (newest.rxImageUrl != null && newest.rxImageUrl!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () => openRxFullScreenViewer(
                        ctx,
                        title: 'Prescription · #${newest.id}',
                        subtitle:
                            '${newest.customerName} • ${newest.rxDoctorName ?? 'Uploaded Rx'}',
                        imageUrl: newest.rxImageUrl!,
                      ),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              height: 150,
                              width: double.infinity,
                              child: _buildRxPreview(newest.rxImageUrl!),
                            ),
                          ),
                          Positioned(
                            right: 8,
                            bottom: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryText
                                    .withValues(alpha: 0.8),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.fullscreen_rounded,
                                    size: 16,
                                    color: AppColors.white,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Full Screen & Zoom',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (newest.needsRx) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warningBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.assignment_late_rounded,
                            size: 15,
                            color: AppColors.warning,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Requires Prescription Verification',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.warning,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: () async {
                            Navigator.of(ctx).pop();
                            await PharmacyService.instance.acceptOrder(
                              newest,
                              verifyRx: newest.needsRx,
                            );
                          },
                          style: ButtonStyle(
                            backgroundColor: WidgetStateProperty.resolveWith((states) {
                              if (states.contains(WidgetState.pressed)) {
                                return const Color(0xFF146640);
                              }
                              if (states.contains(WidgetState.hovered)) {
                                return const Color(0xFF187A4D);
                              }
                              return AppColors.success;
                            }),
                            foregroundColor:
                                const WidgetStatePropertyAll(AppColors.white),
                            overlayColor: WidgetStatePropertyAll(
                              AppColors.white.withValues(alpha: 0.12),
                            ),
                            elevation: WidgetStateProperty.resolveWith((states) {
                              return states.contains(WidgetState.hovered)
                                  ? 4.0
                                  : 0.0;
                            }),
                            mouseCursor: const WidgetStatePropertyAll(
                              SystemMouseCursors.click,
                            ),
                            padding: const WidgetStatePropertyAll(
                              EdgeInsets.symmetric(vertical: 14),
                            ),
                            shape: const WidgetStatePropertyAll(StadiumBorder()),
                          ),
                          child: const Text(
                            'Accept',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () async {
                            Navigator.of(ctx).pop();
                            await PharmacyService.instance.declineOrder(newest);
                          },
                          style: ButtonStyle(
                            backgroundColor: WidgetStateProperty.resolveWith((states) {
                              if (states.contains(WidgetState.pressed)) {
                                return const Color(0xFF962828);
                              }
                              if (states.contains(WidgetState.hovered)) {
                                return const Color(0xFFB33232);
                              }
                              return AppColors.error;
                            }),
                            foregroundColor:
                                const WidgetStatePropertyAll(AppColors.white),
                            overlayColor: WidgetStatePropertyAll(
                              AppColors.white.withValues(alpha: 0.12),
                            ),
                            elevation: WidgetStateProperty.resolveWith((states) {
                              return states.contains(WidgetState.hovered)
                                  ? 4.0
                                  : 0.0;
                            }),
                            mouseCursor: const WidgetStatePropertyAll(
                              SystemMouseCursors.click,
                            ),
                            padding: const WidgetStatePropertyAll(
                              EdgeInsets.symmetric(vertical: 14),
                            ),
                            shape: const WidgetStatePropertyAll(StadiumBorder()),
                          ),
                          child: const Text(
                            'Decline',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ).whenComplete(() {
        _showingNewOrderDialog = false;
      });
    });
  }

  void _navigateTab(int index, {PharmacyOrderRecord? selectedOrder}) {
    setState(() {
      _tab = index;
      if (selectedOrder != null) {
        _focusedOrder = selectedOrder;
      }
    });
  }

  void _openNotificationsSheet(BuildContext context, String uid) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.55,
        minChildSize: 0.35,
        maxChildSize: 0.85,
        expand: false,
        builder: (_, scrollCtrl) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Pharmacy Notifications',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryText,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Done'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: PharmacyService.instance.watchNotifications(uid),
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final items = snap.data ?? const [];
                    if (items.isEmpty) {
                      return const Center(
                        child: Text(
                          'No notifications yet.\nReal-time alerts for orders, Rx uploads, and riders appear here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      );
                    }
                    return ListView.separated(
                      controller: scrollCtrl,
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final n = items[i];
                        final isRead = n['isRead'] == true;
                        return InkWell(
                          onTap: () {
                            if (!isRead) {
                              PharmacyService.instance
                                  .markNotificationRead(n['id'] as String);
                            }
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isRead
                                  ? AppColors.background
                                  : AppColors.lightPurple,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isRead
                                    ? AppColors.border
                                    : AppColors.lightPurpleBorder,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (n['title'] as String?) ?? 'Notification',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryText,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  (n['body'] as String?) ?? '',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openProfileSheet(BuildContext context, PharmacyProfile profile) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.lightPurple,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Image.asset(
                    'assets/images/medi_core_logo.png',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryText,
                        ),
                      ),
                      Text(
                        'Lic #${profile.licenceNumber} · ${profile.email}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      StatusBadge.success('Verified Pharmacy Partner'),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                await AuthService.instance.signOut();
                if (!context.mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (_) => false,
                );
              },
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Sign Out'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = AuthService.instance.currentUser?.uid;
    if (uid == null) {
      return const LoginScreen();
    }

    return StreamBuilder<PharmacyProfile?>(
      stream: PharmacyService.instance.watchPharmacyProfile(uid),
      builder: (context, profileSnap) {
        if (profileSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final profile = profileSnap.data ??
            PharmacyProfile(
              uid: uid,
              name: AuthService.instance.currentUser?.displayName ??
                  'Medi Core Pharmacy',
              ownerName: '',
              address: 'Verified Partner',
              phone: '',
              email: AuthService.instance.currentUser?.email ?? '',
              licenceNumber: 'Verified',
              isStoreOpen: true,
              approvalStatus: 'approved',
            );

        return StreamBuilder<List<PharmacyOrderRecord>>(
          stream: PharmacyService.instance.watchOrders(
            pharmacyUid: profile.uid,
            pharmacyName: profile.name,
          ),
          builder: (context, ordersSnap) {
            if (ordersSnap.hasError) {
              return Scaffold(
                backgroundColor: AppColors.background,
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Could not load orders: ${ordersSnap.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                ),
              );
            }
            final orders = ordersSnap.data ?? const <PharmacyOrderRecord>[];
            if (ordersSnap.hasData) {
              _checkForNewOrders(orders);
            }
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('prescriptions')
                  .where('pharmacyId', isEqualTo: profile.uid)
                  .snapshots(),
              builder: (context, rxSnap) {
                if (rxSnap.hasData) {
                  _checkForNewPrescriptions(rxSnap.data!.docs);
                }
                return _buildShellScaffold(context, profile, orders);
              },
            );
          },
        );
      },
    );
  }

  Widget _buildShellScaffold(
    BuildContext context,
    PharmacyProfile profile,
    List<PharmacyOrderRecord> orders,
  ) {

            final pages = <Widget>[
              PharmacyDashboardPage(
                profile: profile,
                orders: orders,
                onOpenNotifications: () => _openNotificationsSheet(context, profile.uid),
                onOpenProfile: () => _openProfileSheet(context, profile),
                onNavigateTab: _navigateTab,
              ),
              VerifyRxPage(
                profile: profile,
                orders: orders,
                selectedOrder: _focusedOrder,
              ),
              PreparingOrdersPage(
                profile: profile,
                orders: orders,
                onOpenConnectAgent: (order) =>
                    _navigateTab(3, selectedOrder: order),
              ),
              ConnectAgentPage(
                profile: profile,
                orders: orders,
                selectedOrder: _focusedOrder,
              ),
            ];

            return Scaffold(
              backgroundColor: AppColors.background,
              body: SafeArea(
                child: IndexedStack(index: _tab, children: pages),
              ),
              bottomNavigationBar: Container(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: NavigationBar(
                  selectedIndex: _tab,
                  onDestinationSelected: (i) => setState(() => _tab = i),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.receipt_long_outlined),
                      selectedIcon: Icon(Icons.receipt_long_rounded),
                      label: 'Orders',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.fact_check_outlined),
                      selectedIcon: Icon(Icons.fact_check_rounded),
                      label: 'Verify Rx',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.inventory_2_outlined),
                      selectedIcon: Icon(Icons.inventory_2_rounded),
                      label: 'Preparing',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.two_wheeler_outlined),
                      selectedIcon: Icon(Icons.two_wheeler_rounded),
                      label: 'Agents',
                    ),
                  ],
                ),
              ),
            );
  }
}
