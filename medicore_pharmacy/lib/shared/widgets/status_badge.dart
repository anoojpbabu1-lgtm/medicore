import 'package:material_ui/material_ui.dart';
import '../../core/app_colors.dart';

/// Pill status badge for orders, prescriptions, and partner status.
class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color background;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    required this.background,
    this.icon,
  });

  factory StatusBadge.purple(String label, {IconData? icon}) => StatusBadge(
        label: label,
        color: AppColors.primary,
        background: AppColors.lightPurple,
        icon: icon,
      );

  factory StatusBadge.success(String label, {IconData? icon}) => StatusBadge(
        label: label,
        color: AppColors.success,
        background: AppColors.successBg,
        icon: icon,
      );

  factory StatusBadge.warning(String label, {IconData? icon}) => StatusBadge(
        label: label,
        color: AppColors.warning,
        background: AppColors.warningBg,
        icon: icon,
      );

  factory StatusBadge.info(String label, {IconData? icon}) => StatusBadge(
        label: label,
        color: AppColors.info,
        background: AppColors.infoBg,
        icon: icon,
      );

  factory StatusBadge.error(String label, {IconData? icon}) => StatusBadge(
        label: label,
        color: AppColors.error,
        background: AppColors.errorBg,
        icon: icon,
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
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
