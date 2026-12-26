import 'package:flutter/material.dart';
import '../core/app_colors.dart';

class StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final Color background;
  final IconData? icon;
  final bool showDot;

  const StatusChip({
    super.key,
    required this.label,
    required this.color,
    required this.background,
    this.icon,
    this.showDot = false,
  });

  factory StatusChip.success(String label, {IconData? icon, bool showDot = false}) =>
      StatusChip(
        label: label,
        color: AppColors.success,
        background: AppColors.successBg,
        icon: icon,
        showDot: showDot,
      );

  factory StatusChip.warning(String label, {IconData? icon, bool showDot = false}) =>
      StatusChip(
        label: label,
        color: AppColors.warningText,
        background: AppColors.warningBg,
        icon: icon,
        showDot: showDot,
      );

  factory StatusChip.danger(String label, {IconData? icon, bool showDot = false}) =>
      StatusChip(
        label: label,
        color: AppColors.error,
        background: AppColors.errorBg,
        icon: icon,
        showDot: showDot,
      );

  factory StatusChip.info(String label, {IconData? icon, bool showDot = false}) =>
      StatusChip(
        label: label,
        color: AppColors.primary,
        background: AppColors.secondary,
        icon: icon,
        showDot: showDot,
      );

  factory StatusChip.blue(String label, {IconData? icon, bool showDot = false}) =>
      StatusChip(
        label: label,
        color: AppColors.info,
        background: AppColors.infoBg,
        icon: icon,
        showDot: showDot,
      );

  factory StatusChip.neutral(String label, {IconData? icon, bool showDot = false}) =>
      StatusChip(
        label: label,
        color: AppColors.textMuted,
        background: AppColors.surfaceLow,
        icon: icon,
        showDot: showDot,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ] else if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
