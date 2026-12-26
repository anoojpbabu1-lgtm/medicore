import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';

/// Renders the user-provided Medi Core MC logo with optional wordmark.
class MediLogo extends StatelessWidget {
  const MediLogo({
    super.key,
    this.size = 40,
    this.showWordmark = true,
    this.showSubtitle = false,
    this.stacked = false,
  });

  final double size;
  final bool showWordmark;
  final bool showSubtitle;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppColors.softShadow,
      ),
      child: Image.asset(
        'assets/images/medi_core_logo.png',
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return Center(
            child: Text(
              'MC',
              style: TextStyle(
                fontSize: size * 0.36,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          );
        },
      ),
    );

    if (!showWordmark) return badge;

    final titleWidget = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          stacked ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Text(
          'Medi Core',
          style: TextStyle(
            fontSize: stacked ? 20 : 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: AppColors.primary,
          ),
        ),
        if (showSubtitle)
          const Text(
            'Your Health, Delivered.',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.secondaryText,
            ),
          ),
      ],
    );

    if (stacked) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          badge,
          const SizedBox(height: 10),
          titleWidget,
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        badge,
        const SizedBox(width: 10),
        titleWidget,
      ],
    );
  }
}
