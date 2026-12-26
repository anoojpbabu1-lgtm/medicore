import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../data/admin_store.dart';
import '../models/admin_models.dart';
import '../widgets/admin_card.dart';
import '../widgets/status_chip.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  IconData _iconFor(String type) => switch (type) {
        'pharmacy' => Icons.storefront_rounded,
        'stock' => Icons.warning_amber_rounded,
        'payment' => Icons.credit_card_off_rounded,
        'delivery' => Icons.delivery_dining_rounded,
        _ => Icons.notifications_rounded,
      };

  Color _colorFor(String type) => switch (type) {
        'pharmacy' => AppColors.primary,
        'stock' => AppColors.warningText,
        'payment' => AppColors.error,
        'delivery' => AppColors.info,
        _ => AppColors.success,
      };

  Color _bgFor(String type) => switch (type) {
        'pharmacy' => AppColors.secondary,
        'stock' => AppColors.warningBg,
        'payment' => AppColors.errorBg,
        'delivery' => AppColors.infoBg,
        _ => AppColors.successBg,
      };

  @override
  Widget build(BuildContext context) {
    final store = AdminStore.instance;
    final isWide = MediaQuery.of(context).size.width >= 860;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final items = store.notifications;
        final unread = store.unreadNotificationsCount;

        return SingleChildScrollView(
          padding: EdgeInsets.all(isWide ? 24 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminPageHeader(
                title: 'Notifications',
                subtitle: '$unread unread alerts across orders, approvals, and stock.',
                trailing: OutlinedButton(
                  onPressed: unread == 0 ? null : store.markAllNotificationsRead,
                  child: const Text('Mark all read'),
                ),
              ),
              const SizedBox(height: 16),
              for (final AdminNotificationItem n in items)
                AdminCard(
                  margin: const EdgeInsets.only(bottom: 12),
                  color: n.read ? AppColors.surface : AppColors.surfaceLow,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: _bgFor(n.type),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(_iconFor(n.type), color: _colorFor(n.type)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    n.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                ),
                                if (!n.read) StatusChip.info('New'),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              n.description,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textBody,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              n.timeAgo,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
