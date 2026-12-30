import 'package:material_ui/material_ui.dart';
import '../../../core/app_colors.dart';
import '../../../shared/widgets/medi_card.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/delivery_models.dart';

class DeliveryHistoryPage extends StatefulWidget {
  final List<DeliveryOrderRecord> orders;

  const DeliveryHistoryPage({super.key, required this.orders});

  @override
  State<DeliveryHistoryPage> createState() => _DeliveryHistoryPageState();
}

class _DeliveryHistoryPageState extends State<DeliveryHistoryPage> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _statusFilter = 'All'; // All, Completed, Cancelled
  String _dateFilter = 'All Time'; // All Time, Today, This Week, This Month

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _matchesDate(DateTime? dt) {
    if (_dateFilter == 'All Time' || dt == null) return true;
    final now = DateTime.now();
    if (_dateFilter == 'Today') {
      return dt.year == now.year && dt.month == now.month && dt.day == now.day;
    }
    if (_dateFilter == 'This Week') {
      return now.difference(dt).inDays <= 7;
    }
    if (_dateFilter == 'This Month') {
      return dt.year == now.year && dt.month == now.month;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final history = widget.orders.where((o) {
      if (!o.isCompleted && !o.isCancelled) return false;
      if (_statusFilter == 'Completed' && !o.isCompleted) return false;
      if (_statusFilter == 'Cancelled' && !o.isCancelled) return false;
      if (!_matchesDate(o.createdAt)) return false;
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return o.id.toLowerCase().contains(q) ||
          o.pharmacyName.toLowerCase().contains(q) ||
          o.customerName.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        const Text(
          'Delivery History',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryText,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${history.length} past deliveries',
          style: const TextStyle(fontSize: 12.5, color: AppColors.secondaryText),
        ),
        const SizedBox(height: 12),

        // Search
        TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _query = v.trim()),
          decoration: const InputDecoration(
            hintText: 'Search Order ID, pharmacy, or customer...',
            prefixIcon: Icon(Icons.search_rounded,
                size: 20, color: AppColors.secondaryText),
            isDense: true,
          ),
        ),
        const SizedBox(height: 10),

        // Filters
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _statusFilter,
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                items: const ['All', 'Completed', 'Cancelled']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _statusFilter = v);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _dateFilter,
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                items: const ['All Time', 'Today', 'This Week', 'This Month']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _dateFilter = v);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        if (history.isEmpty)
          MediCard(
            padding: const EdgeInsets.all(24),
            child: const Column(
              children: [
                Icon(Icons.history_rounded, size: 38, color: AppColors.primary),
                SizedBox(height: 10),
                Text(
                  'No matching delivery history',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryText,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Completed and cancelled deliveries will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          )
        else
          for (final o in history) ...[
            MediCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '#${o.id}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(width: 8),
                      o.isCompleted
                          ? StatusBadge.success('Completed')
                          : StatusBadge.error('Cancelled'),
                      const Spacer(),
                      Text(
                        '₹${o.partnerEarnings.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${o.pharmacyName} → ${o.customerName}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${o.placedAtLabel} · ${o.distanceKm.toStringAsFixed(1)} km',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}
