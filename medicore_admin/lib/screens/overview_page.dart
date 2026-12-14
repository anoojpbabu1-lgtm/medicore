import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../data/admin_store.dart';
import '../widgets/order_widgets.dart';

class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AdminStore.instance;

    // Redraws when the store changes, so "Pending approvals"
    // drops by one as soon as you approve someone
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GridView.extent(
              maxCrossAxisExtent: 280,
              childAspectRatio: 1.8,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                const _StatCard('Total orders', '24,860', Icons.receipt_long),
                const _StatCard('Active pharmacies', '318', Icons.storefront),
                const _StatCard(
                    'Delivery partners', '518', Icons.delivery_dining),
                _StatCard(
                  'Pending approvals',
                  '${store.pendingCount}',
                  Icons.verified_user,
                  highlight: store.pendingCount > 0,
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text('Figures above are demo numbers.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
            Padding(
              padding: const EdgeInsets.only(top: 20, bottom: 10),
              child: Text('Recent orders',
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            for (final o in store.orders.take(4)) OrderTile(o),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool highlight;

  const _StatCard(this.label, this.value, this.icon,
      {this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFFFEF6E4) : AppColors.secondary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon,
              color: highlight ? AppColors.warning : AppColors.primary),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w800)),
              Text(label,
                  style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }
}