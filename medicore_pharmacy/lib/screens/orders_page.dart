
import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../models/pharmacy_models.dart';
import '../widgets/status_chip.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  // Fake orders. Later: GET /api/pharmacy/orders/
  final List<PharmacyOrder> _orders = [
    PharmacyOrder(
      id: '#MC-98421',
      customer: 'Priya Sharma',
      items: ['Amoxicillin 500 mg × 1', 'Paracetamol 500 mg × 2'],
      total: 185,
      needsRx: true,
    ),
    PharmacyOrder(
      id: '#MC-98420',
      customer: 'Rohan Verma',
      items: ['Vitamin D3 × 1'],
      total: 340,
    ),
  ];

  StatusChip _chip(OrderStatus s) {
    switch (s) {
      case OrderStatus.placed:
        return StatusChip.warning('New');
      case OrderStatus.accepted:
        return StatusChip.info('Accepted');
      case OrderStatus.packed:
        return StatusChip.success('Packed · awaiting rider');
      case OrderStatus.rejected:
        return StatusChip(
          label: 'Rejected',
          color: AppColors.error,
          background: const Color(0xFFFDECEC),
        );
    }
  }

  void _setStatus(PharmacyOrder o, OrderStatus s) {
    setState(() => o.status = s);
    // TODO: PATCH /api/pharmacy/orders/{id}/  {"status": "..."}
  }

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, i) => _orderCard(_orders[i]),
    );
  }

  Widget _orderCard(PharmacyOrder o) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.outlineVariant),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(o.id, style: const TextStyle(fontWeight: FontWeight.w800)),
              _chip(o.status),
            ],
          ),
          const SizedBox(height: 4),
          Text(o.customer,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          const Divider(height: 20),
          for (final item in o.items) Text('• $item'),
          const SizedBox(height: 8),
          Text('Total ₹${o.total.toStringAsFixed(0)}',
              style: const TextStyle(fontWeight: FontWeight.w800)),

          // Prescription check
          if (o.needsRx) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  o.rxVerified ? Icons.verified : Icons.description_outlined,
                  size: 18,
                  color: o.rxVerified ? AppColors.success : AppColors.warning,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    o.rxVerified
                        ? 'Prescription verified'
                        : 'Verify the prescription before accepting',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                if (!o.rxVerified)
                  TextButton(
                    onPressed: () => setState(() => o.rxVerified = true),
                    child: const Text('Verify Rx'),
                  ),
              ],
            ),
          ],

          const SizedBox(height: 10),

          // Buttons depend on the current status
          if (o.status == OrderStatus.placed)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _setStatus(o, OrderStatus.rejected),
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46)),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    // disabled until the Rx is verified
                    onPressed: (o.needsRx && !o.rxVerified)
                        ? null
                        : () => _setStatus(o, OrderStatus.accepted),
                    style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46)),
                    child: const Text('Accept'),
                  ),
                ),
              ],
            ),
          if (o.status == OrderStatus.accepted)
            ElevatedButton(
              onPressed: () => _setStatus(o, OrderStatus.packed),
              child: const Text('Mark as Packed'),
            ),
        ],
      ),
    );
  }
}