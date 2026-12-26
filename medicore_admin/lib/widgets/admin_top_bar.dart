import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../services/auth_service.dart';

class AdminTopBar extends StatelessWidget {
  final String title;
  final bool showMenuButton;
  final VoidCallback? onOpenDrawer;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final String dateRange;
  final ValueChanged<String> onDateRangeChanged;
  final int unreadNotifications;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenSettings;
  final VoidCallback onLogout;

  const AdminTopBar({
    super.key,
    required this.title,
    required this.showMenuButton,
    this.onOpenDrawer,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.dateRange,
    required this.onDateRangeChanged,
    required this.unreadNotifications,
    required this.onOpenNotifications,
    required this.onOpenSettings,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 720;

    return Container(
      height: 66,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 22),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.outlineVariant)),
      ),
      child: Row(
        children: [
          if (showMenuButton) ...[
            IconButton(
              onPressed: onOpenDrawer,
              icon: const Icon(Icons.menu_rounded),
              tooltip: 'Navigation menu',
            ),
            const SizedBox(width: 4),
          ],

          if (isMobile) ...[
            Container(
              width: 32,
              height: 32,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Image.asset(
                'assets/images/medi_core_logo.png',
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Medi Core',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            // Global search bar on tablet & desktop
            Expanded(
              flex: 5,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: SizedBox(
                  height: 40,
                  child: TextField(
                    onChanged: onSearchChanged,
                    decoration: InputDecoration(
                      hintText: 'Search orders, users, pharmacies, or partners...',
                      hintStyle: const TextStyle(fontSize: 12.5),
                      prefixIcon: const Icon(Icons.search_rounded, size: 18),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(11),
                        borderSide:
                            const BorderSide(color: AppColors.outlineVariant),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(11),
                        borderSide:
                            const BorderSide(color: AppColors.outlineVariant),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const Spacer(),
            // Date Range Picker Pill
            PopupMenuButton<String>(
              onSelected: onDateRangeChanged,
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'Today', child: Text('Today')),
                PopupMenuItem(value: 'Last 7 Days', child: Text('Last 7 Days')),
                PopupMenuItem(value: 'Last 30 Days', child: Text('Last 30 Days')),
                PopupMenuItem(value: 'Last 3 Months', child: Text('Last 3 Months')),
              ],
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.secondary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 13.5,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      dateRange,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],

          // Notifications Bell
          Stack(
            children: [
              IconButton(
                onPressed: onOpenNotifications,
                icon: const Icon(Icons.notifications_none_rounded),
                tooltip: 'Notifications',
              ),
              if (unreadNotifications > 0)
                Positioned(
                  right: 7,
                  top: 7,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$unreadNotifications',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 6),

          // Live Admin Profile Dropdown
          _AdminProfileMenu(
            compact: isMobile,
            onOpenSettings: onOpenSettings,
            onLogout: onLogout,
          ),
        ],
      ),
    );
  }
}

class _AdminProfileMenu extends StatelessWidget {
  final bool compact;
  final VoidCallback onOpenSettings;
  final VoidCallback onLogout;

  const _AdminProfileMenu({
    required this.compact,
    required this.onOpenSettings,
    required this.onLogout,
  });

  String _adminNameFromAuth() {
    final user = AuthService.instance.currentUser;
    final dn = user?.displayName?.trim();
    if (dn != null && dn.isNotEmpty) return dn;
    final email = user?.email ?? '';
    if (email.contains('@')) {
      final p = email.split('@').first;
      if (p.isNotEmpty) return p[0].toUpperCase() + p.substring(1);
    }
    return 'Admin';
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser;
    final stream = user == null
        ? null
        : FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        final fsName = (snapshot.data?.data()?['name'] as String?)?.trim();
        final name =
            (fsName != null && fsName.isNotEmpty) ? fsName : _adminNameFromAuth();
        final initial = name.isNotEmpty ? name[0].toUpperCase() : 'A';

        return PopupMenuButton<String>(
          onSelected: (v) {
            if (v == 'settings') onOpenSettings();
            if (v == 'logout') onLogout();
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              enabled: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                    ),
                  ),
                  Text(
                    user?.email ?? 'Super Admin',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const PopupMenuDivider(),
            const PopupMenuItem(
              value: 'settings',
              child: Row(
                children: [
                  Icon(Icons.settings_outlined, size: 18),
                  SizedBox(width: 8),
                  Text('Admin Settings'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'logout',
              child: Row(
                children: [
                  Icon(Icons.logout_rounded, size: 18, color: AppColors.error),
                  SizedBox(width: 8),
                  Text('Logout', style: TextStyle(color: AppColors.error)),
                ],
              ),
            ),
          ],
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.primary,
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
              if (!compact) ...[
                const SizedBox(width: 9),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const Text(
                      'Super Admin',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 16,
                  color: AppColors.textMuted,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
