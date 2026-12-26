import 'package:material_ui/material_ui.dart';
import 'screens/auth_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/checkout_screen.dart';
import 'screens/home_screen.dart';
import 'screens/medicine_details_screen.dart';
import 'screens/medicines_screen.dart';
import 'screens/order_tracking_screen.dart';
import 'screens/orders_screen.dart';
import 'screens/pharmacy_comparison_screen.dart';
import 'screens/prescription_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/splash_screen.dart';
import 'state/app_state.dart';
import 'theme/app_colors.dart';
import 'widgets/app_header.dart';

/// Responsive application shell handling Splash, Desktop Website Header vs
/// Mobile Bottom Navigation, internal route transitions, and Toast notifications.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _lastToastSeen = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppStateScope.of(context);
    if (state.toastCounter > _lastToastSeen && state.toastMessage != null) {
      _lastToastSeen = state.toastCounter;
      final message = state.toastMessage!;
      final isError = state.toastIsError;
      final id = state.toastCounter;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              backgroundColor:
                  isError ? AppColors.error : AppColors.primaryText,
              duration: const Duration(seconds: 2),
              content: Row(
                children: [
                  Icon(
                    isError
                        ? Icons.error_outline_rounded
                        : Icons.check_circle_outline_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      message,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        state.clearToast(id);
      });
    }
  }

  Widget _buildActivePage(AppRouteEntry route) {
    if (route.secondaryPage != null) {
      return switch (route.secondaryPage!) {
        SecondaryPageType.medicineDetails => MedicineDetailsScreen(
            medicineId: route.medicineId ?? 'paracetamol_500',
          ),
        SecondaryPageType.prescription => const PrescriptionScreen(),
        SecondaryPageType.cart => const CartScreen(),
        SecondaryPageType.checkout => const CheckoutScreen(),
        SecondaryPageType.orderTracking => OrderTrackingScreen(
            orderId: route.orderId ?? 'MC-2026-8492',
          ),
        SecondaryPageType.auth => AuthScreen(
            startInRegister: route.authStartInRegister,
          ),
      };
    }

    return switch (route.section) {
      AppSection.home => const HomeScreen(),
      AppSection.medicines => const MedicinesScreen(),
      AppSection.pharmacies => const PharmacyComparisonScreen(),
      AppSection.orders => const OrdersScreen(),
      AppSection.profile => const ProfileScreen(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);

    if (state.showSplash) {
      return const SplashScreen();
    }

    if (!state.isSignedIn) {
      return const AuthScreen();
    }

    final route = state.currentRoute;
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = AppBreakpoints.isDesktop(width);
    final showMobileBottomNav = !isDesktop && route.isRoot;
    final showTopHeader = isDesktop || route.isRoot;

    return PopScope(
      canPop: !state.canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          state.popRoute();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(
          children: [
            if (showTopHeader) const AppHeader(),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: KeyedSubtree(
                  key: ValueKey(
                    '${route.section}_${route.secondaryPage}_${route.medicineId}_${route.orderId}',
                  ),
                  child: _buildActivePage(route),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: showMobileBottomNav
            ? Container(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.outline)),
                ),
                child: NavigationBar(
                  backgroundColor: AppColors.background,
                  indicatorColor: AppColors.secondary,
                  selectedIndex: route.section.index,
                  onDestinationSelected: (idx) =>
                      state.selectSection(AppSection.values[idx]),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(
                        Icons.home_rounded,
                        color: AppColors.primary,
                      ),
                      label: 'Home',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.medication_outlined),
                      selectedIcon: Icon(
                        Icons.medication_rounded,
                        color: AppColors.primary,
                      ),
                      label: 'Medicines',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.compare_arrows_rounded),
                      selectedIcon: Icon(
                        Icons.compare_arrows_rounded,
                        color: AppColors.primary,
                      ),
                      label: 'Compare',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.receipt_long_outlined),
                      selectedIcon: Icon(
                        Icons.receipt_long_rounded,
                        color: AppColors.primary,
                      ),
                      label: 'My Orders',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.person_outline_rounded),
                      selectedIcon: Icon(
                        Icons.person_rounded,
                        color: AppColors.primary,
                      ),
                      label: 'Profile',
                    ),
                  ],
                ),
              )
            : null,
      ),
    );
  }
}
