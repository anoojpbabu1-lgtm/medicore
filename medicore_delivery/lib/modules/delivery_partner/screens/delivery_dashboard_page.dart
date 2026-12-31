import 'package:material_ui/material_ui.dart';
import '../../../core/app_colors.dart';
import '../../../services/face_verification_service.dart';
import '../../../widgets/live_camera_capture.dart';
import '../../../shared/widgets/medi_card.dart';
import '../../../shared/widgets/stat_tile.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/delivery_models.dart';
import '../services/delivery_service.dart';

class DeliveryDashboardPage extends StatelessWidget {
  final DeliveryPartnerProfile profile;
  final List<DeliveryOrderRecord> orders;
  final VoidCallback onOpenNotifications;
  final void Function(int tabIndex) onNavigateTab;
  final void Function(DeliveryOrderRecord order) onOpenOrderDetails;
  final void Function(DeliveryOrderRecord order) onOpenDirections;

  const DeliveryDashboardPage({
    super.key,
    required this.profile,
    required this.orders,
    required this.onOpenNotifications,
    required this.onNavigateTab,
    required this.onOpenOrderDetails,
    required this.onOpenDirections,
  });

  Future<void> _handleOnlineToggle(BuildContext context, bool goOnline) async {
    if (!goOnline) {
      try {
        await DeliveryService.instance.setOnlineStatus(profile.uid, false);
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update status: $e')),
        );
      }
      return;
    }

    try {
      final refEmbedding = await FaceVerificationService.instance
          .fetchPartnerEmbedding(profile.uid);
      if (refEmbedding == null) {
        if (!context.mounted) return;
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Face ID Required'),
            content: const Text(
              'Please register your Face ID in Profile before going online.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  onNavigateTab(4);
                },
                child: const Text('Go to Profile'),
              ),
            ],
          ),
        );
        return;
      }

      if (!context.mounted) return;
      final bytes = await captureLiveSelfie(context);
      if (bytes == null || !context.mounted) return;

      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Expanded(child: Text('Verifying your face...')),
            ],
          ),
        ),
      );

      final result = await FaceVerificationService.instance.verifyFace(
        imageBytes: bytes,
        filename: 'selfie.jpg',
        referenceEmbedding: refEmbedding,
      );
      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();

      if (!result.verified) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${result.message} (Match: ${result.confidencePercent.toStringAsFixed(1)}%)',
            ),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }

      await DeliveryService.instance.setOnlineStatus(profile.uid, true);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Face verified (${result.confidencePercent.toStringAsFixed(1)}% match) — You are Online!',
          ),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      if (Navigator.of(context, rootNavigator: true).canPop()) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Verification failed: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  String _todayLabel() {
    final now = DateTime.now();
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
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
    return '${weekdays[now.weekday - 1]}, ${now.day} ${months[now.month - 1]} ${now.year}';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final completedTodayList = orders.where((o) {
      if (!o.isCompleted) return false;
      if (o.createdAt == null) return true;
      return o.createdAt!.year == now.year &&
          o.createdAt!.month == now.month &&
          o.createdAt!.day == now.day;
    }).toList();

    final todayEarnings = completedTodayList.fold<double>(
      0,
      (sum, o) => sum + o.partnerEarnings,
    );
    final todayBonuses = completedTodayList.fold<double>(
      0,
      (sum, o) => sum + o.bonusAmount,
    );

    final newRequests = orders.where((o) => o.isNewRequest).toList();
    final activeOrders = orders
        .where((o) => o.isAccepted || o.isActiveDelivery)
        .toList();
    final featuredOrders = [...activeOrders, ...newRequests];

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async =>
          Future<void>.delayed(const Duration(milliseconds: 300)),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          // Header: Greeting + Date + Notification Bell + Profile Avatar
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hello, ${profile.firstName}!',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryText,
                      ),
                    ),
                    Text(
                      _todayLabel(),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              Stack(
                children: [
                  IconButton(
                    onPressed: onOpenNotifications,
                    icon: const Icon(
                      Icons.notifications_none_rounded,
                      color: AppColors.primaryText,
                    ),
                  ),
                  if (newRequests.isNotEmpty)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        width: 16,
                        height: 16,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${newRequests.length}',
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              GestureDetector(
                onTap: () => onNavigateTab(4),
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.lightPurple,
                  child: Text(
                    profile.firstName[0].toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Online / Offline Status Card
          MediCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: profile.isOnline
                        ? AppColors.success
                        : AppColors.secondaryText,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.isOnline ? "You're Online" : "You're Offline",
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryText,
                        ),
                      ),
                      Text(
                        profile.isOnline
                            ? 'Waiting for Orders'
                            : 'Go online to accept new deliveries',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: profile.isOnline,
                  activeTrackColor: AppColors.success,
                  onChanged: (val) => _handleOnlineToggle(context, val),
                ),
              ],
            ),
          ),

          // New Delivery Requests Banner
          if (newRequests.isNotEmpty) ...[
            const SizedBox(height: 10),
            MediCard(
              color: AppColors.lightPurple,
              borderColor: AppColors.primary.withValues(alpha: 0.2),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.notifications_active_outlined,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${newRequests.length} new delivery ${newRequests.length == 1 ? 'request' : 'requests'} in queue',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryText,
                      ),
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onPressed: () => onNavigateTab(1),
                    child: const Text(
                      'View Request',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),

          // Today's Earnings Card
          MediCard(
            color: AppColors.lightPurple,
            borderColor: AppColors.lightPurpleBorder,
            padding: const EdgeInsets.all(16),
            onTap: () => onNavigateTab(2),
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
                          "Today's Earnings",
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '₹${todayEarnings.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${completedTodayList.length} deliveries · ₹${todayBonuses.toStringAsFixed(0)} bonus',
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
                    Icons.currency_rupee_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Completed Today & Customer Rating
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: 'Completed Today',
                  value: '${completedTodayList.length}',
                  subtitle: '${profile.completedDeliveries} total',
                  onTap: () => onNavigateTab(3),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatTile(
                  label: 'Customer Rating',
                  value: '${profile.rating.toStringAsFixed(2)} ★',
                  subtitle: '${activeOrders.length} active orders',
                  valueColor: AppColors.primary,
                  onTap: () => onNavigateTab(4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Assigned / Active Orders Section
          if (featuredOrders.isEmpty)
            MediCard(
              padding: const EdgeInsets.all(20),
              child: const Column(
                children: [
                  Icon(Icons.two_wheeler_outlined,
                      size: 36, color: AppColors.primary),
                  SizedBox(height: 8),
                  Text(
                    'No active deliveries right now',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryText,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Stay online to receive pharmacy pickup requests.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            )
          else
            for (final order in featuredOrders.take(3)) ...[
              _AssignedOrderCard(
                order: order,
                profile: profile,
                onViewDirections: () => onOpenDirections(order),
                onViewDetails: () => onOpenOrderDetails(order),
                onAccept: () => _acceptOrder(context, order),
                onReject: () => _rejectOrder(context, order),
              ),
              const SizedBox(height: 12),
            ],

          const SizedBox(height: 4),

          // Quick Actions
          const Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.inventory_2_outlined,
                  label: 'Orders',
                  iconColor: AppColors.primary,
                  iconBg: AppColors.lightPurple,
                  onTap: () => onNavigateTab(1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Earnings',
                  iconColor: AppColors.goldText,
                  iconBg: AppColors.goldBg,
                  onTap: () => onNavigateTab(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.history_rounded,
                  label: 'History',
                  iconColor: AppColors.info,
                  iconBg: AppColors.infoBg,
                  onTap: () => onNavigateTab(3),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.headset_mic_outlined,
                  label: 'Support',
                  iconColor: AppColors.success,
                  iconBg: AppColors.successBg,
                  onTap: () => onNavigateTab(4),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _acceptOrder(
    BuildContext context,
    DeliveryOrderRecord order,
  ) async {
    try {
      await DeliveryService.instance.acceptOrder(
        order: order,
        profile: profile,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Accepted delivery #${order.id}')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    }
  }

  Future<void> _rejectOrder(
    BuildContext context,
    DeliveryOrderRecord order,
  ) async {
    try {
      await DeliveryService.instance.rejectOrder(order, profile.uid);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Declined delivery #${order.id}')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    }
  }
}

class _AssignedOrderCard extends StatelessWidget {
  final DeliveryOrderRecord order;
  final DeliveryPartnerProfile profile;
  final VoidCallback onViewDirections;
  final VoidCallback onViewDetails;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  const _AssignedOrderCard({
    required this.order,
    required this.profile,
    required this.onViewDirections,
    required this.onViewDetails,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return MediCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
              StatusBadge.purple(order.displayStatusLabel),
              const Spacer(),
              Text(
                '${order.etaLabel} · ${order.distanceKm.toStringAsFixed(1)} km',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.secondaryText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  order.customerName,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryText,
                  ),
                ),
              ),
              Text(
                '₹${order.deliveryFee.toStringAsFixed(0)} fee',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Pickup: ${order.pharmacyName}${order.pharmacyAddress.isNotEmpty ? ', ${order.pharmacyAddress}' : ''}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.secondaryText,
            ),
          ),
          Text(
            'Drop: ${order.deliveryAddress.isNotEmpty ? order.deliveryAddress : 'Customer Address'}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.secondaryText,
            ),
          ),
          const SizedBox(height: 12),
          if (order.isNewRequest)
            Row(
              children: [
                if (order.canReject) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onReject,
                      child: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: ElevatedButton(
                    onPressed: onAccept,
                    child: const Text('Accept Delivery'),
                  ),
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onViewDirections,
                    icon: const Icon(Icons.near_me_outlined, size: 16),
                    label: const Text('Directions'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.lightPurple,
                      foregroundColor: AppColors.primary,
                    ),
                    onPressed: onViewDetails,
                    child: const Text('Order Details'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color iconColor;
  final Color iconBg;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    this.iconColor = AppColors.primary,
    this.iconBg = AppColors.lightPurple,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MediCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryText,
            ),
          ),
        ],
      ),
    );
  }
}
