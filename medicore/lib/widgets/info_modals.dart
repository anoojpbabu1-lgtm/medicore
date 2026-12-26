import 'package:material_ui/material_ui.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';

/// Opens interactive location selector & quick add address dialog.
Future<void> showLocationPickerDialog(BuildContext context) async {
  final state = AppStateScope.of(context);
  var showAddForm = false;
  final labelCtrl = TextEditingController(text: 'Home 2');
  final streetCtrl = TextEditingController();
  final cityCtrl = TextEditingController(text: 'Bengaluru');
  final pinCtrl = TextEditingController();
  final phoneCtrl = TextEditingController(text: state.userProfile.phone);

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final addresses = state.addresses;
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.location_on_rounded, color: AppColors.primary),
              const SizedBox(width: 8),
              const Expanded(child: Text('Delivery Location')),
              IconButton(
                onPressed: () => Navigator.of(ctx).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select your delivery address to see real-time stock and delivery times from nearby pharmacies.',
                    style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
                  ),
                  const SizedBox(height: 14),
                  for (final addr in addresses) ...[
                    InkWell(
                      onTap: () {
                        state.selectDefaultAddress(addr.id);
                        Navigator.of(ctx).pop();
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: addr.isDefault
                              ? AppColors.secondary.withValues(alpha: 0.65)
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: addr.isDefault
                                ? AppColors.primary
                                : AppColors.outline,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              addr.isDefault
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              color: addr.isDefault
                                  ? AppColors.primary
                                  : AppColors.secondaryText,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    addr.label,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primaryText,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    addr.fullLine,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.secondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (!showAddForm)
                    TextButton.icon(
                      onPressed: () => setModalState(() => showAddForm = true),
                      icon: const Icon(Icons.add_location_alt_outlined),
                      label: const Text('Add New Address'),
                    )
                  else ...[
                    const Divider(),
                    const SizedBox(height: 10),
                    const Text(
                      'New Address',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: labelCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Label (Home, Work, etc.)',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: streetCtrl,
                      decoration: const InputDecoration(
                        labelText: 'House / Street / Area',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: cityCtrl,
                            decoration: const InputDecoration(labelText: 'City'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: pinCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Pincode',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () =>
                              setModalState(() => showAddForm = false),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: () {
                            if (streetCtrl.text.trim().isEmpty ||
                                pinCtrl.text.trim().isEmpty) {
                              state.showToast(
                                'Please enter street and pincode.',
                                isError: true,
                              );
                              return;
                            }
                            state.addAddress(
                              label: labelCtrl.text.trim().isEmpty
                                  ? 'Other'
                                  : labelCtrl.text.trim(),
                              street: streetCtrl.text.trim(),
                              city: cityCtrl.text.trim().isEmpty
                                  ? 'Bengaluru'
                                  : cityCtrl.text.trim(),
                              pincode: pinCtrl.text.trim(),
                              phone: phoneCtrl.text.trim(),
                            );
                            Navigator.of(ctx).pop();
                          },
                          child: const Text('Save & Deliver Here'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    ),
  );

  labelCtrl.dispose();
  streetCtrl.dispose();
  cityCtrl.dispose();
  pinCtrl.dispose();
  phoneCtrl.dispose();
}

/// Interactive notifications popup accessible from top navigation.
Future<void> showNotificationsDialog(BuildContext context) async {
  final state = AppStateScope.of(context);
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.notifications_active_rounded, color: AppColors.primary),
          const SizedBox(width: 8),
          const Expanded(child: Text('Notifications')),
          TextButton(
            onPressed: () {
              state.markAllNotificationsRead();
              Navigator.of(ctx).pop();
            },
            child: const Text('Mark all read'),
          ),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final notif in state.notifications)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: notif.isRead ? AppColors.surface : AppColors.secondary.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.outline),
                  ),
                  child: InkWell(
                    onTap: () {
                      state.markNotificationRead(notif.id);
                      Navigator.of(ctx).pop();
                      if (notif.relatedOrderId != null) {
                        state.openOrderTracking(notif.relatedOrderId!);
                      } else if (notif.category == 'rx') {
                        state.openPrescriptionUpload();
                      }
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                notif.title,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryText,
                                ),
                              ),
                            ),
                            Text(
                              notif.timeAgo,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.secondaryText,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          notif.body,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.secondaryText,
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
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

/// Interactive informational dialog for footer links (About, Contact, Help, Privacy, Terms).
Future<void> showFooterInfoDialog(
  BuildContext context, {
  required String title,
  required String body,
}) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Text(
            body,
            style: const TextStyle(
              fontSize: 14,
              height: 1.55,
              color: AppColors.primaryText,
            ),
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Got It'),
        ),
      ],
    ),
  );
}
