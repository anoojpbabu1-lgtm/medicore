import 'package:material_ui/material_ui.dart';
import '../data/sample_pharmacies.dart';
import '../models/medicine.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import 'cart_helper.dart';
import 'medicine_artwork.dart';

/// Medicine e-commerce product card matching the Medi Core UI design.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.medicine,
    this.compact = false,
    this.specificPharmacyId,
  });

  final Medicine medicine;
  final bool compact;
  final String? specificPharmacyId;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final offer = specificPharmacyId != null
        ? (medicine.offerForPharmacy(specificPharmacyId!) ?? medicine.bestOffer)
        : medicine.bestOffer;
    final pharmacy = pharmacyById(offer.pharmacyId);
    final isSaved = state.isWishlisted(medicine.id);

    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: () => state.openMedicineDetails(medicine.id),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: EdgeInsets.all(compact ? 11 : 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.outline),
            boxShadow: AppColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Artwork box with Rx badge and wishlist icon
              Container(
                height: compact ? 92 : 112,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: MedicineArtwork(
                        visualType: medicine.visualType,
                        accentColor: medicine.accentColor,
                        secondaryColor: medicine.secondaryAccentColor,
                        size: compact ? 74 : 88,
                      ),
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: medicine.prescriptionRequired
                              ? AppColors.errorContainer
                              : AppColors.successContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          medicine.prescriptionRequired ? 'Rx' : 'OTC',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: medicine.prescriptionRequired
                                ? AppColors.error
                                : const Color(0xFF0B7B5A),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: isSaved ? 'Remove from wishlist' : 'Save to wishlist',
                        onPressed: () => state.toggleWishlist(medicine.id),
                        icon: Icon(
                          isSaved
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 18,
                          color: isSaved
                              ? AppColors.error
                              : AppColors.secondaryText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                medicine.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: compact ? 13.5 : 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryText,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${medicine.strength} • ${medicine.packSize}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.secondaryText,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(
                    Icons.storefront_rounded,
                    size: 13,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${medicine.availablePharmacyCount} pharmacies • ${pharmacy.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '₹${offer.price.toStringAsFixed(0)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryText,
                          ),
                        ),
                        if (offer.discountPercent > 0)
                          Text(
                            'MRP ₹${offer.mrp.toStringAsFixed(0)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              decoration: TextDecoration.lineThrough,
                              color: AppColors.secondaryText,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (!compact) ...[
                    IconButton(
                      tooltip: 'Compare pharmacy prices',
                      onPressed: () =>
                          state.openPharmacyComparison(medicineId: medicine.id),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.secondary,
                        foregroundColor: AppColors.primary,
                        minimumSize: const Size(34, 34),
                        padding: EdgeInsets.zero,
                      ),
                      icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                    ),
                    const SizedBox(width: 6),
                  ],
                  FilledButton(
                    onPressed: offer.inStock
                        ? () => handleAddToCartWithPrompt(
                              context,
                              medicine,
                              pharmacyId: offer.pharmacyId,
                            )
                        : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 11 : 13,
                        vertical: 8,
                      ),
                      minimumSize: const Size(0, 34),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      compact ? '+ Add' : 'Add',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
