import 'package:material_ui/material_ui.dart';
import '../models/medicine.dart';
import '../models/pharmacy.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/app_footer.dart';
import '../widgets/cart_helper.dart';
import '../widgets/medicine_artwork.dart';
import '../widgets/product_card.dart';

/// Core Medi Core feature: side-by-side Pharmacy Price, Distance, Stock & ETA Comparison,
/// plus browsing nearby pharmacies and their local stock.
class PharmacyComparisonScreen extends StatelessWidget {
  const PharmacyComparisonScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = AppBreakpoints.isDesktop(width);

    final selectedMedicine = state.medicineById(state.comparisonMedicineId);
    final sortedOffers =
        List<PharmacyOffer>.from(state.offersForMedicine(selectedMedicine))
          ..sort((a, b) {
            if (a.inStock != b.inStock) return a.inStock ? -1 : 1;
            return a.price.compareTo(b.price);
          });

    final inStockOffers = sortedOffers.where((o) => o.inStock).toList();
    final bestPriceOffer = inStockOffers.isNotEmpty ? inStockOffers.first : null;
    PharmacyOffer? fastestOffer;
    if (inStockOffers.isNotEmpty) {
      final bySpeed = List<PharmacyOffer>.from(inStockOffers)
        ..sort((a, b) => a.deliveryMinutes.compareTo(b.deliveryMinutes));
      fastestOffer = bySpeed.first;
    }

    final focusedPharmacy = state.focusedPharmacyId != null
        ? state.pharmacyById(state.focusedPharmacyId!)
        : null;

    return SingleChildScrollView(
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
                    const Text(
                      'Compare Nearby Pharmacies',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: AppColors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Compare real-time prices, distance, ratings, stock availability, and delivery speed before selecting a pharmacy.',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Medicine Selector Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.outline),
                        boxShadow: AppColors.cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Center(
                                  child: MedicineArtwork(
                                    visualType: selectedMedicine.visualType,
                                    accentColor: selectedMedicine.accentColor,
                                    secondaryColor:
                                        selectedMedicine.secondaryAccentColor,
                                    size: 48,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Comparing prices for',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.accent,
                                      ),
                                    ),
                                    Text(
                                      '${selectedMedicine.name} (${selectedMedicine.strength})',
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primaryText,
                                      ),
                                    ),
                                    Text(
                                      '${selectedMedicine.brand} • ${selectedMedicine.genericName}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.secondaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(
                                width: isDesktop ? 250 : 165,
                                child: DropdownButtonFormField<String>(
                                  initialValue: selectedMedicine.id,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Switch Medicine',
                                    isDense: true,
                                  ),
                                  items: [
                                    for (final m in state.allMedicines)
                                      DropdownMenuItem(
                                        value: m.id,
                                        child: Text(
                                          m.name,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                  onChanged: (id) {
                                    if (id != null) {
                                      state.setComparisonMedicine(id);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          if (bestPriceOffer != null && fastestOffer != null) ...[
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                _HighlightSummaryBadge(
                                  icon: Icons.savings_rounded,
                                  color: AppColors.success,
                                  bg: AppColors.successContainer,
                                  label:
                                      'Lowest Price: ${state.pharmacyById(bestPriceOffer.pharmacyId).name} — ₹${bestPriceOffer.price.toStringAsFixed(0)} (${state.pharmacyById(bestPriceOffer.pharmacyId).distanceLabel})',
                                ),
                                _HighlightSummaryBadge(
                                  icon: Icons.bolt_rounded,
                                  color: AppColors.primary,
                                  bg: AppColors.secondary,
                                  label:
                                      'Fastest Delivery: ${state.pharmacyById(fastestOffer.pharmacyId).name} — ${fastestOffer.deliveryMinutes} min',
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Pharmacy Comparison Rows
                    for (final offer in sortedOffers) ...[
                      _ComparisonOfferCard(
                        medicine: selectedMedicine,
                        offer: offer,
                        isBestPrice: bestPriceOffer?.pharmacyId == offer.pharmacyId,
                        isFastest: fastestOffer?.pharmacyId == offer.pharmacyId,
                        isCartPharmacy:
                            state.selectedCartPharmacyId == offer.pharmacyId,
                      ),
                      const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 26),

                    // Browse Nearby Pharmacies Directory
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'All Verified Nearby Pharmacies',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryText,
                            ),
                          ),
                        ),
                        if (focusedPharmacy != null)
                          TextButton(
                            onPressed: () => state.setFocusedPharmacy(null),
                            child: const Text('Clear Selection'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final p in state.pharmacies)
                          ChoiceChip(
                            label: Text('${p.name} (${p.distanceLabel})'),
                            selected: state.focusedPharmacyId == p.id,
                            onSelected: (_) => state.setFocusedPharmacy(
                              state.focusedPharmacyId == p.id ? null : p.id,
                            ),
                          ),
                      ],
                    ),
                    if (focusedPharmacy != null) ...[
                      const SizedBox(height: 14),
                      _FocusedPharmacyInventory(
                        pharmacy: focusedPharmacy,
                        width: width,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const AppFooter(),
        ],
      ),
    );
  }
}

class _HighlightSummaryBadge extends StatelessWidget {
  const _HighlightSummaryBadge({
    required this.icon,
    required this.color,
    required this.bg,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final Color bg;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ComparisonOfferCard extends StatelessWidget {
  const _ComparisonOfferCard({
    required this.medicine,
    required this.offer,
    required this.isBestPrice,
    required this.isFastest,
    required this.isCartPharmacy,
  });

  final Medicine medicine;
  final PharmacyOffer offer;
  final bool isBestPrice;
  final bool isFastest;
  final bool isCartPharmacy;

  @override
  Widget build(BuildContext context) {
    final pharmacy = AppStateScope.of(context).pharmacyById(offer.pharmacyId);
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 720;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isCartPharmacy
            ? AppColors.secondary.withValues(alpha: 0.35)
            : AppColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isCartPharmacy ? AppColors.primary : AppColors.outline,
          width: isCartPharmacy ? 1.5 : 1,
        ),
        boxShadow: AppColors.cardShadow,
      ),
      child: isWide
          ? Row(
              children: [
                _pharmacyIcon(pharmacy),
                const SizedBox(width: 14),
                Expanded(flex: 3, child: _pharmacyInfo(pharmacy)),
                Expanded(flex: 2, child: _availabilityInfo(pharmacy)),
                const SizedBox(width: 12),
                _priceAndAction(context, pharmacy),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _pharmacyIcon(pharmacy),
                    const SizedBox(width: 12),
                    Expanded(child: _pharmacyInfo(pharmacy)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _availabilityInfo(pharmacy)),
                    _priceAndAction(context, pharmacy),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _pharmacyIcon(Pharmacy pharmacy) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: pharmacy.badgeColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        Icons.local_pharmacy_rounded,
        color: pharmacy.badgeColor,
        size: 26,
      ),
    );
  }

  Widget _pharmacyInfo(Pharmacy pharmacy) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              pharmacy.name,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryText,
              ),
            ),
            if (isBestPrice)
              _tag('Best Price', AppColors.successContainer, const Color(0xFF0A7456)),
            if (isFastest)
              _tag('Fastest', AppColors.secondary, AppColors.primary),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${pharmacy.distanceLabel} • ★ ${pharmacy.rating} (${pharmacy.reviewCount}) • ${pharmacy.openHours}',
          style: const TextStyle(
            fontSize: 12.5,
            color: AppColors.secondaryText,
          ),
        ),
      ],
    );
  }

  Widget _availabilityInfo(Pharmacy pharmacy) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          offer.inStock
              ? 'In Stock (${offer.stockCount} packs)'
              : 'Out of Stock',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: offer.inStock ? AppColors.success : AppColors.error,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'Est. delivery: ${offer.deliveryMinutes} min • Fee ₹${pharmacy.deliveryFee.round()}',
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.secondaryText,
          ),
        ),
      ],
    );
  }

  Widget _priceAndAction(BuildContext context, Pharmacy pharmacy) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '₹${offer.price.toStringAsFixed(0)}',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryText,
              ),
            ),
            if (offer.discountPercent > 0)
              Text(
                'Save ${offer.discountPercent}%',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.success,
                ),
              ),
          ],
        ),
        const SizedBox(width: 14),
        FilledButton(
          onPressed: offer.inStock
              ? () => handleAddToCartWithPrompt(
                    context,
                    medicine,
                    pharmacyId: pharmacy.id,
                  )
              : null,
          child: const Text('Select Pharmacy'),
        ),
      ],
    );
  }

  Widget _tag(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }
}

class _FocusedPharmacyInventory extends StatelessWidget {
  const _FocusedPharmacyInventory({
    required this.pharmacy,
    required this.width,
  });

  final Pharmacy pharmacy;
  final double width;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final stocked = state.allMedicines.where((m) {
      final offer = m.offerForPharmacy(pharmacy.id);
      return offer != null && offer.inStock;
    }).toList();

    final cols = width >= 1140
        ? 4
        : width >= 780
            ? 3
            : 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.secondary.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.outlineStrong),
          ),
          child: Row(
            children: [
              Icon(Icons.storefront_rounded, color: pharmacy.badgeColor, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${pharmacy.name} • ${pharmacy.tagline}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryText,
                      ),
                    ),
                    Text(
                      '${pharmacy.address} • Free delivery above ₹${pharmacy.freeDeliveryThreshold.round()}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: stocked.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: width < 640 ? 270 : 304,
          ),
          itemBuilder: (context, idx) => ProductCard(
            medicine: stocked[idx],
            compact: width < 640,
            specificPharmacyId: pharmacy.id,
          ),
        ),
      ],
    );
  }
}
