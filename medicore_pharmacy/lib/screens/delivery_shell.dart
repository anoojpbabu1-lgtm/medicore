import 'package:material_ui/material_ui.dart';
import '../core/app_colors.dart';
import '../modules/delivery_partner/models/delivery_models.dart';
import '../modules/delivery_partner/screens/active_delivery_screen.dart';
import '../modules/delivery_partner/screens/delivery_dashboard_page.dart';
import '../modules/delivery_partner/screens/delivery_history_page.dart';
import '../modules/delivery_partner/screens/earnings_page.dart';
import '../modules/delivery_partner/screens/my_orders_page.dart';
import '../modules/delivery_partner/screens/profile_page.dart';
import '../modules/delivery_partner/screens/route_navigation_screen.dart';
import '../modules/delivery_partner/screens/support_screen.dart';
import '../modules/delivery_partner/services/delivery_service.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

class DeliveryShell extends StatefulWidget {
  const DeliveryShell({super.key});

  @override
  State<DeliveryShell> createState() => _DeliveryShellState();
}

class _DeliveryShellState extends State<DeliveryShell> {
  int _tab = 0;
  final Set<String> _knownOrderIds = <String>{};
  bool _initialOrdersLoaded = false;
  bool _showingNewOrderDialog = false;

  void _checkForNewRequests(
    List<DeliveryOrderRecord> orders,
    DeliveryPartnerProfile profile,
  ) {
    if (!_initialOrdersLoaded) {
      _knownOrderIds.addAll(orders.map((o) => o.id));
      _initialOrdersLoaded = true;
      return;
    }

    final incoming = orders
        .where((o) => o.isNewRequest && !_knownOrderIds.contains(o.id))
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
                    '${newest.pharmacyName} • ${newest.itemCount} item(s) • ${newest.deliveryAddress}',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: () async {
                            Navigator.of(ctx).pop();
                            await DeliveryService.instance.acceptOrder(
                              order: newest,
                              profile: profile,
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
                            await DeliveryService.instance.rejectOrder(
                              newest,
                              profile.uid,
                            );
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

  void _openNotificationsSheet(BuildContext context) {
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Delivery Notifications',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryText,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'New pharmacy pickup assignments and order ready alerts appear here in real time.',
              style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Done'),
              ),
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

    return StreamBuilder<DeliveryPartnerProfile?>(
      stream: DeliveryService.instance.watchProfile(uid),
      builder: (context, profileSnap) {
        if (profileSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final profile = profileSnap.data ??
            DeliveryPartnerProfile(
              uid: uid,
              name: AuthService.instance.currentUser?.displayName ??
                  'Delivery Partner',
              email: AuthService.instance.currentUser?.email ?? '',
              phone: '',
              vehicle: 'Two-Wheeler',
              partnerId: 'MC-DP',
              isOnline: false,
              rating: 4.94,
              completedDeliveries: 0,
              approvalStatus: 'approved',
            );

        return StreamBuilder<List<DeliveryOrderRecord>>(
          stream: DeliveryService.instance.watchOrders(uid),
          builder: (context, ordersSnap) {
            final orders = ordersSnap.data ?? const <DeliveryOrderRecord>[];
            if (ordersSnap.hasData) {
              _checkForNewRequests(orders, profile);
            }

            final pages = <Widget>[
              DeliveryDashboardPage(
                profile: profile,
                orders: orders,
                onOpenNotifications: () => _openNotificationsSheet(context),
                onNavigateTab: (i) {
                  if (i == 4) {
                    setState(() => _tab = 4);
                  } else {
                    setState(() => _tab = i);
                  }
                },
                onOpenOrderDetails: (o) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ActiveDeliveryScreen(
                        orderId: o.id,
                        profile: profile,
                      ),
                    ),
                  );
                },
                onOpenDirections: (o) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RouteNavigationScreen(
                        order: o,
                        profile: profile,
                      ),
                    ),
                  );
                },
              ),
              MyOrdersPage(profile: profile, orders: orders),
              EarningsPage(profile: profile, orders: orders),
              DeliveryHistoryPage(orders: orders),
              ProfilePage(profile: profile),
            ];

            return Scaffold(
              backgroundColor: AppColors.background,
              floatingActionButton: _tab == 0
                  ? null
                  : (_tab == 4
                      ? FloatingActionButton.extended(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.white,
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SupportScreen(profile: profile),
                              ),
                            );
                          },
                          icon: const Icon(Icons.headset_mic_outlined, size: 18),
                          label: const Text('Support'),
                        )
                      : null),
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
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home_rounded),
                      label: 'Home',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.inventory_2_outlined),
                      selectedIcon: Icon(Icons.inventory_2_rounded),
                      label: 'Orders',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.account_balance_wallet_outlined),
                      selectedIcon: Icon(Icons.account_balance_wallet_rounded),
                      label: 'Earnings',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.history_rounded),
                      selectedIcon: Icon(Icons.history_rounded),
                      label: 'History',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.person_outline_rounded),
                      selectedIcon: Icon(Icons.person_rounded),
                      label: 'Profile',
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
