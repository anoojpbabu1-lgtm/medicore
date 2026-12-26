import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../models/admin_models.dart';
import '../widgets/admin_card.dart';
import '../widgets/admin_charts.dart';
import '../widgets/admin_stat_card.dart';
import '../widgets/status_chip.dart';

class PaymentsPage extends StatelessWidget {
  final String dateRange;
  const PaymentsPage({super.key, required this.dateRange});

  AdminOrder _toAdminOrder(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    return AdminOrder(
      id: (d['id'] as String?) ?? doc.id,
      customer: (d['customerName'] as String?) ?? 'Customer',
      pharmacy: (d['pharmacyName'] as String?) ?? 'Medi Core Pharmacy',
      deliveryPartner: (d['deliveryPartnerName'] as String?) ?? 'Unassigned',
      date: (d['placedAtLabel'] as String?) ?? 'Just now',
      total: ((d['total'] as num?) ?? 0).toDouble(),
      paymentMethod: (d['paymentMethod'] as String?) ?? 'UPI',
      paymentStatus: (d['paymentStatus'] as String?) ?? 'Paid',
      status: (d['status'] as String?) ?? 'Placed',
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 860;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('orders').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final orders = (snapshot.data?.docs ?? []).map(_toAdminOrder).toList()
          ..sort((a, b) => b.id.compareTo(a.id));
        final totalRevenue = orders.fold<double>(0, (s, o) => s + o.total);
        final paidCount =
            orders.where((o) => o.paymentStatus == 'Paid').length;
        final pendingTotal = orders
            .where((o) => o.paymentStatus == 'Pending')
            .fold<double>(0, (s, o) => s + o.total);
        final refundedTotal = orders
            .where((o) => o.paymentStatus == 'Refunded')
            .fold<double>(0, (s, o) => s + o.total);

        final totalCount = orders.isEmpty ? 1 : orders.length;
        final upiPct = orders
                .where((o) => o.paymentMethod.toUpperCase().contains('UPI'))
                .length /
            totalCount;
        final cardPct = orders
                .where((o) => o.paymentMethod.toUpperCase().contains('CARD'))
                .length /
            totalCount;
        final codPct = orders
                .where((o) => o.paymentMethod.toUpperCase().contains('CASH') ||
                    o.paymentMethod.toUpperCase().contains('COD'))
                .length /
            totalCount;

        return SingleChildScrollView(
          padding: EdgeInsets.all(isWide ? 24 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminPageHeader(
                title: 'Payments & Revenue',
                subtitle:
                    'Live financial settlements, UPI/Card mix, and refunds ($dateRange).',
                trailing: OutlinedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Settlement report exported')),
                    );
                  },
                  icon: const Icon(Icons.download_outlined, size: 17),
                  label: const Text('Report'),
                ),
              ),
              const SizedBox(height: 16),
              AdminStatsRow(
                children: [
                  AdminStatCard(
                    label: 'Total Revenue',
                    value: '₹${totalRevenue.toStringAsFixed(0)}',
                    tinted: true,
                    icon: Icons.currency_rupee_rounded,
                  ),
                  AdminStatCard(
                    label: 'Successful Txns',
                    value: '$paidCount',
                    icon: Icons.check_circle_outline_rounded,
                  ),
                  AdminStatCard(
                    label: 'Pending Payments',
                    value: '₹${pendingTotal.toStringAsFixed(0)}',
                    positiveDelta: false,
                    icon: Icons.schedule_rounded,
                  ),
                  AdminStatCard(
                    label: 'Refunded / Failed',
                    value: '₹${refundedTotal.toStringAsFixed(0)}',
                    positiveDelta: false,
                    icon: Icons.replay_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: _RevenueChartCard()),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: _PaymentMethodsCard(
                        upiPct: upiPct,
                        cardPct: cardPct,
                        codPct: codPct,
                      ),
                    ),
                  ],
                )
              else ...[
                _RevenueChartCard(),
                const SizedBox(height: 14),
                _PaymentMethodsCard(
                  upiPct: upiPct,
                  cardPct: cardPct,
                  codPct: codPct,
                ),
              ],
              const SizedBox(height: 16),
              AdminCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recent Transactions',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    if (orders.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: Text(
                            'No live transactions yet',
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        ),
                      )
                    else
                      for (final o in orders)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border:
                                Border.all(color: AppColors.outlineVariant),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'TXN-${o.id.replaceAll('#MC-', '').replaceAll('MC-', '')} · ${o.id}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13),
                                    ),
                                    Text(
                                      '${o.customer} · ${o.paymentMethod} · ${o.date}',
                                      style: const TextStyle(
                                          color: AppColors.textMuted,
                                          fontSize: 11.5),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '₹${o.total.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 4),
                                  o.paymentStatus == 'Paid'
                                      ? StatusChip.success('Settled')
                                      : (o.paymentStatus == 'Pending'
                                          ? StatusChip.warning('Pending')
                                          : StatusChip.danger(o.paymentStatus)),
                                ],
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

class _RevenueChartCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Revenue Trend', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          const Text(
            'Daily platform settlement volume',
            style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
          ),
          const SizedBox(height: 14),
          const AdminLineChart(
            values: [42, 58, 51, 68, 74, 89, 96],
            labels: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
          ),
        ],
      ),
    );
  }
}

class _PaymentMethodsCard extends StatelessWidget {
  final double upiPct;
  final double cardPct;
  final double codPct;

  const _PaymentMethodsCard({
    required this.upiPct,
    required this.cardPct,
    required this.codPct,
  });

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Payment Methods',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 14),
          AdminProgressRow(
            title: 'UPI (GPay, PhonePe, Paytm)',
            valueLabel: '${(upiPct * 100).round()}%',
            progress: upiPct,
            color: AppColors.primary,
          ),
          AdminProgressRow(
            title: 'Credit / Debit Cards',
            valueLabel: '${(cardPct * 100).round()}%',
            progress: cardPct,
            color: AppColors.secondaryPurple,
          ),
          AdminProgressRow(
            title: 'Cash on Delivery (COD)',
            valueLabel: '${(codPct * 100).round()}%',
            progress: codPct,
            color: AppColors.success,
          ),
        ],
      ),
    );
  }
}
