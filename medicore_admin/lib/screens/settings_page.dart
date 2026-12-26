import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../data/admin_store.dart';
import '../services/auth_service.dart';
import '../widgets/admin_card.dart';
import '../widgets/status_chip.dart';

class SettingsPage extends StatelessWidget {
  final VoidCallback onLogout;
  const SettingsPage({super.key, required this.onLogout});

  Future<void> _sendPasswordReset(BuildContext context, String? email) async {
    if (email == null || email.isEmpty) return;
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Password reset link sent to $email')),
      );
    } on FirebaseAuthException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Could not send reset email')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AdminStore.instance;
    final user = AuthService.instance.currentUser;
    final isWide = MediaQuery.of(context).size.width >= 860;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return SingleChildScrollView(
          padding: EdgeInsets.all(isWide ? 24 : 16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AdminPageHeader(
                    title: 'Admin Settings',
                    subtitle:
                        'Profile, roles, delivery fees, and account security.',
                  ),
                  const SizedBox(height: 16),

                  // Admin Profile Card
                  AdminCard(
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: AppColors.primary,
                          child: Text(
                            (user?.email?.isNotEmpty == true)
                                ? user!.email![0].toUpperCase()
                                : 'A',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.displayName?.isNotEmpty == true
                                    ? user!.displayName!
                                    : 'Medi Core Admin',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                '${user?.email ?? 'admin@medicore.app'} · Super Admin',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusChip.success('Verified'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Delivery & Payments
                  AdminCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Delivery & Payments',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        _settingRow(
                          'Base Delivery Fee',
                          '₹${store.baseDeliveryFee.toStringAsFixed(2)}',
                        ),
                        _settingRow(
                          'Free Delivery Above',
                          '₹${store.freeDeliveryAbove.toStringAsFixed(2)}',
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: store.codEnabled,
                          activeThumbColor: AppColors.primary,
                          onChanged: (v) => store.updateDeliverySettings(
                            baseFee: store.baseDeliveryFee,
                            freeAbove: store.freeDeliveryAbove,
                            cod: v,
                            twoFactor: store.twoFactorEnabled,
                          ),
                          title: const Text(
                            'Cash on Delivery (COD)',
                            style: TextStyle(fontSize: 13.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Security & Roles
                  AdminCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Security & Access',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.admin_panel_settings_outlined,
                              color: AppColors.primary),
                          title: const Text('Roles & Permissions'),
                          subtitle: const Text(
                            'Firestore role-based access (admin, pharmacy, delivery, customer)',
                            style: TextStyle(fontSize: 12),
                          ),
                          trailing: StatusChip.info('Active'),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.lock_reset_rounded,
                              color: AppColors.primary),
                          title: const Text('Change Password'),
                          subtitle: const Text(
                            'Send a Firebase password reset link to your admin email',
                            style: TextStyle(fontSize: 12),
                          ),
                          trailing: OutlinedButton(
                            onPressed: () =>
                                _sendPasswordReset(context, user?.email),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 34),
                            ),
                            child: const Text('Send Link'),
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: store.twoFactorEnabled,
                          activeThumbColor: AppColors.primary,
                          onChanged: (v) => store.updateDeliverySettings(
                            baseFee: store.baseDeliveryFee,
                            freeAbove: store.freeDeliveryAbove,
                            cod: store.codEnabled,
                            twoFactor: v,
                          ),
                          title: const Text(
                            'Two-Factor Authentication (2FA)',
                            style: TextStyle(fontSize: 13.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  OutlinedButton.icon(
                    onPressed: onLogout,
                    icon: const Icon(Icons.logout_rounded, color: AppColors.error),
                    label: const Text(
                      'Logout',
                      style: TextStyle(color: AppColors.error),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _settingRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 13, color: AppColors.textBody)),
          Text(value,
              style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark)),
        ],
      ),
    );
  }
}
