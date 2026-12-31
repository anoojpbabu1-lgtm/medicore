import 'package:material_ui/material_ui.dart';
import '../../../core/app_colors.dart';
import '../../../screens/login_screen.dart';
import '../../../services/auth_service.dart';
import '../../../services/face_verification_service.dart';
import '../../../widgets/live_camera_capture.dart';
import '../../../shared/widgets/medi_card.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/delivery_models.dart';
import '../services/delivery_service.dart';
import 'support_screen.dart';

class ProfilePage extends StatelessWidget {
  final DeliveryPartnerProfile profile;

  const ProfilePage({super.key, required this.profile});

  Future<void> _editProfileDialog(BuildContext context) async {
    final nameCtrl = TextEditingController(text: profile.name);
    final phoneCtrl = TextEditingController(text: profile.phone);
    final vehicleCtrl = TextEditingController(text: profile.vehicle);

    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Account Settings'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Full Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneCtrl,
              decoration: const InputDecoration(labelText: 'Phone Number'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: vehicleCtrl,
              decoration: const InputDecoration(labelText: 'Vehicle Info'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (save == true) {
      await DeliveryService.instance.updateProfileDetails(
        uid: profile.uid,
        name: nameCtrl.text,
        phone: phoneCtrl.text,
        vehicle: vehicleCtrl.text,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated')),
        );
      }
    }

    nameCtrl.dispose();
    phoneCtrl.dispose();
    vehicleCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        const Text(
          'Partner Profile',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryText,
          ),
        ),
        const SizedBox(height: 14),

        // Profile Card
        MediCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.lightPurple,
                child: Text(
                  profile.firstName[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      profile.email,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    profile.approvalStatus == 'approved'
                        ? StatusBadge.success('KYC Verified')
                        : StatusBadge.warning(profile.approvalStatus),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Partner Details Card
        MediCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Partner & Vehicle Information',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryText,
                ),
              ),
              const SizedBox(height: 12),
              _infoRow('Partner ID', profile.partnerId),
              _infoRow('Phone', profile.phone.isEmpty ? 'Not set' : profile.phone),
              _infoRow('Vehicle', profile.vehicle),
              _infoRow('Rating', '${profile.rating.toStringAsFixed(2)} ★'),
              _infoRow('Completed', '${profile.completedDeliveries} deliveries'),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Actions
        MediCard(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.face_retouching_natural_rounded,
                    color: AppColors.primary),
                title: const Text(
                  'Register / Update Face ID',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: const Text(
                  'Required for ML face verification at pharmacy pickup',
                  style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _registerFaceId(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.settings_outlined,
                    color: AppColors.primary),
                title: const Text(
                  'Account Settings',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _editProfileDialog(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.headset_mic_outlined,
                    color: AppColors.primary),
                title: const Text(
                  'Help Center & Support Tickets',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SupportScreen(profile: profile),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.error,
            side: const BorderSide(color: AppColors.error),
          ),
          onPressed: () async {
            await AuthService.instance.signOut();
            if (!context.mounted) return;
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (_) => false,
            );
          },
          icon: const Icon(Icons.logout_rounded, size: 18),
          label: const Text('Logout'),
        ),
      ],
    );
  }

  Future<void> _registerFaceId(BuildContext context) async {
    final bytes = await captureLiveSelfie(context);
    if (bytes == null || !context.mounted) return;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Expanded(child: Text('Extracting face embedding...')),
          ],
        ),
      ),
    );

    try {
      final embedding = await FaceVerificationService.instance.extractEmbedding(
        imageBytes: bytes,
        filename: 'face_id.jpg',
      );
      await FaceVerificationService.instance.savePartnerEmbedding(
        uid: profile.uid,
        embedding: embedding,
      );
      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Face ID registered successfully for pickup verification!'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Face registration failed: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Widget _infoRow(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.secondaryText,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryText,
              ),
            ),
          ],
        ),
      );
}
