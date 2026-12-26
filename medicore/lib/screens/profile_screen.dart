import 'package:material_ui/material_ui.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/app_footer.dart';
import '../widgets/info_modals.dart';
import '../widgets/product_card.dart';

/// Customer Profile screen containing Personal Information, Edit Profile,
/// Saved Addresses, My Orders, My Prescriptions, Wishlist, Notifications, and Logout.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _selectedSectionIdx = 0;
  bool _editingProfile = false;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    final profile = AppStateScope.of(context).userProfile;
    _nameCtrl = TextEditingController(text: profile.fullName);
    _emailCtrl = TextEditingController(text: profile.email);
    _phoneCtrl = TextEditingController(text: profile.phone);
    _initialized = true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = AppBreakpoints.isDesktop(width);

    if (!state.isSignedIn) {
      return SingleChildScrollView(
        child: Column(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 48,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.outline),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: const BoxDecoration(
                            color: AppColors.secondary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.person_outline_rounded,
                            size: 42,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Sign in to your Medi Core Account',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Manage saved addresses, digital prescriptions, wishlist items, and live order tracking.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.secondaryText,
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () => state.openAuth(),
                            child: const Text('Sign In'),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () =>
                                state.openAuth(startInRegister: true),
                            child: const Text('Create Account'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const AppFooter(),
          ],
        ),
      );
    }

    final user = state.userProfile;

    return SingleChildScrollView(
      child: Column(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppBreakpoints.maxContentWidth,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isDesktop ? 24 : 16,
                  vertical: 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Profile Banner Header
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.outline),
                        boxShadow: AppColors.cardShadow,
                      ),
                      child: Wrap(
                        spacing: 16,
                        runSpacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircleAvatar(
                                radius: 30,
                                backgroundColor: AppColors.primary,
                                child: Text(
                                  user.initials,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.fullName,
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primaryText,
                                    ),
                                  ),
                                  Text(
                                    '${user.email} • ${user.phone}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.secondaryText,
                                    ),
                                  ),
                                  Text(
                                    user.memberSince,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          OutlinedButton.icon(
                            onPressed: state.logout,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.error,
                              side: const BorderSide(color: AppColors.error),
                            ),
                            icon: const Icon(Icons.logout_rounded, size: 18),
                            label: const Text('Logout'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Section Selector Pills
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _tabChip(0, 'Personal & Addresses', Icons.person_outline_rounded),
                          const SizedBox(width: 8),
                          _tabChip(1, 'My Orders (${state.orders.length})', Icons.receipt_long_rounded),
                          const SizedBox(width: 8),
                          _tabChip(2, 'My Prescriptions (${state.prescriptions.length})', Icons.document_scanner_rounded),
                          const SizedBox(width: 8),
                          _tabChip(3, 'Wishlist (${state.wishlistIds.length})', Icons.favorite_border_rounded),
                          const SizedBox(width: 8),
                          _tabChip(4, 'Notifications (${state.unreadNotificationCount})', Icons.notifications_none_rounded),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    if (_selectedSectionIdx == 0) _buildAccountAndAddresses(context, state),
                    if (_selectedSectionIdx == 1) _buildOrdersPanel(state),
                    if (_selectedSectionIdx == 2) _buildPrescriptionsPanel(state),
                    if (_selectedSectionIdx == 3) _buildWishlistPanel(state, width),
                    if (_selectedSectionIdx == 4) _buildNotificationsPanel(state),
                  ],
                ),
              ),
            ),
          ),
          const AppFooter(),
        ],
      ),
    );
  }

  Widget _tabChip(int idx, String label, IconData icon) {
    final active = _selectedSectionIdx == idx;
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 16,
        color: active ? AppColors.primary : AppColors.secondaryText,
      ),
      label: Text(label),
      selected: active,
      onSelected: (_) => setState(() => _selectedSectionIdx = idx),
    );
  }

  Widget _buildAccountAndAddresses(BuildContext context, AppState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Personal Information',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      if (_editingProfile) {
                        state.updateProfile(
                          fullName: _nameCtrl.text,
                          email: _emailCtrl.text,
                          phone: _phoneCtrl.text,
                        );
                      }
                      setState(() => _editingProfile = !_editingProfile);
                    },
                    icon: Icon(
                      _editingProfile ? Icons.save_rounded : Icons.edit_outlined,
                      size: 17,
                    ),
                    label: Text(_editingProfile ? 'Save Changes' : 'Edit Profile'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_editingProfile) ...[
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email Address'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Phone Number'),
                ),
              ] else ...[
                _kv('Full Name', state.userProfile.fullName),
                const SizedBox(height: 8),
                _kv('Email', state.userProfile.email),
                const SizedBox(height: 8),
                _kv('Phone Number', state.userProfile.phone),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Saved Addresses',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => showLocationPickerDialog(context),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add Address'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (final addr in state.addresses)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: addr.isDefault
                        ? AppColors.secondary.withValues(alpha: 0.45)
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color:
                          addr.isDefault ? AppColors.primary : AppColors.outline,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  addr.label,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                                if (addr.isDefault) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'Default',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${addr.fullLine} • ${addr.phone}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!addr.isDefault)
                        TextButton(
                          onPressed: () => state.selectDefaultAddress(addr.id),
                          child: const Text('Set Default'),
                        ),
                      IconButton(
                        onPressed: () => state.deleteAddress(addr.id),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOrdersPanel(AppState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final o in state.orders)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.outline),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '#${o.id} • ${o.pharmacyName}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                      Text(
                        '${o.totalItemCount} items • ₹${o.total.toStringAsFixed(0)} • ${o.placedAt}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  onPressed: () => state.openOrderTracking(o.id),
                  child: const Text('Track'),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildPrescriptionsPanel(AppState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: state.openPrescriptionUpload,
            icon: const Icon(Icons.upload_file_rounded, size: 18),
            label: const Text('Upload New Prescription'),
          ),
        ),
        const SizedBox(height: 12),
        for (final rx in state.prescriptions)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.outline),
            ),
            child: Row(
              children: [
                const Icon(Icons.description_outlined, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '#${rx.id} • ${rx.attachment.fileName}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        '${rx.pharmacyName} • ${rx.reviewerNote}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: state.openPrescriptionUpload,
                  child: const Text('View'),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildWishlistPanel(AppState state, double width) {
    final saved = state.wishlistIds.map(state.medicineById).toList();
    if (saved.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.outline),
        ),
        child: const Center(
          child: Text('No saved medicines in your wishlist yet.'),
        ),
      );
    }
    final cols = width >= 1140
        ? 4
        : width >= 780
            ? 3
            : 2;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: saved.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: width < 640 ? 270 : 304,
      ),
      itemBuilder: (context, idx) => ProductCard(
        medicine: saved[idx],
        compact: width < 640,
      ),
    );
  }

  Widget _buildNotificationsPanel(AppState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: state.markAllNotificationsRead,
            child: const Text('Mark all as read'),
          ),
        ),
        for (final n in state.notifications)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: n.isRead
                  ? AppColors.background
                  : AppColors.secondary.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.outline),
            ),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: AppColors.secondary,
                child: Icon(
                  n.category == 'order'
                      ? Icons.local_shipping_outlined
                      : n.category == 'rx'
                          ? Icons.receipt_long_outlined
                          : Icons.local_offer_outlined,
                  color: AppColors.primary,
                ),
              ),
              title: Text(
                n.title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                '${n.body}\n${n.timeAgo}',
                style: const TextStyle(fontSize: 12.5),
              ),
              onTap: () {
                state.markNotificationRead(n.id);
                if (n.relatedOrderId != null) {
                  state.openOrderTracking(n.relatedOrderId!);
                }
              },
            ),
          ),
      ],
    );
  }

  Widget _kv(String k, String v) {
    return Row(
      children: [
        SizedBox(
          width: 120,
          child: Text(
            k,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.secondaryText,
            ),
          ),
        ),
        Expanded(
          child: Text(
            v,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryText,
            ),
          ),
        ),
      ],
    );
  }
}
