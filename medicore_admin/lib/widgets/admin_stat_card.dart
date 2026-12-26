import 'package:flutter/material.dart';
import '../core/app_colors.dart';

/// KPI statistic card matching the white & soft-lavender cards in the reference.
class AdminStatCard extends StatelessWidget {
  final String label;
  final String value;
  final String? delta;
  final bool positiveDelta;
  final IconData? icon;
  final bool tinted;
  final VoidCallback? onTap;

  const AdminStatCard({
    super.key,
    required this.label,
    required this.value,
    this.delta,
    this.positiveDelta = true,
    this.icon,
    this.tinted = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: tinted ? AppColors.secondary : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: tinted
              ? AppColors.primary.withValues(alpha: 0.14)
              : AppColors.outlineVariant,
        ),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowColor,
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: tinted ? AppColors.primary : AppColors.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (icon != null)
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: tinted
                              ? Colors.white.withValues(alpha: 0.8)
                              : AppColors.secondary,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(icon, size: 16, color: AppColors.primary),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: tinted ? AppColors.primary : AppColors.textDark,
                    letterSpacing: -0.4,
                  ),
                ),
                if (delta != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    delta!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: positiveDelta
                          ? AppColors.success
                          : AppColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
