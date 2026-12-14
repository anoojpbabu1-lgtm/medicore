import 'package:flutter/material.dart';
import '../core/app_colors.dart';

class StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final Color background;

  const StatusChip({
    super.key,
    required this.label,
    required this.color,
    required this.background,
  });

  // Ready-made styles: StatusChip.success('In Stock')
  factory StatusChip.success(String label) =>
      StatusChip(label: label, color: AppColors.success, background: const Color(0xFFEAF6EE));
  factory StatusChip.warning(String label) =>
      StatusChip(label: label, color: const Color(0xFFB36B00), background: const Color(0xFFFEF6E4));
  factory StatusChip.info(String label) =>
      StatusChip(label: label, color: AppColors.primary, background: AppColors.secondary);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}
