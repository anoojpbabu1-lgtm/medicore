import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../models/admin_models.dart';
import 'status_chip.dart';

class OrderStatusChip extends StatelessWidget {
  final String status;
  const OrderStatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case 'Delivered':
        return StatusChip.success(status);
      case 'Placed':
        return StatusChip.warning(status);
      case 'Cancelled':
        return const StatusChip(
          label: 'Cancelled',
          color: AppColors.error,
          background: Color(0xFFFDECEC),
        );
      default:
        return StatusChip.info(status);
    }
  }
}

class OrderTile extends StatelessWidget {
  final AdminOrder order;
  const OrderTile(this.order, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.outlineVariant),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(order.id,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text('${order.customer} · ${order.pharmacy}',
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 12)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('₹${order.total.toStringAsFixed(0)}',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              OrderStatusChip(order.status),
            ],
          ),
        ],
      ),
    );
  }
}