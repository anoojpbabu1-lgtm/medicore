import 'package:material_ui/material_ui.dart';

/// Medicine category metadata shown on Home and Search filters.
class MedicineCategory {
  const MedicineCategory({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.tintColor,
    required this.iconColor,
    required this.itemCount,
  });

  final String id;
  final String name;
  final String subtitle;
  final IconData icon;
  final Color tintColor;
  final Color iconColor;
  final int itemCount;
}
