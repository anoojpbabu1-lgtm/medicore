import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/app_colors.dart';
import '../../../shared/widgets/medi_card.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/delivery_models.dart';
import '../services/delivery_service.dart';

class EarningsPage extends StatelessWidget {
  final DeliveryPartnerProfile profile;
  final List<DeliveryOrderRecord> orders;

  const EarningsPage({
    super.key,
    required this.profile,
    required this.orders,
  });

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'Recent';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${dt.day} ${months[dt.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final completed = orders.where((o) => o.isCompleted).toList();

    return StreamBuilder<List<PayoutTransaction>>(
      stream: DeliveryService.instance.watchPayoutTransactions(profile.uid),
      builder: (context, snapshot) {
        final txns = snapshot.data ?? const <PayoutTransaction>[];

        final paidBalance = txns
            .where((t) => t.status == 'Paid')
            .fold<double>(0, (s, t) => s + t.amount);
        final pendingBalance = txns
            .where((t) => t.status != 'Paid')
            .fold<double>(0, (s, t) => s + t.amount);

        final todayTotal = completed
            .where((o) =>
                o.createdAt != null &&
                o.createdAt!.year == now.year &&
                o.createdAt!.month == now.month &&
                o.createdAt!.day == now.day)
            .fold<double>(0, (s, o) => s + o.partnerEarnings);

        final monthTotal = completed
            .where((o) =>
                o.createdAt != null &&
                o.createdAt!.year == now.year &&
                o.createdAt!.month == now.month)
            .fold<double>(0, (s, o) => s + o.partnerEarnings);

        final allTimeTotal = txns.isNotEmpty
            ? txns.fold<double>(0, (s, t) => s + t.amount)
            : completed.fold<double>(0, (s, o) => s + o.partnerEarnings);

        // Weekly earnings (Mon=1 .. Sun=7)
        final weekTotals = List<double>.filled(7, 0);
        final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
        final weekStartDate =
            DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);
        for (final o in completed) {
          final dt = o.createdAt;
          if (dt != null && !dt.isBefore(weekStartDate)) {
            weekTotals[dt.weekday - 1] += o.partnerEarnings;
          }
        }
        final maxWeek = weekTotals.fold<double>(
            100, (m, v) => v > m ? v : m);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Earnings & Payouts',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryText,
                  ),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.goldText,
                    side: const BorderSide(color: AppColors.goldBorder),
                    backgroundColor: AppColors.goldBg,
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  onPressed: () => _exportReport(context, txns, allTimeTotal),
                  child: const Text('Download', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Available Balance Card
            MediCard(
              color: AppColors.goldBg,
              borderColor: AppColors.goldBorder,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.goldBorder.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'Available Balance',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.goldText,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '₹${paidBalance.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Pending: ₹${pendingBalance.toStringAsFixed(2)} · ${completed.length} deliveries',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.primaryText,
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    onPressed: paidBalance <= 0
                        ? null
                        : () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Payout settlements are processed automatically by Medi Core Finance.',
                                ),
                              ),
                            );
                          },
                    child: const Text('Withdraw'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 3 Mini Stats: Today, This Month, Total
            Row(
              children: [
                Expanded(
                  child: _MiniEarningCard(
                    label: 'Today',
                    value: '₹${todayTotal.toStringAsFixed(0)}',
                    valueColor: AppColors.goldText,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniEarningCard(
                    label: 'This Month',
                    value: '₹${monthTotal.toStringAsFixed(0)}',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniEarningCard(
                    label: 'Total',
                    value: '₹${allTimeTotal.toStringAsFixed(0)}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Weekly Earnings Bar Chart
            MediCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Weekly Earnings',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryText,
                        ),
                      ),
                      Text(
                        '${completed.length} deliveries',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.goldText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 110,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var i = 0; i < 7; i++)
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 250),
                                  width: 24,
                                  height: 12 +
                                      (weekTotals[i] / maxWeek) * 72,
                                  decoration: BoxDecoration(
                                    color: i == now.weekday - 1
                                        ? AppColors.gold
                                        : AppColors.goldBorder,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][i],
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: i == now.weekday - 1
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: i == now.weekday - 1
                                        ? AppColors.primaryText
                                        : AppColors.secondaryText,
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
            ),
            const SizedBox(height: 16),

            // Transaction History
            const Text(
              'Transaction History',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryText,
              ),
            ),
            const SizedBox(height: 10),

            if (txns.isEmpty)
              MediCard(
                padding: const EdgeInsets.all(20),
                child: const Text(
                  'No payout transactions recorded yet. Complete a delivery to see actual payout records.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.secondaryText,
                  ),
                ),
              )
            else
              for (final t in txns) ...[
                MediCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${t.id} · #${t.orderId}',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_formatDate(t.createdAt)} · Fee ₹${t.deliveryFee.toStringAsFixed(0)}${t.bonusAmount > 0 ? ' + Bonus ₹${t.bonusAmount.toStringAsFixed(0)}' : ''}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '₹${t.amount.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryText,
                            ),
                          ),
                          const SizedBox(height: 4),
                          t.status == 'Paid'
                              ? StatusBadge.success('Paid')
                              : StatusBadge.warning(t.status),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
          ],
        );
      },
    );
  }

  void _exportReport(
    BuildContext context,
    List<PayoutTransaction> txns,
    double total,
  ) {
    final buffer = StringBuffer()
      ..writeln('Medi Core Delivery Earnings Report - ${profile.name}')
      ..writeln('Total Recorded Earnings: ₹${total.toStringAsFixed(2)}')
      ..writeln('Transactions (${txns.length}):');
    for (final t in txns) {
      buffer.writeln(
          '${t.id}, Order #${t.orderId}, Fee: ₹${t.deliveryFee}, Bonus: ₹${t.bonusAmount}, Status: ${t.status}');
    }
    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Earnings report copied to clipboard.'),
      ),
    );
  }
}

class _MiniEarningCard extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _MiniEarningCard({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return MediCard(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.secondaryText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: valueColor ?? AppColors.primaryText,
            ),
          ),
        ],
      ),
    );
  }
}
