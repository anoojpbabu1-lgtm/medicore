import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../widgets/admin_card.dart';
import '../widgets/admin_charts.dart';
import '../widgets/admin_stat_card.dart';

class AnalyticsPage extends StatefulWidget {
  final String dateRange;
  const AnalyticsPage({super.key, required this.dateRange});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  String _range = '30 Days';

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 860;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isWide ? 24 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminPageHeader(
            title: 'Analytics & Reports',
            subtitle:
                'Growth, retention, delivery performance, and top medicines.',
            trailing: Wrap(
              spacing: 6,
              children: [
                for (final r in ['Today', '7 Days', '30 Days', '3 Months'])
                  ChoiceChip(
                    label: Text(r, style: const TextStyle(fontSize: 11.5)),
                    selected: _range == r,
                    selectedColor: AppColors.secondary,
                    onSelected: (_) => setState(() => _range = r),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const AdminStatsRow(
            children: [
              AdminStatCard(
                label: 'Completion Rate',
                value: '96.2%',
                tinted: true,
                icon: Icons.check_circle_outline_rounded,
              ),
              AdminStatCard(
                label: 'Avg Delivery',
                value: '19 mins',
                icon: Icons.timer_outlined,
              ),
              AdminStatCard(
                label: 'User Retention',
                value: '74.8%',
                icon: Icons.repeat_rounded,
              ),
              AdminStatCard(
                label: 'Cancellation Rate',
                value: '2.1%',
                positiveDelta: false,
                icon: Icons.cancel_outlined,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _OrderTrendsCard(range: _range)),
                const SizedBox(width: 16),
                Expanded(child: _TopMedicinesCard()),
              ],
            )
          else ...[
            _OrderTrendsCard(range: _range),
            const SizedBox(height: 14),
            _TopMedicinesCard(),
          ],
          const SizedBox(height: 16),
          AdminCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Top Performing Pharmacies',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 14),
                const AdminProgressRow(
                  title: 'Apollo Care Pharmacy · 98.5% SLA',
                  valueLabel: '1,420 orders',
                  progress: 0.94,
                ),
                const AdminProgressRow(
                  title: 'MediPlus Wellness · 97.2% SLA',
                  valueLabel: '1,180 orders',
                  progress: 0.78,
                ),
                const AdminProgressRow(
                  title: 'CarePlus Chemist · 96.4% SLA',
                  valueLabel: '940 orders',
                  progress: 0.62,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderTrendsCard extends StatelessWidget {
  final String range;
  const _OrderTrendsCard({required this.range});

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Order & Revenue Trends ($range)',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 14),
          const AdminBarChart(
            values: [42, 55, 64, 58, 79, 94],
            labels: ['W1', 'W2', 'W3', 'W4', 'W5', 'W6'],
          ),
        ],
      ),
    );
  }
}

class _TopMedicinesCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Most Ordered Medicines',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 14),
          const AdminProgressRow(
            title: 'Paracetamol 500 mg',
            valueLabel: '4,820 units',
            progress: 0.92,
          ),
          const AdminProgressRow(
            title: 'Amoxicillin 500 mg',
            valueLabel: '3,140 units',
            progress: 0.65,
          ),
          const AdminProgressRow(
            title: 'Vitamin D3 2000 IU',
            valueLabel: '2,490 units',
            progress: 0.52,
          ),
        ],
      ),
    );
  }
}
