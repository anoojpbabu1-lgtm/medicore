import 'package:material_ui/material_ui.dart';
import '../models/medicine.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/app_footer.dart';
import '../widgets/cart_helper.dart';
import '../widgets/medicine_artwork.dart';

/// Dedicated Medicine Details page matching Panel 6 of the Medi Core UI design.
class MedicineDetailsScreen extends StatefulWidget {
  const MedicineDetailsScreen({super.key, required this.medicineId});

  final String medicineId;

  @override
  State<MedicineDetailsScreen> createState() => _MedicineDetailsScreenState();
}

class _MedicineDetailsScreenState extends State<MedicineDetailsScreen> {
  String? _selectedPharmacyId;
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final medicine = state.medicineById(widget.medicineId);
    final offers = List<PharmacyOffer>.from(state.offersForMedicine(medicine))
      ..sort((a, b) => a.price.compareTo(b.price));

    final hasPickedPharmacy = _selectedPharmacyId != null;
    final selectedOffer = offers.firstWhere(
      (o) => o.pharmacyId == _selectedPharmacyId,
      orElse: () => offers.first,
    );
    final selectedPharmacy = state.pharmacyById(selectedOffer.pharmacyId);
    final selectedPharmacyLabel =
        hasPickedPharmacy ? selectedPharmacy.name : 'Select a pharmacy below';
    final isWishlisted = state.isWishlisted(medicine.id);
    final isInCart = state.cartItems.any((c) => c.medicine.id == medicine.id);
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = AppBreakpoints.isDesktop(width);
    final lineTotal = selectedOffer.price * _quantity;

    return Column(
      children: [
        // Mobile AppBar matching Panel 6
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
                  const Expanded(
                    child: Text(
                      'Medicine Details',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryText,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => state.toggleWishlist(medicine.id),
                    icon: Icon(
                      isWishlisted
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: isWishlisted
                          ? AppColors.error
                          : AppColors.primaryText,
                    ),
                  ),
                  Stack(
                    children: [
                      IconButton(
                        onPressed: state.openCart,
                        icon: const Icon(
                          Icons.shopping_bag_outlined,
                          color: AppColors.primary,
                        ),
                      ),
                      if (state.cartItemCount > 0)
                        Positioned(
                          right: 6,
                          top: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${state.cartItemCount}',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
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
                        vertical: 18,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (isDesktop) ...[
                            Row(
                              children: [
                                TextButton.icon(
                                  onPressed: state.popRoute,
                                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                                  label: const Text('Back'),
                                ),
                                const Spacer(),
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      state.toggleWishlist(medicine.id),
                                  icon: Icon(
                                    isWishlisted
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    color: isWishlisted
                                        ? AppColors.error
                                        : AppColors.primary,
                                    size: 18,
                                  ),
                                  label: Text(
                                    isWishlisted ? 'Saved' : 'Save to Wishlist',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                          ],

                          if (isDesktop)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: _ArtworkPanel(medicine: medicine),
                                ),
                                const SizedBox(width: 24),
                                Expanded(
                                  flex: 6,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _DetailsSummaryBlock(
                                        medicine: medicine,
                                        selectedOffer: selectedOffer,
                                        selectedPharmacyName:
                                            selectedPharmacyLabel,
                                      ),
                                      const SizedBox(height: 16),
                                      _DesktopActionCard(
                                        quantity: _quantity,
                                        onDecrement: () {
                                          if (_quantity > 1) {
                                            setState(() => _quantity--);
                                          }
                                        },
                                        onIncrement: () {
                                          if (_quantity < 20) {
                                            setState(() => _quantity++);
                                          }
                                        },
                                        total: lineTotal,
                                        inStock: selectedOffer.inStock,
                                        isInCart: isInCart,
                                        pharmacyName: selectedPharmacy.name,
                                        onAdd: () => handleAddToCartWithPrompt(
                                          context,
                                          medicine,
                                          pharmacyId: selectedOffer.pharmacyId,
                                          quantity: _quantity,
                                        ),
                                        onGoToCart: state.openCart,
                                        onBuyNow: () => _buyNow(
                                          context,
                                          medicine,
                                          selectedOffer,
                                        ),
                                      ),
                                      const SizedBox(height: 18),
                                      _AboutMedicineCard(medicine: medicine),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            _ArtworkPanel(medicine: medicine),
                            const SizedBox(height: 16),
                            _DetailsSummaryBlock(
                              medicine: medicine,
                              selectedOffer: selectedOffer,
                              selectedPharmacyName: selectedPharmacyLabel,
                            ),
                            const SizedBox(height: 16),
                            _AboutMedicineCard(medicine: medicine),
                          ],

                          const SizedBox(height: 24),
                          // Available Pharmacies Section (matches Panel 6)
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Available Pharmacies',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryText,
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => state.openPharmacyComparison(
                                  medicineId: medicine.id,
                                ),
                                icon: const Icon(
                                  Icons.compare_arrows_rounded,
                                  size: 18,
                                ),
                                label: const Text('Compare all'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          for (var i = 0; i < offers.length; i++) ...[
                            _PharmacyOfferRow(
                              offer: offers[i],
                              isBestPrice: i == 0 && offers[i].inStock,
                              isSelected: hasPickedPharmacy &&
                                  offers[i].pharmacyId ==
                                      selectedOffer.pharmacyId,
                              onSelect: () {
                                setState(() {
                                  _selectedPharmacyId = offers[i].pharmacyId;
                                });
                              },
                            ),
                            const SizedBox(height: 10),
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

        // Sticky Bottom Bar on Mobile (matches Panel 6)
        if (!isDesktop)
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: const BoxDecoration(
              color: AppColors.background,
              border: Border(top: BorderSide(color: AppColors.outline)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.outline),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: _quantity > 1
                              ? () => setState(() => _quantity--)
                              : null,
                          icon: const Icon(Icons.remove_rounded, size: 18),
                        ),
                        Text(
                          '$_quantity',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: _quantity < 20
                              ? () => setState(() => _quantity++)
                              : null,
                          icon: const Icon(Icons.add_rounded, size: 18),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (!selectedOffer.inStock)
                    const Expanded(
                      child: FilledButton(
                        onPressed: null,
                        child: Text('Out of Stock'),
                      ),
                    )
                  else ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: isInCart
                            ? state.openCart
                            : () => handleAddToCartWithPrompt(
                                  context,
                                  medicine,
                                  pharmacyId: selectedOffer.pharmacyId,
                                  quantity: _quantity,
                                ),
                        child: Text(
                          isInCart ? 'Go to Cart' : 'Add to Cart',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: () =>
                            _buyNow(context, medicine, selectedOffer),
                        child: Text(
                          'Buy Now • ₹${lineTotal.toStringAsFixed(0)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _buyNow(
    BuildContext context,
    Medicine medicine,
    PharmacyOffer selectedOffer,
  ) async {
    final state = AppStateScope.of(context);
    await handleAddToCartWithPrompt(
      context,
      medicine,
      pharmacyId: selectedOffer.pharmacyId,
      quantity: _quantity,
    );
    state.openCheckout();
  }
}

class _ArtworkPanel extends StatelessWidget {
  const _ArtworkPanel({required this.medicine});

  final Medicine medicine;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 240,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppColors.cardShadow,
      ),
      child: Center(
        child: Container(
          width: 185,
          height: 185,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Center(
            child: MedicineArtwork(
              visualType: medicine.visualType,
              accentColor: medicine.accentColor,
              secondaryColor: medicine.secondaryAccentColor,
              size: 145,
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailsSummaryBlock extends StatelessWidget {
  const _DetailsSummaryBlock({
    required this.medicine,
    required this.selectedOffer,
    required this.selectedPharmacyName,
  });

  final Medicine medicine;
  final PharmacyOffer selectedOffer;
  final String selectedPharmacyName;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: medicine.prescriptionRequired
                    ? AppColors.errorContainer
                    : AppColors.successContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                medicine.prescriptionRequired
                    ? 'Prescription Required'
                    : 'OTC • No Prescription Needed',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: medicine.prescriptionRequired
                      ? AppColors.error
                      : const Color(0xFF0A7456),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'In Stock at ${medicine.availablePharmacyCount} Pharmacies',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          '${medicine.name} (${medicine.packSize})',
          style: const TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: AppColors.primaryText,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Brand: ${medicine.brand} • Mfr: ${medicine.manufacturer}\nGeneric: ${medicine.genericName} • Strength: ${medicine.strength}',
          style: const TextStyle(
            fontSize: 13,
            height: 1.45,
            color: AppColors.secondaryText,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              '₹${selectedOffer.price.toStringAsFixed(2)}',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 10),
            if (selectedOffer.discountPercent > 0) ...[
              Text(
                'MRP ₹${selectedOffer.mrp.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 14,
                  decoration: TextDecoration.lineThrough,
                  color: AppColors.secondaryText,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.successContainer,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${selectedOffer.discountPercent}% OFF',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0A7456),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Selected pharmacy: $selectedPharmacyName • ${selectedOffer.inStock ? "${selectedOffer.stockCount} packs available" : "Out of Stock"}',
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.secondaryText,
          ),
        ),
      ],
    );
  }
}

class _DesktopActionCard extends StatelessWidget {
  const _DesktopActionCard({
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
    required this.total,
    required this.inStock,
    required this.isInCart,
    required this.pharmacyName,
    required this.onAdd,
    required this.onGoToCart,
    required this.onBuyNow,
  });

  final int quantity;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final double total;
  final bool inStock;
  final bool isInCart;
  final String pharmacyName;
  final VoidCallback onAdd;
  final VoidCallback onGoToCart;
  final VoidCallback onBuyNow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.outline),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: quantity > 1 ? onDecrement : null,
                  icon: const Icon(Icons.remove_rounded, size: 18),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    '$quantity',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: quantity < 20 ? onIncrement : null,
                  icon: const Icon(Icons.add_rounded, size: 18),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (!inStock)
            Expanded(
              child: FilledButton.icon(
                onPressed: null,
                icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                label: const Text('Currently Out of Stock'),
              ),
            )
          else ...[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: isInCart ? onGoToCart : onAdd,
                icon: Icon(
                  isInCart
                      ? Icons.shopping_cart_checkout_rounded
                      : Icons.add_shopping_cart_rounded,
                  size: 18,
                ),
                label: Text(
                  isInCart ? 'Go to Cart' : 'Add to Cart ($pharmacyName)',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: onBuyNow,
                icon: const Icon(Icons.flash_on_rounded, size: 18),
                label: Text('Buy Now • ₹${total.toStringAsFixed(0)}'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AboutMedicineCard extends StatelessWidget {
  const _AboutMedicineCard({required this.medicine});

  final Medicine medicine;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'About this medicine',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            medicine.description,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: AppColors.secondaryText,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _InfoTile(
                  label: 'Typical Dosage',
                  value: medicine.typicalDosage,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _InfoTile(
                  label: 'Active Ingredient',
                  value: medicine.activeIngredient,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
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
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryText,
            ),
          ),
        ],
      ),
    );
  }
}

class _PharmacyOfferRow extends StatelessWidget {
  const _PharmacyOfferRow({
    required this.offer,
    required this.isBestPrice,
    required this.isSelected,
    required this.onSelect,
  });

  final PharmacyOffer offer;
  final bool isBestPrice;
  final bool isSelected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final pharmacy = AppStateScope.of(context).pharmacyById(offer.pharmacyId);

    return Material(
      color: isSelected
          ? AppColors.secondary.withValues(alpha: 0.55)
          : AppColors.background,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: offer.inStock ? onSelect : null,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.outline,
              width: isSelected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isSelected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: isSelected ? AppColors.primary : AppColors.secondaryText,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          pharmacy.name,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryText,
                          ),
                        ),
                        if (isBestPrice)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.successContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Best Price',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0A7456),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${pharmacy.distanceLabel} • ${offer.deliveryMinutes} min • ★ ${pharmacy.rating} • ${offer.inStock ? "In Stock (${offer.stockCount})" : "Out of Stock"}',
                      style: TextStyle(
                        fontSize: 12,
                        color: offer.inStock
                            ? AppColors.secondaryText
                            : AppColors.error,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '₹${offer.price.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
