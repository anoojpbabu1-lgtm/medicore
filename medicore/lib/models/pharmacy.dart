import 'package:material_ui/material_ui.dart';

/// Verified local pharmacy partner.
class Pharmacy {
  const Pharmacy({
    required this.id,
    required this.name,
    required this.address,
    required this.distanceKm,
    required this.rating,
    required this.reviewCount,
    required this.deliveryMinutesMin,
    required this.deliveryMinutesMax,
    required this.deliveryFee,
    required this.freeDeliveryThreshold,
    required this.isOpen,
    required this.openHours,
    required this.verified,
    required this.phone,
    required this.badgeColor,
    required this.tagline,
  });

  final String id;
  final String name;
  final String address;
  final double distanceKm;
  final double rating;
  final int reviewCount;
  final int deliveryMinutesMin;
  final int deliveryMinutesMax;
  final double deliveryFee;
  final double freeDeliveryThreshold;
  final bool isOpen;
  final String openHours;
  final bool verified;
  final String phone;
  final Color badgeColor;
  final String tagline;

  String get deliveryEstimateLabel => '$deliveryMinutesMin-$deliveryMinutesMax min';
  String get distanceLabel => '${distanceKm.toStringAsFixed(1)} km';
}
