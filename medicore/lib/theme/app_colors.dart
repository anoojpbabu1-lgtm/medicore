import 'package:material_ui/material_ui.dart';

/// Core Medi Core color palette and shadow tokens.
abstract final class AppColors {
  static const Color primary = Color(0xFF4B1B91);
  static const Color primaryDark = Color(0xFF36116D);
  static const Color secondary = Color(0xFFEEE9FF);
  static const Color accent = Color(0xFF8955F6);

  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFF8F7FC);
  static const Color surfaceContainer = Color(0xFFF2EEFC);
  static const Color surfaceContainerHigh = Color(0xFFE9E2FB);
  static const Color surfaceContainerLow = Color(0xFFFAF9FE);

  static const Color primaryText = Color(0xFF201A2B);
  static const Color secondaryText = Color(0xFF777184);

  static const Color outline = Color(0xFFE5E0F2);
  static const Color outlineStrong = Color(0xFFCBBFE3);

  static const Color success = Color(0xFF16B889);
  static const Color successContainer = Color(0xFFE6F8F2);

  static const Color warning = Color(0xFFF2A20B);
  static const Color warningContainer = Color(0xFFFEF4E1);

  static const Color error = Color(0xFFEF4260);
  static const Color errorContainer = Color(0xFFFDECEF);

  static const Color info = Color(0xFF2BA8EA);
  static const Color infoContainer = Color(0xFFE8F6FE);

  static List<BoxShadow> get softShadow => const [
    BoxShadow(
      color: Color(0x0D4B1B91),
      blurRadius: 18,
      offset: Offset(0, 6),
    ),
  ];

  static List<BoxShadow> get cardShadow => const [
    BoxShadow(
      color: Color(0x0A201A2B),
      blurRadius: 12,
      offset: Offset(0, 4),
    ),
  ];
}

/// Responsive layout breakpoints shared across Medi Core screens.
abstract final class AppBreakpoints {
  static const double mobile = 640;
  static const double tablet = 900;
  static const double desktop = 1160;
  static const double maxContentWidth = 1280;

  static bool isMobile(double width) => width < mobile;
  static bool isCompact(double width) => width < tablet;
  static bool isDesktop(double width) => width >= tablet;
}
