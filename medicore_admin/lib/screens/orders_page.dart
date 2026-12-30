import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../models/admin_models.dart';
import '../widgets/admin_card.dart';
import '../widgets/admin_stat_card.dart';
import '../widgets/order_widgets.dart';
import '../widgets/status_chip.dart';

class OrdersPage extends StatefulWidget {
  final String globalSearch;
  const OrdersPage({super.key, this.globalSearch = ''});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  String _search = '';
  String _statusFilter = 'All';
  String _paymentFilter = 'All';

  static const _statuses = [
    'All',
    'Placed',
    'Confirmed',
    'Preparing',
    'Ready for Pickup',
    'Out for Delivery',
    'Delivered',
    'Cancelled',
  ];

  static const _payments = ['All', 'Paid', 'Pending', 'Refunded'];

  int _stageIndexForStatus(String status) => switch (status) {
        'Placed' => 0,
        'Confirmed' => 1,
        'Preparing' => 1,
        'Ready for Pickup' => 2,
        'Out for Delivery' => 3,
        'Delivered' => 4,
        _ => 0,
      };

  String _etaForStatus(String status) => switch (status) {
        'Placed' => '20-25 mins',
        'Confirmed' => '18-22 mins',
        'Preparing' => '16-20 mins',
        'Ready for Pickup' => '15-18 mins',
        'Out for Delivery' => '10 mins away',
        'Delivered' => 'Delivered just now',
        _ => 'Cancelled',
      };

  Future<void> _updateOrderStatus(
    DocumentReference<Map<String, dynamic>> ref,
    AdminOrder o,
    String newStatus,
  ) async {
    try {
      final updates = <String, dynamic>{
        'status': newStatus,
        'stageIndex': _stageIndexForStatus(newStatus),
        'estimatedDeliveryLabel': _etaForStatus(newStatus),
      };
      if (newStatus == 'Delivered' && o.paymentStatus == 'Pending') {
        updates['paymentStatus'] = 'Paid';
      } else if (newStatus == 'Cancelled' && o.paymentStatus == 'Paid') {
        updates['paymentStatus'] = 'Refunded';
      }
      await ref.update(updates);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${o.id} updated to $newStatus')),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Could not update order status')),
      );
    }
  }

  void _showOrderDetails(
    DocumentReference<Map<String, dynamic>> ref,
    AdminOrder o,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Order ${o.id}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRow('Customer', o.customer),
            _detailRow('Pharmacy', o.pharmacy),
            _detailRow('Delivery Partner', o.deliveryPartner),
            _detailRow('Date', o.date),
            _detailRow('Payment', '${o.paymentMethod} · ${o.paymentStatus}'),
            _detailRow('Total Amount', '₹${o.total.toStringAsFixed(0)}'),
            const SizedBox(height: 12),
            const Text(
              'Update Order Status',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in _statuses.where((e) => e != 'All'))
                  ChoiceChip(
                    label: Text(s, style: const TextStyle(fontSize: 11.5)),
                    selected: o.status == s,
                    onSelected: (_) {
                      Navigator.pop(ctx);
                      _updateOrderStatus(ref, o, s);
                    },
                  ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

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

  Widget _detailRow(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k,
              style:
                  const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(v,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 12.5)),
          ),
        ],
      ),
    );
  }

  Widget _paymentChip(String status) {
    switch (status) {
      case 'Paid':
        return StatusChip.success('Paid');
      case 'Pending':
        return StatusChip.warning('Pending');
      default:
        return StatusChip.danger(status);
    }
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
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Could not load orders: ${snapshot.error}',
              style: const TextStyle(color: AppColors.error),
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        final entries = docs
            .map((doc) => (doc: doc, order: _toAdminOrder(doc)))
            .toList()
          ..sort((a, b) => b.order.id.compareTo(a.order.id));

        final query =
            (_search.isNotEmpty ? _search : widget.globalSearch)
                .trim()
                .toLowerCase();

        final filtered = entries.where((e) {
          final o = e.order;
          final matchQuery = query.isEmpty ||
              o.id.toLowerCase().contains(query) ||
              o.customer.toLowerCase().contains(query) ||
              o.pharmacy.toLowerCase().contains(query);
          final matchStatus =
              _statusFilter == 'All' || o.status == _statusFilter;
          final matchPayment =
              _paymentFilter == 'All' || o.paymentStatus == _paymentFilter;
          return matchQuery && matchStatus && matchPayment;
        }).toList();

        final pendingCount = entries
            .where((e) =>
                e.order.status == 'Placed' ||
                e.order.status == 'Confirmed' ||
                e.order.status == 'Ready for Pickup')
            .length;
        final outForDelivery =
            entries.where((e) => e.order.status == 'Out for Delivery').length;
        final delivered =
            entries.where((e) => e.order.status == 'Delivered').length;

        return SingleChildScrollView(
          padding: EdgeInsets.all(isWide ? 24 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AdminPageHeader(
                title: 'Orders Management',
                subtitle:
                    'Live customer orders from Medi Core — verify, update status, and track delivery.',
              ),
              const SizedBox(height: 16),
              AdminStatsRow(
                children: [
                  AdminStatCard(
                    label: 'Total Orders',
                    value: '${entries.length}',
                    icon: Icons.receipt_long_rounded,
                  ),
                  AdminStatCard(
                    label: 'Pending / Preparing',
                    value: '$pendingCount',
                    tinted: true,
                    icon: Icons.hourglass_top_rounded,
                  ),
                  AdminStatCard(
                    label: 'Out for Delivery',
                    value: '$outForDelivery',
                    icon: Icons.local_shipping_outlined,
                  ),
                  AdminStatCard(
                    label: 'Delivered Orders',
                    value: '$delivered',
                    icon: Icons.check_circle_outline_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              AdminCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: isWide ? 320 : double.infinity,
                          child: TextField(
                            onChanged: (v) => setState(() => _search = v),
                            decoration: const InputDecoration(
                              hintText: 'Search Order ID, customer, or pharmacy...',
                              prefixIcon: Icon(Icons.search_rounded, size: 18),
                            ),
                          ),
                        ),
                        DropdownButton<String>(
                          value: _statusFilter,
                          underline: const SizedBox.shrink(),
                          items: _statuses
                              .map((s) => DropdownMenuItem(
                                  value: s, child: Text('Status: $s')))
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _statusFilter = v ?? 'All'),
                        ),
                        DropdownButton<String>(
                          value: _paymentFilter,
                          underline: const SizedBox.shrink(),
                          items: _payments
                              .map((p) => DropdownMenuItem(
                                  value: p, child: Text('Payment: $p')))
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _paymentFilter = v ?? 'All'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (filtered.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Text(
                            'No live orders yet — place an order in Medi Core to see it here.',
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        ),
                      )
                    else if (isWide)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingTextStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                          ),
                          columns: const [
                            DataColumn(label: Text('Order ID')),
                            DataColumn(label: Text('Customer')),
                            DataColumn(label: Text('Pharmacy')),
                            DataColumn(label: Text('Delivery Partner')),
                            DataColumn(label: Text('Date')),
                            DataColumn(label: Text('Amount')),
                            DataColumn(label: Text('Payment')),
                            DataColumn(label: Text('Order Status')),
                            DataColumn(label: Text('Actions')),
                          ],
                          rows: [
                            for (final e in filtered)
                              DataRow(
                                cells: [
                                  DataCell(Text(e.order.id,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700))),
                                  DataCell(Text(e.order.customer)),
                                  DataCell(Text(e.order.pharmacy)),
                                  DataCell(Text(e.order.deliveryPartner)),
                                  DataCell(Text(e.order.date,
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textMuted))),
                                  DataCell(Text(
                                      '₹${e.order.total.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700))),
                                  DataCell(_paymentChip(e.order.paymentStatus)),
                                  DataCell(OrderStatusChip(e.order.status)),
                                  DataCell(
                                    OutlinedButton(
                                      onPressed: () => _showOrderDetails(
                                          e.doc.reference, e.order),
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(0, 32),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12),
                                      ),
                                      child: const Text('Update / View',
                                          style: TextStyle(fontSize: 11.5)),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      )
                    else
                      Column(
                        children: [
                          for (final e in filtered)
                            InkWell(
                              onTap: () =>
                                  _showOrderDetails(e.doc.reference, e.order),
                              child: OrderTile(e.order),
                            ),
                        ],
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
