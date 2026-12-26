import 'package:flutter/material.dart';
import '../core/app_colors.dart';

class AdminNavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const AdminNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}

const adminNavItems = [
  AdminNavItem(
    label: 'Overview',
    icon: Icons.grid_view_outlined,
    activeIcon: Icons.grid_view_rounded,
  ),
  AdminNavItem(
    label: 'Orders',
    icon: Icons.receipt_long_outlined,
    activeIcon: Icons.receipt_long_rounded,
  ),
  AdminNavItem(
    label: 'Users',
    icon: Icons.people_outline_rounded,
    activeIcon: Icons.people_rounded,
  ),
  AdminNavItem(
    label: 'Pharmacies',
    icon: Icons.storefront_outlined,
    activeIcon: Icons.storefront_rounded,
  ),
  AdminNavItem(
    label: 'Delivery Partners',
    icon: Icons.delivery_dining_outlined,
    activeIcon: Icons.delivery_dining_rounded,
  ),
  AdminNavItem(
    label: 'Inventory / Medicines',
    icon: Icons.medication_outlined,
    activeIcon: Icons.medication_rounded,
  ),
  AdminNavItem(
    label: 'Payments & Revenue',
    icon: Icons.account_balance_wallet_outlined,
    activeIcon: Icons.account_balance_wallet_rounded,
  ),
  AdminNavItem(
    label: 'Analytics & Reports',
    icon: Icons.analytics_outlined,
    activeIcon: Icons.analytics_rounded,
  ),
  AdminNavItem(
    label: 'Notifications',
    icon: Icons.notifications_none_rounded,
    activeIcon: Icons.notifications_rounded,
  ),
  AdminNavItem(
    label: 'Support & Complaints',
    icon: Icons.support_agent_outlined,
    activeIcon: Icons.support_agent_rounded,
  ),
  AdminNavItem(
    label: 'Settings',
    icon: Icons.settings_outlined,
    activeIcon: Icons.settings_rounded,
  ),
];

/// Fixed left sidebar (desktop) and drawer content (tablet/mobile).
class AdminSidebar extends StatelessWidget {
  final int selectedIndex;
  final int unreadNotifications;
  final ValueChanged<int> onSelect;
  final VoidCallback onLogout;

  const AdminSidebar({
    super.key,
    required this.selectedIndex,
    required this.unreadNotifications,
    required this.onSelect,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 244,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.outlineVariant)),
      ),
      child: Column(
        children: [
          // Brand Header
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: AppColors.secondary,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Image.asset(
                    'assets/images/medi_core_logo.png',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Medi Core',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      Text(
                        'Admin Console',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.outlineVariant),
          const SizedBox(height: 10),

          // Navigation Items
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: adminNavItems.length,
              itemBuilder: (context, i) {
                final item = adminNavItems[i];
                final active = i == selectedIndex;
                final showBadge = i == 8 && unreadNotifications > 0;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Material(
                    color: active ? AppColors.secondary : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                    child: InkWell(
                      onTap: () => onSelect(i),
                      borderRadius: BorderRadius.circular(11),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              active ? item.activeIcon : item.icon,
                              size: 19,
                              color: active
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: active
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: active
                                      ? AppColors.primary
                                      : AppColors.textBody,
                                ),
                              ),
                            ),
                            if (showBadge)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '$unreadNotifications',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const Divider(height: 1, color: AppColors.outlineVariant),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(11),
              child: InkWell(
                onTap: onLogout,
                borderRadius: BorderRadius.circular(11),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      Icon(
                        Icons.logout_rounded,
                        size: 19,
                        color: AppColors.textMuted,
                      ),
                      SizedBox(width: 11),
                      Text(
                        'Logout',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textBody,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
