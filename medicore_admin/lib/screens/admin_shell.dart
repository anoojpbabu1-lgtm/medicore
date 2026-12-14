import 'package:flutter/material.dart';
import 'approvals_page.dart';
import 'login_screen.dart';
import 'orders_page.dart';
import 'overview_page.dart';
import 'users_page.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _tab = 0;

  static const _titles = ['Overview', 'Approvals', 'Orders', 'Users'];

  final _pages = const <Widget>[
    OverviewPage(),
    ApprovalsPage(),
    OrdersPage(),
    UsersPage(),
  ];

  void _logout() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    // wide screen (Chrome / tablet) = side menu, phone = bottom tabs
    final wide = MediaQuery.of(context).size.width >= 800;

    return Scaffold(
      appBar: AppBar(
        title: Text('Medi Core Admin · ${_titles[_tab]}'),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout),
        ],
      ),
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _tab,
                  onDestinationSelected: (i) => setState(() => _tab = i),
                  labelType: NavigationRailLabelType.all,
                  destinations: const [
                    NavigationRailDestination(
                        icon: Icon(Icons.dashboard_outlined),
                        label: Text('Overview')),
                    NavigationRailDestination(
                        icon: Icon(Icons.verified_user_outlined),
                        label: Text('Approvals')),
                    NavigationRailDestination(
                        icon: Icon(Icons.receipt_long_outlined),
                        label: Text('Orders')),
                    NavigationRailDestination(
                        icon: Icon(Icons.people_outline),
                        label: Text('Users')),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: IndexedStack(index: _tab, children: _pages)),
              ],
            )
          : IndexedStack(index: _tab, children: _pages),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: (i) => setState(() => _tab = i),
              destinations: const [
                NavigationDestination(
                    icon: Icon(Icons.dashboard_outlined), label: 'Overview'),
                NavigationDestination(
                    icon: Icon(Icons.verified_user_outlined),
                    label: 'Approvals'),
                NavigationDestination(
                    icon: Icon(Icons.receipt_long_outlined), label: 'Orders'),
                NavigationDestination(
                    icon: Icon(Icons.people_outline), label: 'Users'),
              ],
            ),
    );
  }
}