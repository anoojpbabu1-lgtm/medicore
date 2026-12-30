import 'package:material_ui/material_ui.dart';
import '../../core/app_colors.dart';
import 'medi_card.dart';

/// Compact KPI stat tile used on Pharmacy and Delivery dashboards.
class StatTile extends StatelessWidget {
  final String label;
  final String value;
  final String subtitle;
  final Color? valueColor;
  final Color? subtitleColor;
  final VoidCallback? onTap;

  const StatTile({
    super.key,
    required this.label,
    required this.value,
    required this.subtitle,
    this.valueColor,
    this.subtitleColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MediCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.secondaryText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: valueColor ?? AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight:
                  subtitleColor != null ? FontWeight.w600 : FontWeight.w400,
              color: subtitleColor ?? AppColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}
