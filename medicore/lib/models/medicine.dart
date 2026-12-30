import 'package:material_ui/material_ui.dart';

/// Packaging visual styles rendered by [MedicineArtwork].
enum MedicineVisualType {
  tabletBox,
  capsuleBlister,
  vitaminBottle,
  inhaler,
  syrupBottle,
  creamTube,
  firstAidKit,
  testStrips,
  antisepticBottle,
}

/// Price and inventory offer for a medicine at a specific pharmacy.
class PharmacyOffer {
  const PharmacyOffer({
    required this.pharmacyId,
    required this.price,
    required this.mrp,
    required this.inStock,
    required this.stockCount,
    required this.deliveryMinutes,
  });

  final String pharmacyId;
  final double price;
  final double mrp;
  final bool inStock;
  final int stockCount;
  final int deliveryMinutes;

  int get discountPercent {
    if (mrp <= price || mrp <= 0) return 0;
    return (((mrp - price) / mrp) * 100).round();
  }
}

/// Customer-facing medicine catalog model.
class Medicine {
  const Medicine({
    required this.id,
    required this.name,
    required this.brand,
    required this.manufacturer,
    required this.genericName,
    required this.strength,
    required this.packSize,
    required this.categoryId,
    required this.description,
    required this.typicalDosage,
    required this.activeIngredient,
    required this.prescriptionRequired,
    required this.rating,
    required this.reviewCount,
    required this.popularityScore,
    required this.isPopular,
    required this.isFeatured,
    required this.visualType,
    required this.accentColor,
    required this.secondaryAccentColor,
    required this.offers,
  });

  final String id;
  final String name;
  final String brand;
  final String manufacturer;
  final String genericName;
  final String strength;
  final String packSize;
  final String categoryId;
  final String description;
  final String typicalDosage;
  final String activeIngredient;
  final bool prescriptionRequired;
  final double rating;
  final int reviewCount;
  final int popularityScore;
  final bool isPopular;
  final bool isFeatured;
  final MedicineVisualType visualType;
  final Color accentColor;
  final Color secondaryAccentColor;
  final List<PharmacyOffer> offers;

  List<PharmacyOffer> get inStockOffers =>
      offers.where((o) => o.inStock).toList();

  PharmacyOffer get bestOffer {
    final active = inStockOffers;
    final pool = active.isNotEmpty ? active : offers;
    final sorted = List<PharmacyOffer>.from(pool)
      ..sort((a, b) => a.price.compareTo(b.price));
    return sorted.first;
  }

  static const Set<String> _sampleIds = {
    'careplus',
    'abc_medicals',
    'medilife',
    'city_pharmacy',
    'apollo',
    'healthcare_med',
  };

  PharmacyOffer? offerForPharmacy(String pharmacyId) {
    for (final offer in offers) {
      if (offer.pharmacyId == pharmacyId) return offer;
    }
    // Live Firebase-registered pharmacies (UIDs) use the catalog's standard offer.
    if (pharmacyId.isNotEmpty &&
        !_sampleIds.contains(pharmacyId) &&
        offers.isNotEmpty) {
      return bestOffer;
    }
    return null;
  }

  double get lowestPrice => bestOffer.price;
  int get availablePharmacyCount => inStockOffers.length;
  bool get hasAnyStock => inStockOffers.isNotEmpty;
}
