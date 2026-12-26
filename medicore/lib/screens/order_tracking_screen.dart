import 'package:material_ui/material_ui.dart';
import '../models/order.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/app_footer.dart';
import '../widgets/medicine_artwork.dart';

/// Visual 5-step Order Tracking screen with live simulated stage progression.
class OrderTrackingScreen extends StatelessWidget {
  const OrderTrackingScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final order = state.orderById(orderId);
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = AppBreakpoints.isDesktop(width);
    final activeStep = order.currentStage.stepIndex;

    return Column(
      children: [
        if (!isDesktop)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: const BoxDecoration(
              color: AppColors.background,
              border: Border(bottom: BorderSide(color: AppColors.outline)),
            ),
            child: SafeArea(
              bottom: false,
              child: Row(
                children: [
                  IconButton(
                    onPressed: state.popRoute,
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  Expanded(
                    child: Text(
                      'Track #${order.id}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppBreakpoints.maxContentWidth,
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isDesktop ? 24 : 16,
                        vertical: 20,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (isDesktop) ...[
                            TextButton.icon(
                              onPressed: state.popRoute,
                              icon: const Icon(
                                Icons.arrow_back_rounded,
                                size: 18,
                              ),
                              label: const Text('Back to My Orders'),
                            ),
                            const SizedBox(height: 6),
                          ],

                          // Top Order Banner
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF4B1B91), Color(0xFF703AD6)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: AppColors.softShadow,
                            ),
                            child: Wrap(
                              spacing: 16,
                              runSpacing: 12,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Order #${order.id}',
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Status: ${order.currentStage.title} • ETA: ${order.estimatedDeliveryLabel}',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white.withValues(alpha: 0.92),
                                      ),
                                    ),
                                  ],
                                ),
                                if (order.currentStage != OrderStage.delivered)
                                  FilledButton.icon(
                                    onPressed: () =>
                                        state.advanceOrderStage(order.id),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: AppColors.primary,
                                    ),
                                    icon: const Icon(
                                      Icons.fast_forward_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('Simulate Next Stage'),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          if (isDesktop)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 6,
                                  child: _buildTimelineCard(activeStep),
                                ),
                                const SizedBox(width: 22),
                                Expanded(
                                  flex: 5,
                                  child: _buildOrderDetailsColumn(state, order),
                                ),
                              ],
                            )
                          else ...[
                            _buildTimelineCard(activeStep),
                            const SizedBox(height: 16),
                            _buildOrderDetailsColumn(state, order),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                if (isDesktop) const AppFooter(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineCard(int activeStep) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Delivery Progress',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < OrderStage.values.length; i++) ...[
            Builder(
              builder: (context) {
                final stage = OrderStage.values[i];
                final completed = i <= activeStep;
                final current = i == activeStep;
                final isLast = i == OrderStage.values.length - 1;

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: completed
                                ? (current
                                    ? AppColors.primary
                                    : AppColors.success)
                                : AppColors.surface,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: completed
                                  ? Colors.transparent
                                  : AppColors.outlineStrong,
                            ),
                          ),
                          child: Icon(
                            completed
                                ? Icons.check_rounded
                                : Icons.circle_outlined,
                            size: 16,
                            color: completed
                                ? Colors.white
                                : AppColors.secondaryText,
                          ),
                        ),
                        if (!isLast)
                          Container(
                            width: 2.5,
                            height: 44,
                            color: i < activeStep
                                ? AppColors.success
                                : AppColors.outline,
                          ),
                      ],
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 3, bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  '${i + 1}. ${stage.title}',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: current
                                        ? FontWeight.w800
                                        : FontWeight.w700,
                                    color: completed
                                        ? AppColors.primaryText
                                        : AppColors.secondaryText,
                                  ),
                                ),
                                if (current) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.secondary,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Text(
                                      'Current',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              stage.subtitle,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOrderDetailsColumn(AppState state, CustomerOrder order) {
    return Column(
      children: [
        // Pharmacy & Address Details
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.outline),
            boxShadow: AppColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pharmacy & Delivery Details',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryText,
                ),
              ),
              const SizedBox(height: 12),
              _infoLine(Icons.local_pharmacy_rounded, 'Pharmacy', order.pharmacyName),
              const SizedBox(height: 8),
              _infoLine(Icons.store_mall_directory_outlined, 'Pharmacy Address', order.pharmacyAddress),
              const SizedBox(height: 8),
              _infoLine(Icons.location_on_outlined, 'Delivery Address', order.deliveryAddress),
              const SizedBox(height: 8),
              _infoLine(Icons.payments_outlined, 'Payment Status', '${order.paymentStatus} • ₹${order.total.toStringAsFixed(0)}'),
              const SizedBox(height: 8),
              _infoLine(Icons.delivery_dining_rounded, 'Delivery Partner', '${order.deliveryPartnerName} (${order.deliveryPartnerPhone})'),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => state.showToast(
                  'Calling ${order.pharmacyName} (${order.pharmacyPhone})',
                ),
                icon: const Icon(Icons.phone_outlined, size: 17),
                label: const Text('Call Pharmacy'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Ordered Medicines List
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.outline),
            boxShadow: AppColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ordered Medicines (${order.totalItemCount})',
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryText,
                ),
              ),
              const SizedBox(height: 12),
              for (final item in order.items) ...[
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: MedicineArtwork(
                          visualType: item.visualType,
                          accentColor: item.accentColor,
                          secondaryColor: AppColors.accent,
                          size: 38,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.medicineName,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${item.strength} • Qty: ${item.quantity}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '₹${item.lineTotal.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _infoLine(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.secondaryText,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
