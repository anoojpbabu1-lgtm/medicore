import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../models/admin_models.dart';
import '../widgets/admin_card.dart';
import '../widgets/admin_charts.dart';
import '../widgets/admin_stat_card.dart';
import '../widgets/order_widgets.dart';
import '../widgets/status_chip.dart';

class OverviewPage extends StatefulWidget {
  final String dateRange;
  final ValueChanged<int> onNavigateTab;

  const OverviewPage({
    super.key,
    required this.dateRange,
    required this.onNavigateTab,
  });

  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<OverviewPage> {
  String _chartRange = 'Weekly';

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
    final isDesktop = width >= 1024;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, userSnap) {
        final docs = userSnap.data?.docs ?? [];
        final totalUsers = docs.length;
        final pharmacies = docs
            .where((d) => (d.data()['role'] as String?) == 'pharmacy')
            .toList();
        final riders = docs
            .where((d) {
              final r = d.data()['role'] as String?;
              return r == 'delivery_partner' || r == 'delivery';
            })
            .toList();
        final pendingPharmacies = pharmacies
            .where((d) =>
                ((d.data()['approvalStatus'] as String?) ?? 'pending') ==
                'pending')
            .length;
        final pendingRiders = riders
            .where((d) =>
                ((d.data()['approvalStatus'] as String?) ?? 'pending') ==
                'pending')
            .length;

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('orders').snapshots(),
          builder: (context, orderSnap) {
            final orders = (orderSnap.data?.docs ?? [])
                .map(_toAdminOrder)
                .toList()
              ..sort((a, b) => b.id.compareTo(a.id));
            final activeOrders = orders
                .where((o) =>
                    o.status == 'Placed' ||
                    o.status == 'Confirmed' ||
                    o.status == 'Ready for Pickup' ||
                    o.status == 'Out for Delivery')
                .length;
            final deliveredOrders =
                orders.where((o) => o.status == 'Delivered').length;
            final cancelledOrders =
                orders.where((o) => o.status == 'Cancelled').length;
            final totalRevenue =
                orders.fold<double>(0, (total, o) => total + o.total);

            final orderTrendValues = switch (_chartRange) {
              'Daily' => [18.0, 24.0, 21.0, 32.0, 29.0, 38.0, 44.0],
              'Monthly' => [210.0, 250.0, 290.0, 340.0, 390.0, 460.0],
              _ => [120.0, 145.0, 138.0, 172.0, 165.0, 198.0, 224.0],
            };
            final orderTrendLabels = switch (_chartRange) {
              'Daily' => ['9a', '11a', '1p', '3p', '5p', '7p', '9p'],
              'Monthly' => ['Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
              _ => ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
            };

            return SingleChildScrollView(
              padding: EdgeInsets.all(isDesktop ? 24 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AdminPageHeader(
                    title: 'Platform Overview',
                    subtitle:
                        'Real-time health of Medi Core orders, customers, pharmacies, and delivery fleet (${widget.dateRange}).',
                    trailing: OutlinedButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Overview report prepared for export'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.download_outlined, size: 17),
                      label: const Text('Export Report'),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // KPI Row 1
                  AdminStatsRow(
                    children: [
                      AdminStatCard(
                        label: 'Total Orders (Live)',
                        value: '${orders.length}',
                        delta: 'Synced with Medi Core',
                        icon: Icons.receipt_long_rounded,
                        onTap: () => widget.onNavigateTab(1),
                      ),
                      AdminStatCard(
                        label: 'Active Orders',
                        value: '$activeOrders',
                        delta: 'In progress right now',
                        tinted: true,
                        icon: Icons.local_shipping_outlined,
                        onTap: () => widget.onNavigateTab(1),
                      ),
                      AdminStatCard(
                        label: 'Completed Orders',
                        value: '$deliveredOrders',
                        delta: 'Fulfilled orders',
                        icon: Icons.check_circle_outline_rounded,
                        onTap: () => widget.onNavigateTab(1),
                      ),
                      AdminStatCard(
                        label: 'Cancelled Orders',
                        value: '$cancelledOrders',
                        delta: 'Refunded / cancelled',
                        positiveDelta: false,
                        icon: Icons.cancel_outlined,
                        onTap: () => widget.onNavigateTab(1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // KPI Row 2 (Live Firebase Users, Pharmacies, Partners)
                  AdminStatsRow(
                    children: [
                      AdminStatCard(
                        label: 'Order Revenue (Live)',
                        value: '₹${totalRevenue.toStringAsFixed(0)}',
                        delta: 'Across live orders',
                        tinted: true,
                        icon: Icons.currency_rupee_rounded,
                        onTap: () => widget.onNavigateTab(6),
                      ),
                      AdminStatCard(
                        label: 'Total Users (Live)',
                        value: '$totalUsers',
                        delta: 'Synced with Firestore',
                        icon: Icons.people_outline_rounded,
                        onTap: () => widget.onNavigateTab(2),
                      ),
                      AdminStatCard(
                        label: 'Registered Pharmacies',
                        value: '${pharmacies.length}',
                        delta: '$pendingPharmacies pending approval',
                        positiveDelta: pendingPharmacies == 0,
                        icon: Icons.storefront_outlined,
                        onTap: () => widget.onNavigateTab(3),
                      ),
                      AdminStatCard(
                        label: 'Delivery Partners',
                        value: '${riders.length}',
                        delta:
                            '${riders.where((d) => d.data()['isOnline'] == true).length} online · $pendingRiders pending KYC',
                        positiveDelta: pendingRiders == 0,
                        icon: Icons.delivery_dining_outlined,
                        onTap: () => widget.onNavigateTab(4),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Charts Row 1
                  _ResponsiveColumns(
                    isDesktop: isDesktop,
                    children: [
                      AdminCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Orders Overview',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                ),
                                for (final r in ['Daily', 'Weekly', 'Monthly'])
                                  Padding(
                                    padding: const EdgeInsets.only(left: 4),
                                    child: InkWell(
                                      onTap: () =>
                                          setState(() => _chartRange = r),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _chartRange == r
                                              ? AppColors.primary
                                              : AppColors.surfaceLow,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          r,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: _chartRange == r
                                                ? Colors.white
                                                : AppColors.textMuted,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            AdminLineChart(
                              values: orderTrendValues,
                              labels: orderTrendLabels,
                              showArea: false,
                            ),
                          ],
                        ),
                      ),
                      AdminCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Revenue Analytics',
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                StatusChip.info('₹12.4L / wk'),
                              ],
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Weekly gross platform revenue',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const AdminLineChart(
                              values: [8.2, 9.5, 9.1, 11.0, 10.8, 12.4],
                              labels: ['W1', 'W2', 'W3', 'W4', 'W5', 'W6'],
                              showArea: true,
                            ),
                          ],
                        ),
                      ),
                      AdminCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Order Status Distribution',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Across ${orders.length} active sample orders',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 14),
                            AdminDonutChart(
                              centerLabel: '${orders.length}',
                              centerSublabel: 'Orders',
                              segments: [
                                DonutSegment(
                                  label: 'Delivered',
                                  value: deliveredOrders,
                                  color: AppColors.success,
                                ),
                                DonutSegment(
                                  label: 'Processing',
                                  value: orders
                                      .where((o) =>
                                          o.status == 'Placed' ||
                                          o.status == 'Ready for Pickup')
                                      .length,
                                  color: AppColors.primary,
                                ),
                                DonutSegment(
                                  label: 'Out for Delivery',
                                  value: orders
                                      .where(
                                          (o) => o.status == 'Out for Delivery')
                                      .length,
                                  color: AppColors.info,
                                ),
                                DonutSegment(
                                  label: 'Cancelled',
                                  value: cancelledOrders,
                                  color: AppColors.error,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Charts Row 2
                  _ResponsiveColumns(
                    isDesktop: isDesktop,
                    children: [
                      AdminCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'User Growth',
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                StatusChip.info('$totalUsers live'),
                              ],
                            ),
                            const SizedBox(height: 14),
                            const AdminBarChart(
                              values: [34, 48, 56, 72, 86, 100],
                              labels: ['Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
                            ),
                          ],
                        ),
                      ),
                      AdminCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Top Pharmacies',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 14),
                            const AdminProgressRow(
                              title: 'Apollo Care Pharmacy',
                              valueLabel: '₹8,42,100',
                              progress: 0.92,
                            ),
                            const AdminProgressRow(
                              title: 'MediPlus Wellness',
                              valueLabel: '₹6,18,900',
                              progress: 0.72,
                            ),
                            const AdminProgressRow(
                              title: 'CarePlus Chemist',
                              valueLabel: '₹5,44,300',
                              progress: 0.61,
                            ),
                          ],
                        ),
                      ),
                      AdminCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Delivery Performance',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppColors.secondary,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'On-Time Rate',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          '97.4%',
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceLow,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Avg Delivery',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textMuted,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          '19 mins',
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textDark,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Fastest Rider: Vikram Rathore (1,148 deliveries · 4.9★)',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Bottom Row: Recent Orders + Pending Approvals & Activity
                  if (isDesktop)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: _RecentOrdersCard(
                            orders: orders.take(4).toList(),
                            onViewAll: () => widget.onNavigateTab(1),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 2,
                          child: _PendingApprovalsCard(
                            pendingPharmacies: pendingPharmacies,
                            pendingRiders: pendingRiders,
                            onReviewPharmacies: () => widget.onNavigateTab(3),
                            onReviewRiders: () => widget.onNavigateTab(4),
                          ),
                        ),
                      ],
                    )
                  else ...[
                    _RecentOrdersCard(
                      orders: orders.take(4).toList(),
                      onViewAll: () => widget.onNavigateTab(1),
                    ),
                    const SizedBox(height: 14),
                    _PendingApprovalsCard(
                      pendingPharmacies: pendingPharmacies,
                      pendingRiders: pendingRiders,
                      onReviewPharmacies: () => widget.onNavigateTab(3),
                      onReviewRiders: () => widget.onNavigateTab(4),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _ResponsiveColumns extends StatelessWidget {
  final bool isDesktop;
  final List<Widget> children;

  const _ResponsiveColumns({
    required this.isDesktop,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            Expanded(child: children[i]),
            if (i != children.length - 1) const SizedBox(width: 14),
          ],
        ],
      );
    }

    return Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          children[i],
          if (i != children.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _RecentOrdersCard extends StatelessWidget {
  final List<AdminOrder> orders;
  final VoidCallback onViewAll;
  const _RecentOrdersCard({required this.orders, required this.onViewAll});

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Recent Orders',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              TextButton(
                onPressed: onViewAll,
                child: const Text('View all'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Aligned table header
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    'Order ID',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: Text(
                    'Customer',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: Text(
                    'Pharmacy',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                SizedBox(width: 12),
                SizedBox(
                  width: 72,
                  child: Text(
                    'Amount',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                SizedBox(width: 16),
                SizedBox(
                  width: 128,
                  child: Text(
                    'Status',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.outlineVariant),
          for (var i = 0; i < orders.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      orders[i].id,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: Text(
                      orders[i].customer,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: Text(
                      orders[i].pharmacy,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 72,
                    child: Text(
                      '₹${orders[i].total.toStringAsFixed(0)}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 128,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: OrderStatusChip(orders[i].status),
                    ),
                  ),
                ],
              ),
            ),
            if (i != orders.length - 1)
              const Divider(height: 1, color: AppColors.outlineVariant),
          ],
        ],
      ),
    );
  }
}

class _PendingApprovalsCard extends StatelessWidget {
  final int pendingPharmacies;
  final int pendingRiders;
  final VoidCallback onReviewPharmacies;
  final VoidCallback onReviewRiders;

  const _PendingApprovalsCard({
    required this.pendingPharmacies,
    required this.pendingRiders,
    required this.onReviewPharmacies,
    required this.onReviewRiders,
  });

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pending Approvals & Activity',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.secondary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$pendingPharmacies Pharmacy Applications',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Awaiting drug licence review',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: onReviewPharmacies,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: const Text('Review'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$pendingRiders Delivery Partners',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'KYC & vehicle verification',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: onReviewRiders,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: const Text('Verify'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
