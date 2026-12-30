import 'package:material_ui/material_ui.dart';
import '../../../core/app_colors.dart';
import '../../../shared/widgets/medi_card.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/delivery_models.dart';
import '../services/delivery_service.dart';
import 'active_delivery_screen.dart';

class MyOrdersPage extends StatefulWidget {
  final DeliveryPartnerProfile profile;
  final List<DeliveryOrderRecord> orders;

  const MyOrdersPage({
    super.key,
    required this.profile,
    required this.orders,
  });

  @override
  State<MyOrdersPage> createState() => _MyOrdersPageState();
}

class _MyOrdersPageState extends State<MyOrdersPage> {
  int _selectedTab = 0; // 0: New, 1: Accepted, 2: Active, 3: Done
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<DeliveryOrderRecord> _filterByTab(int tab) {
    return widget.orders.where((o) {
      final matchesTab = switch (tab) {
        0 => o.isNewRequest && !o.isCancelled,
        1 => o.isAccepted && !o.isCancelled,
        2 => o.isActiveDelivery && !o.isCancelled,
        3 => o.isCompleted,
        _ => false,
      };
      if (!matchesTab) return false;
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return o.id.toLowerCase().contains(q) ||
          o.pharmacyName.toLowerCase().contains(q) ||
          o.customerName.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final newCount = _filterByTab(0).length;
    final acceptedCount = _filterByTab(1).length;
    final activeCount = _filterByTab(2).length;
    final doneCount = _filterByTab(3).length;
    final displayed = _filterByTab(_selectedTab);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        // Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'My Orders',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryText,
              ),
            ),
            widget.profile.isOnline
                ? StatusBadge.success('Online')
                : StatusBadge.warning('Offline'),
          ],
        ),
        const SizedBox(height: 12),

        // 4 Pill Tabs
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              _OrderTabPill(
                label: 'New ($newCount)',
                selected: _selectedTab == 0,
                onTap: () => setState(() => _selectedTab = 0),
              ),
              _OrderTabPill(
                label: acceptedCount > 0 ? 'Accepted ($acceptedCount)' : 'Accepted',
                selected: _selectedTab == 1,
                selectedColor: const Color(0xFFE9DEF5),
                selectedTextColor: AppColors.primary,
                onTap: () => setState(() => _selectedTab = 1),
              ),
              _OrderTabPill(
                label: activeCount > 0 ? 'Active ($activeCount)' : 'Active',
                selected: _selectedTab == 2,
                selectedColor: const Color(0xFFF4B740),
                selectedTextColor: AppColors.primaryText,
                onTap: () => setState(() => _selectedTab = 2),
              ),
              _OrderTabPill(
                label: doneCount > 0 ? 'Done ($doneCount)' : 'Done',
                selected: _selectedTab == 3,
                selectedColor: const Color(0xFF2E9D69),
                selectedTextColor: AppColors.white,
                onTap: () => setState(() => _selectedTab = 3),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Search bar
        TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _query = v.trim()),
          decoration: const InputDecoration(
            hintText: 'Search Order ID or pharmacy...',
            prefixIcon: Icon(Icons.search_rounded,
                size: 20, color: AppColors.secondaryText),
            isDense: true,
          ),
        ),
        const SizedBox(height: 14),

        if (displayed.isEmpty)
          MediCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(Icons.inventory_2_outlined,
                    size: 38, color: AppColors.primary),
                const SizedBox(height: 10),
                Text(
                  'No orders in this tab',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryText,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Orders matching this stage will appear here in real time.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: AppColors.secondaryText),
                ),
              ],
            ),
          )
        else
          for (final order in displayed) ...[
            _OrderListCard(
              order: order,
              profile: widget.profile,
              onOpenActive: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ActiveDeliveryScreen(
                      orderId: order.id,
                      profile: widget.profile,
                    ),
                  ),
                );
              },
              onAccept: () async {
                try {
                  await DeliveryService.instance.acceptOrder(
                    order: order,
                    profile: widget.profile,
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Accepted #${order.id}')),
                  );
                  setState(() => _selectedTab = 1);
                } catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$e')),
                  );
                }
              },
              onReject: () async {
                try {
                  await DeliveryService.instance
                      .rejectOrder(order, widget.profile.uid);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Declined #${order.id}')),
                  );
                } catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$e')),
                  );
                }
              },
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class _OrderTabPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color selectedColor;
  final Color selectedTextColor;
  final VoidCallback onTap;

  const _OrderTabPill({
    required this.label,
    required this.selected,
    this.selectedColor = AppColors.primary,
    this.selectedTextColor = AppColors.white,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? selectedColor : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: selected ? selectedTextColor : AppColors.secondaryText,
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderListCard extends StatelessWidget {
  final DeliveryOrderRecord order;
  final DeliveryPartnerProfile profile;
  final VoidCallback onOpenActive;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  const _OrderListCard({
    required this.order,
    required this.profile,
    required this.onOpenActive,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return MediCard(
      padding: const EdgeInsets.all(14),
      onTap: onOpenActive,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '#${order.id} · ${order.distanceKm.toStringAsFixed(1)} km',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.secondaryText,
                ),
              ),
              const Spacer(),
              Text(
                '₹${order.deliveryFee.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${order.pharmacyName} → ${order.customerName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryText,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge.purple(order.displayStatusLabel),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${order.pharmacyAddress.isNotEmpty ? order.pharmacyAddress : 'Pharmacy'} → ${order.deliveryAddress.isNotEmpty ? order.deliveryAddress : 'Customer'}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.secondaryText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${order.placedAtLabel} · ${order.itemCount} medicine items',
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.secondaryText,
            ),
          ),
          const SizedBox(height: 12),
          if (order.isNewRequest)
            Row(
              children: [
                if (order.canReject) ...[
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.lightPurple,
                        foregroundColor: AppColors.primary,
                      ),
                      onPressed: onReject,
                      child: const Text('Decline'),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: ElevatedButton(
                    onPressed: onAccept,
                    child: const Text('Accept Order'),
                  ),
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onOpenActive,
                    child: const Text('View Details'),
                  ),
                ),
                if (!order.isCompleted) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.lightPurple,
                        foregroundColor: AppColors.primary,
                      ),
                      onPressed: onOpenActive,
                      child: const Text('Update Status'),
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}
