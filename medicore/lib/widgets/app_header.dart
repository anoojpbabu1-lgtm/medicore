import 'package:material_ui/material_ui.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import 'info_modals.dart';
import 'medi_logo.dart';

/// Responsive header: full website navigation bar on desktop/tablet,
/// and compact delivery location + action bar on mobile.
class AppHeader extends StatelessWidget {
  const AppHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (AppBreakpoints.isDesktop(width)) {
      return const _DesktopHeader();
    }
    return const _MobileTopBar();
  }
}

class _DesktopHeader extends StatelessWidget {
  const _DesktopHeader();

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final route = state.currentRoute;
    final width = MediaQuery.sizeOf(context).width;
    final showInlineSearch = width >= 1360;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppBreakpoints.maxContentWidth),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Row(
              children: [
                InkWell(
                  onTap: () => state.selectSection(AppSection.home),
                  borderRadius: BorderRadius.circular(12),
                  child: const MediLogo(size: 38),
                ),
                const SizedBox(width: 14),
                // Location Selector Pill
                InkWell(
                  onTap: () => showLocationPickerDialog(context),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.outline),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 5),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 140),
                          child: Text(
                            state.defaultAddress.shortLine,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryText,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: AppColors.secondaryText,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Primary Navigation Links (horizontally adaptive so it never overflows)
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _NavLink(
                          label: 'Home',
                          active:
                              route.isRoot && route.section == AppSection.home,
                          onTap: () => state.selectSection(AppSection.home),
                        ),
                        _NavLink(
                          label: 'Medicines',
                          active: route.isRoot &&
                              route.section == AppSection.medicines,
                          onTap: () => state.openMedicines(),
                        ),
                        _CategoriesDropdown(
                          onCategorySelected: (catId) =>
                              state.openMedicines(categoryId: catId),
                        ),
                        _NavLink(
                          label: 'Nearby Pharmacies',
                          active: route.isRoot &&
                              route.section == AppSection.pharmacies,
                          onTap: () => state.openPharmacyComparison(),
                        ),
                        _NavLink(
                          label: 'My Orders',
                          active: route.isRoot &&
                              route.section == AppSection.orders,
                          onTap: () => state.selectSection(AppSection.orders),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (showInlineSearch) ...[
                  SizedBox(
                    width: 210,
                    height: 38,
                    child: TextField(
                      textInputAction: TextInputAction.search,
                      onSubmitted: (val) => state.openMedicines(initialQuery: val),
                      style: const TextStyle(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Search medicines...',
                        hintStyle: const TextStyle(fontSize: 12.5),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 0,
                        ),
                        fillColor: AppColors.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppColors.outline),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ] else ...[
                  IconButton(
                    tooltip: 'Search medicines',
                    onPressed: () => state.openMedicines(),
                    icon: const Icon(Icons.search_rounded, color: AppColors.primary),
                  ),
                ],
                OutlinedButton.icon(
                  onPressed: state.openPrescriptionUpload,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    minimumSize: const Size(0, 38),
                  ),
                  icon: const Icon(Icons.upload_file_rounded, size: 17),
                  label: const Text('Upload Rx', style: TextStyle(fontSize: 12.5)),
                ),
                const SizedBox(width: 8),
                // Notifications Bell
                Stack(
                  children: [
                    IconButton(
                      tooltip: 'Notifications',
                      onPressed: () => showNotificationsDialog(context),
                      icon: const Icon(
                        Icons.notifications_none_rounded,
                        color: AppColors.primaryText,
                      ),
                    ),
                    if (state.unreadNotificationCount > 0)
                      Positioned(
                        right: 9,
                        top: 9,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                            color: AppColors.error,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 4),
                // Cart Button
                FilledButton.icon(
                  onPressed: state.openCart,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    minimumSize: const Size(0, 38),
                  ),
                  icon: const Icon(Icons.shopping_bag_outlined, size: 17),
                  label: Text(
                    state.cartItemCount > 0
                        ? 'Cart (${state.cartItemCount})'
                        : 'Cart',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
                const SizedBox(width: 8),
                // Login / Profile Button
                InkWell(
                  onTap: () {
                    if (state.isSignedIn) {
                      state.selectSection(AppSection.profile);
                    } else {
                      state.openAuth();
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: AppColors.primary,
                          child: Text(
                            state.isSignedIn
                                ? state.userProfile.initials
                                : '?',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          state.isSignedIn
                              ? state.userProfile.firstName
                              : 'Sign In',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavLink extends StatelessWidget {
  const _NavLink({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor:
              active ? AppColors.primary : AppColors.secondaryText,
          backgroundColor: active ? AppColors.secondary : Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: active ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _CategoriesDropdown extends StatelessWidget {
  const _CategoriesDropdown({required this.onCategorySelected});

  final ValueChanged<String> onCategorySelected;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    return PopupMenuButton<String>(
      tooltip: 'Browse categories',
      onSelected: onCategorySelected,
      itemBuilder: (context) => [
        for (final cat in state.categories)
          PopupMenuItem<String>(
            value: cat.id,
            child: Row(
              children: [
                Icon(cat.icon, size: 18, color: cat.iconColor),
                const SizedBox(width: 10),
                Text(cat.name),
              ],
            ),
          ),
      ],
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Categories',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.secondaryText,
              ),
            ),
            SizedBox(width: 2),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: AppColors.secondaryText,
            ),
          ],
        ),
      ),
    );
  }
}

class _MobileTopBar extends StatelessWidget {
  const _MobileTopBar();

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            const MediLogo(size: 34, showWordmark: false),
            const SizedBox(width: 10),
            Expanded(
              child: InkWell(
                onTap: () => showLocationPickerDialog(context),
                borderRadius: BorderRadius.circular(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Delivering to',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.secondaryText,
                          ),
                        ),
                        SizedBox(width: 2),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 14,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                    Text(
                      state.defaultAddress.shortLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Stack(
              children: [
                IconButton(
                  tooltip: 'Notifications',
                  onPressed: () => showNotificationsDialog(context),
                  icon: const Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.primaryText,
                  ),
                ),
                if (state.unreadNotificationCount > 0)
                  Positioned(
                    right: 9,
                    top: 9,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            Stack(
              children: [
                IconButton(
                  tooltip: 'Shopping Cart',
                  onPressed: state.openCart,
                  icon: const Icon(
                    Icons.shopping_bag_outlined,
                    color: AppColors.primary,
                  ),
                ),
                if (state.cartItemCount > 0)
                  Positioned(
                    right: 6,
                    top: 6,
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
                        '${state.cartItemCount}',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
