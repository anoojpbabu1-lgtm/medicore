import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../data/admin_store.dart';
import '../services/auth_service.dart';
import '../widgets/admin_sidebar.dart';
import '../widgets/admin_top_bar.dart';
import 'analytics_page.dart';
import 'delivery_partners_page.dart';
import 'inventory_page.dart';
import 'login_screen.dart';
import 'notifications_page.dart';
import 'orders_page.dart';
import 'overview_page.dart';
import 'payments_page.dart';
import 'pharmacies_page.dart';
import 'settings_page.dart';
import 'support_page.dart';
import 'users_page.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _tab = 0;
  String _searchQuery = '';
  String _dateRange = 'Last 30 Days';

  Future<void> _logout() async {
    await AuthService.instance.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _selectTab(int idx) {
    setState(() => _tab = idx);
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 1024;
    final isMobile = width < 720;
    final store = AdminStore.instance;

    final pages = <Widget>[
      OverviewPage(
        dateRange: _dateRange,
        onNavigateTab: _selectTab,
      ),
      OrdersPage(globalSearch: _searchQuery),
      UsersPage(globalSearch: _searchQuery),
      PharmaciesPage(globalSearch: _searchQuery),
      DeliveryPartnersPage(globalSearch: _searchQuery),
      InventoryPage(globalSearch: _searchQuery),
      PaymentsPage(dateRange: _dateRange),
      AnalyticsPage(dateRange: _dateRange),
      const NotificationsPage(),
      SupportPage(globalSearch: _searchQuery),
      SettingsPage(onLogout: _logout),
    ];

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final unread = store.unreadNotificationsCount;

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: AppColors.background,
          drawer: isDesktop
              ? null
              : Drawer(
                  child: SafeArea(
                    child: AdminSidebar(
                      selectedIndex: _tab,
                      unreadNotifications: unread,
                      onSelect: _selectTab,
                      onLogout: _logout,
                    ),
                  ),
                ),
          body: SafeArea(
            child: Row(
              children: [
                if (isDesktop)
                  AdminSidebar(
                    selectedIndex: _tab,
                    unreadNotifications: unread,
                    onSelect: _selectTab,
                    onLogout: _logout,
                  ),
                Expanded(
                  child: Column(
                    children: [
                      AdminTopBar(
                        title: adminNavItems[_tab].label,
                        showMenuButton: !isDesktop,
                        onOpenDrawer: () =>
                            _scaffoldKey.currentState?.openDrawer(),
                        searchQuery: _searchQuery,
                        onSearchChanged: (q) =>
                            setState(() => _searchQuery = q),
                        dateRange: _dateRange,
                        onDateRangeChanged: (d) =>
                            setState(() => _dateRange = d),
                        unreadNotifications: unread,
                        onOpenNotifications: () => _selectTab(8),
                        onOpenSettings: () => _selectTab(10),
                        onLogout: _logout,
                      ),
                      Expanded(
                        child: IndexedStack(index: _tab, children: pages),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: isMobile
              ? Container(
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: AppColors.outlineVariant),
                    ),
                  ),
                  child: NavigationBar(
                    height: 66,
                    backgroundColor: AppColors.surface,
                    indicatorColor: AppColors.secondary,
                    selectedIndex: _tab < 5 ? _tab : 0,
                    onDestinationSelected: _selectTab,
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.grid_view_outlined),
                        selectedIcon: Icon(Icons.grid_view_rounded,
                            color: AppColors.primary),
                        label: 'Overview',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.receipt_long_outlined),
                        selectedIcon: Icon(Icons.receipt_long_rounded,
                            color: AppColors.primary),
                        label: 'Orders',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.people_outline_rounded),
                        selectedIcon: Icon(Icons.people_rounded,
                            color: AppColors.primary),
                        label: 'Users',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.storefront_outlined),
                        selectedIcon: Icon(Icons.storefront_rounded,
                            color: AppColors.primary),
                        label: 'Pharmacy',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.delivery_dining_outlined),
                        selectedIcon: Icon(Icons.delivery_dining_rounded,
                            color: AppColors.primary),
                        label: 'Partners',
                      ),
                    ],
                  ),
                )
              : null,
        );
      },
    );
  }
}
