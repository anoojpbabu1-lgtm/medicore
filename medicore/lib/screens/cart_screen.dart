import 'package:material_ui/material_ui.dart';
import '../data/sample_orders.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/app_footer.dart';
import '../widgets/medicine_artwork.dart';

/// Functional single-pharmacy Shopping Cart page.
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _promoCtrl = TextEditingController();

  @override
  void dispose() {
    _promoCtrl.dispose();
    super.dispose();
  }

  Future<void> _showSwitchPharmacyDialog(BuildContext context) async {
    final state = AppStateScope.of(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Select Fulfilling Pharmacy'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Compare total cart fulfillment across verified pharmacies near you:',
                  style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
                ),
                const SizedBox(height: 12),
                for (final pharmacy in state.pharmacies) ...[
                  Builder(
                    builder: (context) {
                      double simulatedTotal = 0;
                      var allAvailable = true;
                      for (final item in state.cartItems) {
                        final offer = item.medicine.offerForPharmacy(pharmacy.id);
                        if (offer == null || !offer.inStock) {
                          allAvailable = false;
                        } else {
                          simulatedTotal += offer.price * item.quantity;
                        }
                      }
                      final selected =
                          pharmacy.id == state.selectedCartPharmacyId;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          onTap: allAvailable
                              ? () {
                                  state.switchCartPharmacy(pharmacy.id);
                                  Navigator.of(ctx).pop();
                                }
                              : null,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.secondary.withValues(alpha: 0.6)
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.outline,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        pharmacy.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                      Text(
                                        '${pharmacy.distanceLabel} • ${pharmacy.deliveryEstimateLabel}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.secondaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  allAvailable
                                      ? '₹${simulatedTotal.toStringAsFixed(0)}'
                                      : 'Partial Stock',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: allAvailable
                                        ? AppColors.primary
                                        : AppColors.error,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = AppBreakpoints.isDesktop(width);
    final pharmacy = state.selectedCartPharmacy;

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
                      'Shopping Cart (${state.cartItemCount})',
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
                      child: state.cartItems.isEmpty
                          ? _EmptyCartState(
                              onBrowse: () => state.openMedicines(),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (isDesktop) ...[
                                  TextButton.icon(
                                    onPressed: state.popRoute,
                                    icon: const Icon(
                                      Icons.arrow_back_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('Continue Shopping'),
                                  ),
                                  const SizedBox(height: 6),
                                ],
                                const Text(
                                  'Your Medicine Cart',
                                  style: TextStyle(
                                    fontSize: 23,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryText,
                                  ),
                                ),
                                const SizedBox(height: 16),

                                if (isDesktop)
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        flex: 7,
                                        child: _buildCartListSection(
                                          context,
                                          state,
                                          pharmacy.name,
                                          pharmacy.deliveryEstimateLabel,
                                        ),
                                      ),
                                      const SizedBox(width: 24),
                                      Expanded(
                                        flex: 4,
                                        child: _buildSummaryCard(state),
                                      ),
                                    ],
                                  )
                                else ...[
                                  _buildCartListSection(
                                    context,
                                    state,
                                    pharmacy.name,
                                    pharmacy.deliveryEstimateLabel,
                                  ),
                                  const SizedBox(height: 18),
                                  _buildSummaryCard(state),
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

  Widget _buildCartListSection(
    BuildContext context,
    AppState state,
    String pharmacyName,
    String deliveryEstimate,
  ) {
    return Column(
      children: [
        // Single-pharmacy fulfillment banner
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.secondary.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.outlineStrong),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.local_pharmacy_rounded,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fulfilling from $pharmacyName',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryText,
                      ),
                    ),
                    Text(
                      'Est. delivery in $deliveryEstimate • Single-pharmacy sealed package',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => _showSwitchPharmacyDialog(context),
                child: const Text('Switch'),
              ),
            ],
          ),
        ),
        if (state.cartRequiresPrescription) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: AppColors.warningContainer,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.receipt_long_rounded,
                  color: Color(0xFFB37400),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Your cart includes Rx medicine(s). Attach a prescription during checkout.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryText,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: state.openPrescriptionUpload,
                  child: const Text('Upload Rx'),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        for (final item in state.cartItems) ...[
          Builder(
            builder: (context) {
              final unitPrice = state.unitPriceForCartItem(item.medicine);
              final linePrice = unitPrice * item.quantity;

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.outline),
                  boxShadow: AppColors.cardShadow,
                ),
                child: Row(
                  children: [
                    InkWell(
                      onTap: () => state.openMedicineDetails(item.medicine.id),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 74,
                        height: 74,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: MedicineArtwork(
                            visualType: item.medicine.visualType,
                            accentColor: item.medicine.accentColor,
                            secondaryColor: item.medicine.secondaryAccentColor,
                            size: 62,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () => state
                                      .openMedicineDetails(item.medicine.id),
                                  child: Text(
                                    item.medicine.name,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primaryText,
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove item',
                                onPressed: () =>
                                    state.removeFromCart(item.medicine.id),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.error,
                                  size: 20,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '${item.medicine.strength} • ${item.medicine.packSize}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.secondaryText,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.outline),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => state.updateCartQuantity(
                                        item.medicine.id,
                                        item.quantity - 1,
                                      ),
                                      icon: const Icon(
                                        Icons.remove_rounded,
                                        size: 16,
                                      ),
                                    ),
                                    Text(
                                      '${item.quantity}',
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => state.updateCartQuantity(
                                        item.medicine.id,
                                        item.quantity + 1,
                                      ),
                                      icon: const Icon(
                                        Icons.add_rounded,
                                        size: 16,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '₹${linePrice.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primaryText,
                                    ),
                                  ),
                                  Text(
                                    '₹${unitPrice.toStringAsFixed(0)} each',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.secondaryText,
                                    ),
                                  ),
                                ],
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
          ),
        ],
      ],
    );
  }

  Widget _buildSummaryCard(AppState state) {
    final freeRemaining =
        state.selectedCartPharmacy.freeDeliveryThreshold - state.cartSubtotal;

    return Container(
      padding: const EdgeInsets.all(18),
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
            'Promo Code & Offers',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _promoCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Enter MEDI20, FREEDEL...',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () => state.applyPromoCode(_promoCtrl.text),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                child: const Text('Apply'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final offer in samplePromoOffers)
                ActionChip(
                  label: Text(
                    offer.code,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: state.appliedPromoCode == offer.code
                          ? AppColors.primary
                          : AppColors.primaryText,
                    ),
                  ),
                  backgroundColor: state.appliedPromoCode == offer.code
                      ? AppColors.secondary
                      : AppColors.surface,
                  onPressed: () {
                    _promoCtrl.text = offer.code;
                    state.applyPromoCode(offer.code);
                  },
                ),
              if (state.appliedPromoCode.isNotEmpty)
                ActionChip(
                  label: const Text(
                    'Remove Coupon',
                    style: TextStyle(fontSize: 11.5, color: AppColors.error),
                  ),
                  onPressed: () {
                    _promoCtrl.clear();
                    state.removePromoCode();
                  },
                ),
            ],
          ),
          const Divider(height: 26),
          const Text(
            'Order Summary',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 12),
          _summaryRow('Subtotal', '₹${state.cartSubtotal.toStringAsFixed(0)}'),
          const SizedBox(height: 8),
          _summaryRow(
            'Delivery Charges',
            state.cartDeliveryFee == 0
                ? 'FREE'
                : '₹${state.cartDeliveryFee.toStringAsFixed(0)}',
            highlightGreen: state.cartDeliveryFee == 0,
          ),
          const SizedBox(height: 8),
          _summaryRow(
            'Discount ${state.appliedPromoCode.isNotEmpty ? "(${state.appliedPromoCode})" : ""}',
            state.cartDiscount > 0
                ? '-₹${state.cartDiscount.toStringAsFixed(0)}'
                : '₹0',
            highlightGreen: state.cartDiscount > 0,
          ),
          if (freeRemaining > 0 && state.cartDeliveryFee > 0) ...[
            const SizedBox(height: 8),
            Text(
              'Add ₹${freeRemaining.ceil()} more for free delivery from ${state.selectedCartPharmacy.name}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],
          const Divider(height: 24),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Final Total',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryText,
                  ),
                ),
              ),
              Text(
                '₹${state.cartTotal.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: state.openCheckout,
              icon: const Icon(Icons.lock_outline_rounded, size: 18),
              label: const Text('Proceed to Checkout'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(
    String label,
    String value, {
    bool highlightGreen = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.secondaryText,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: highlightGreen ? AppColors.success : AppColors.primaryText,
          ),
        ),
      ],
    );
  }
}

class _EmptyCartState extends StatelessWidget {
  const _EmptyCartState({required this.onBrowse});

  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 54),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: AppColors.secondary,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.shopping_bag_outlined,
              size: 44,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Your Medi Core cart is empty',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Search medicines, compare verified pharmacies nearby, and add what you need.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              color: AppColors.secondaryText,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onBrowse,
            icon: const Icon(Icons.medication_rounded, size: 19),
            label: const Text('Browse Medicines'),
          ),
        ],
      ),
    );
  }
}
