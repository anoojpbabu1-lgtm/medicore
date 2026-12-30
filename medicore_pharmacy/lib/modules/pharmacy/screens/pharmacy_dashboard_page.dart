import 'package:material_ui/material_ui.dart';
import '../../../core/app_colors.dart';
import '../../../shared/widgets/medi_card.dart';
import '../../../shared/widgets/stat_tile.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/pharmacy_order_model.dart';
import '../services/pharmacy_service.dart';

class PharmacyDashboardPage extends StatelessWidget {
  final PharmacyProfile profile;
  final List<PharmacyOrderRecord> orders;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenProfile;
  final void Function(int tabIndex, {PharmacyOrderRecord? selectedOrder})
      onNavigateTab;

  const PharmacyDashboardPage({
    super.key,
    required this.profile,
    required this.orders,
    required this.onOpenNotifications,
    required this.onOpenProfile,
    required this.onNavigateTab,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayOrders = orders.where((o) {
      if (o.createdAt == null) return true;
      return o.createdAt!.year == now.year &&
          o.createdAt!.month == now.month &&
          o.createdAt!.day == now.day;
    }).toList();

    final todaySales = todayOrders
        .where((o) => !o.isCancelled)
        .fold<double>(0, (sum, o) => sum + o.total);
    final fulfilledCount =
        todayOrders.where((o) => o.isCompleted).length;
    final pendingCount =
        orders.where((o) => o.isNew).length;
    final rxToVerifyCount =
        orders.where((o) => o.needsRx && !o.isRxVerified && !o.isCancelled).length;
    final preparingCount =
        orders.where((o) => o.isPreparing).length;

    final incomingOrders = orders
        .where((o) => !o.isCompleted && !o.isCancelled)
        .toList();

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async => Future<void>.delayed(const Duration(milliseconds: 300)),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          // Header
          _PharmacyHeader(
            profile: profile,
            onOpenNotifications: onOpenNotifications,
            onOpenProfile: onOpenProfile,
          ),
          const SizedBox(height: 14),

          // Store Open / Closed Toggle
          _StoreStatusCard(profile: profile),
          const SizedBox(height: 12),

          // Today's Pharmacy Sales Card
          MediCard(
            color: AppColors.lightPurple,
            borderColor: AppColors.lightPurpleBorder,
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
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          "Today's Pharmacy Sales",
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '₹${todaySales.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$fulfilledCount orders fulfilled · $pendingCount awaiting action',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.lightPurpleBorder),
                  ),
                  child: const Icon(
                    Icons.storefront_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Mini Stat Cards: Rx to Verify & Preparing / Pending
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: 'Rx to Verify',
                  value: '$rxToVerifyCount',
                  subtitle: 'Needs pharmacist check',
                  valueColor: AppColors.primary,
                  subtitleColor: AppColors.warning,
                  onTap: () => onNavigateTab(1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatTile(
                  label: 'Preparing',
                  value: '$preparingCount',
                  subtitle: 'Pending orders: $pendingCount',
                  subtitleColor: AppColors.success,
                  onTap: () => onNavigateTab(2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Incoming Orders Section Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Incoming Orders',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryText,
                ),
              ),
              StatusBadge.purple('$pendingCount New'),
            ],
          ),
          const SizedBox(height: 10),

          if (incomingOrders.isEmpty)
            MediCard(
              padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
              child: Column(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.lightPurple,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.inbox_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'No incoming orders right now',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    profile.isStoreOpen
                        ? 'New customer orders will appear here in real time.'
                        : 'Store is currently closed. Toggle Store Open to receive orders.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            )
          else
            for (final order in incomingOrders) ...[
              _IncomingOrderCard(
                order: order,
                onViewOrder: () => _showOrderDetails(context, order),
                onViewRx: () => onNavigateTab(1, selectedOrder: order),
                onPackOrder: () => onNavigateTab(2, selectedOrder: order),
                onConnectAgent: () => onNavigateTab(3, selectedOrder: order),
                onAccept: () => _handleAccept(context, order),
                onDecline: () => _handleDecline(context, order),
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }

  Future<void> _handleAccept(
    BuildContext context,
    PharmacyOrderRecord order,
  ) async {
    try {
      await PharmacyService.instance.acceptOrder(order, verifyRx: order.needsRx);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order #${order.id} accepted')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not accept order: $e')),
      );
    }
  }

  Future<void> _handleDecline(
    BuildContext context,
    PharmacyOrderRecord order,
  ) async {
    final reasonCtrl = TextEditingController(text: 'Medicine out of stock');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Decline #${order.id}?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Provide a reason for declining this order:',
              style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(hintText: 'Reason'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Decline Order'),
          ),
        ],
      ),
    );
    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();

    if (confirmed != true) return;
    try {
      await PharmacyService.instance.declineOrder(
        order,
        reason: reason.isEmpty ? 'Declined by pharmacy' : reason,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order #${order.id} declined')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not decline order: $e')),
      );
    }
  }

  void _showOrderDetails(BuildContext context, PharmacyOrderRecord order) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Order #${order.id}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryText,
                  ),
                ),
                StatusBadge.purple(order.status),
              ],
            ),
            const SizedBox(height: 12),
            _detailLine('Customer', order.customerName),
            if (order.customerPhone.isNotEmpty)
              _detailLine('Phone', order.customerPhone),
            if (order.deliveryAddress.isNotEmpty)
              _detailLine('Address', order.deliveryAddress),
            _detailLine('Payment', '${order.paymentMethod} · ${order.paymentStatus}'),
            const Divider(height: 22),
            const Text(
              'Medicines Ordered',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.primaryText,
              ),
            ),
            const SizedBox(height: 8),
            for (final item in order.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Text(item.displayLabel)),
                    Text(
                      '₹${(item.unitPrice * item.quantity).toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Amount',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                Text(
                  '₹${order.total.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailLine(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 84,
              child: Text(
                k,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.secondaryText,
                ),
              ),
            ),
            Expanded(
              child: Text(
                v,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryText,
                ),
              ),
            ),
          ],
        ),
      );
}

class _PharmacyHeader extends StatelessWidget {
  final PharmacyProfile profile;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenProfile;

  const _PharmacyHeader({
    required this.profile,
    required this.onOpenNotifications,
    required this.onOpenProfile,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.lightPurple,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Image.asset(
            'assets/images/medi_core_logo.png',
            fit: BoxFit.contain,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryText,
                ),
              ),
              Text(
                '${profile.address} · Lic #${profile.licenceNumber}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.secondaryText,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: onOpenNotifications,
          icon: const Icon(
            Icons.notifications_none_rounded,
            color: AppColors.primaryText,
          ),
        ),
        GestureDetector(
          onTap: onOpenProfile,
          child: CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.lightPurple,
            child: Text(
              profile.name.isNotEmpty
                  ? profile.name[0].toUpperCase()
                  : 'P',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StoreStatusCard extends StatelessWidget {
  final PharmacyProfile profile;
  const _StoreStatusCard({required this.profile});

  @override
  Widget build(BuildContext context) {
    final isOpen = profile.isStoreOpen;
    return MediCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isOpen ? AppColors.success : AppColors.error,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isOpen ? 'Store Open' : 'Store Closed',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryText,
                  ),
                ),
                Text(
                  isOpen
                      ? 'Accepting new Rx & OTC orders'
                      : 'New order assignments paused',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: isOpen,
            activeTrackColor: AppColors.success,
            onChanged: (val) async {
              try {
                await PharmacyService.instance.setStoreOpen(profile.uid, val);
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to update store status: $e')),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}

class _IncomingOrderCard extends StatelessWidget {
  final PharmacyOrderRecord order;
  final VoidCallback onViewOrder;
  final VoidCallback onViewRx;
  final VoidCallback onPackOrder;
  final VoidCallback onConnectAgent;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const _IncomingOrderCard({
    required this.order,
    required this.onViewOrder,
    required this.onViewRx,
    required this.onPackOrder,
    required this.onConnectAgent,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    final badge = order.isNew
        ? (order.needsRx
            ? StatusBadge.warning('Rx Uploaded')
            : StatusBadge.info('OTC Order'))
        : StatusBadge.success(order.status);

    return MediCard(
      padding: const EdgeInsets.all(14),
      onTap: onViewOrder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Order ID + Badge + Date
          Row(
            children: [
              Text(
                '#${order.id}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryText,
                ),
              ),
              const SizedBox(width: 8),
              badge,
              const Spacer(),
              Text(
                order.placedAtLabel,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.secondaryText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Customer + Amount
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  order.customerName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryText,
                  ),
                ),
              ),
              Text(
                '₹${order.total.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            order.itemsSummary.isEmpty ? 'Medicines ordered' : order.itemsSummary,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.secondaryText,
            ),
          ),

          // Rx Banner if prescription attached
          if (order.needsRx) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.description_outlined,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      order.rxDoctorName != null && order.rxDoctorName!.isNotEmpty
                          ? '${order.rxDoctorName} · Rx attached'
                          : 'Prescription attached',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.primaryText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: onViewRx,
                    child: const Text(
                      'Cross-Verify Rx',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),

          // Action buttons
          if (order.isNew)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.errorBg,
                      foregroundColor: AppColors.error,
                    ),
                    onPressed: onDecline,
                    child: const Text('Decline'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onAccept,
                    child: Text(
                      order.needsRx ? 'Verify & Accept' : 'Accept Order',
                    ),
                  ),
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.lightPurple,
                      foregroundColor: AppColors.primary,
                    ),
                    onPressed: onPackOrder,
                    child: const Text('Pack Order'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onConnectAgent,
                    icon: const Icon(Icons.two_wheeler_rounded, size: 16),
                    label: const Text('Connect Agent'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
