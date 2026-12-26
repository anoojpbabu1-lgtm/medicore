import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/medicine.dart';
import '../theme/app_colors.dart';

/// Custom crisp vector artwork for each medicine packaging style.
/// Avoids broken external URLs and scales cleanly across cards and detail views.
class MedicineArtwork extends StatelessWidget {
  const MedicineArtwork({
    super.key,
    required this.visualType,
    required this.accentColor,
    required this.secondaryColor,
    this.label = '',
    this.size = 96,
  });

  final MedicineVisualType visualType;
  final Color accentColor;
  final Color secondaryColor;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MedicineArtworkPainter(
          visualType: visualType,
          accentColor: accentColor,
          secondaryColor: secondaryColor,
          label: label,
        ),
      ),
    );
  }
}

class _MedicineArtworkPainter extends CustomPainter {
  const _MedicineArtworkPainter({
    required this.visualType,
    required this.accentColor,
    required this.secondaryColor,
    required this.label,
  });

  final MedicineVisualType visualType;
  final Color accentColor;
  final Color secondaryColor;
  final String label;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    // Soft ground shadow oval
    final shadowPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.10)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s * 0.5, s * 0.87),
        width: s * 0.68,
        height: s * 0.12,
      ),
      shadowPaint,
    );

    switch (visualType) {
      case MedicineVisualType.tabletBox:
        _paintTabletBox(canvas, s);
      case MedicineVisualType.capsuleBlister:
        _paintCapsuleBlister(canvas, s);
      case MedicineVisualType.vitaminBottle:
        _paintVitaminBottle(canvas, s);
      case MedicineVisualType.inhaler:
        _paintInhaler(canvas, s);
      case MedicineVisualType.syrupBottle:
        _paintSyrupBottle(canvas, s);
      case MedicineVisualType.creamTube:
        _paintCreamTube(canvas, s);
      case MedicineVisualType.firstAidKit:
        _paintFirstAidKit(canvas, s);
      case MedicineVisualType.testStrips:
        _paintTestStrips(canvas, s);
      case MedicineVisualType.antisepticBottle:
        _paintAntisepticBottle(canvas, s);
    }
  }

  void _paintTabletBox(Canvas canvas, double s) {
    // Carton box
    final boxRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.14, s * 0.22, s * 0.50, s * 0.56),
      Radius.circular(s * 0.06),
    );
    canvas.drawRRect(boxRect, Paint()..color = Colors.white);
    canvas.drawRRect(
      boxRect,
      Paint()
        ..color = AppColors.outlineStrong
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    // Top color stripe on box
    final bandRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(s * 0.14, s * 0.22, s * 0.50, s * 0.16),
      topLeft: Radius.circular(s * 0.06),
      topRight: Radius.circular(s * 0.06),
    );
    canvas.drawRRect(bandRect, Paint()..color = accentColor);

    // Side edge for 3D depth
    final sidePath = Path()
      ..moveTo(s * 0.64, s * 0.24)
      ..lineTo(s * 0.72, s * 0.19)
      ..lineTo(s * 0.72, s * 0.72)
      ..lineTo(s * 0.64, s * 0.77)
      ..close();
    canvas.drawPath(
      sidePath,
      Paint()..color = accentColor.withValues(alpha: 0.16),
    );

    // Pill lines on box
    final linePaint = Paint()
      ..color = AppColors.outlineStrong
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s * 0.03;
    canvas.drawLine(
      Offset(s * 0.22, s * 0.48),
      Offset(s * 0.52, s * 0.48),
      linePaint,
    );
    canvas.drawLine(
      Offset(s * 0.22, s * 0.58),
      Offset(s * 0.44, s * 0.58),
      linePaint,
    );

    // Silver blister card tilted on right
    canvas.save();
    canvas.translate(s * 0.68, s * 0.58);
    canvas.rotate(0.22);
    final blister = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: s * 0.34, height: s * 0.46),
      Radius.circular(s * 0.06),
    );
    canvas.drawRRect(blister, Paint()..color = const Color(0xFFE7ECF5));
    canvas.drawRRect(
      blister,
      Paint()
        ..color = const Color(0xFFBFC8DC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    for (var row = -1; row <= 1; row++) {
      for (var col = -1; col <= 1; col += 2) {
        final cx = col * s * 0.07;
        final cy = row * s * 0.12;
        canvas.drawCircle(
          Offset(cx, cy),
          s * 0.045,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          Offset(cx, cy),
          s * 0.035,
          Paint()..color = secondaryColor.withValues(alpha: 0.75),
        );
      }
    }
    canvas.restore();
  }

  void _paintCapsuleBlister(Canvas canvas, double s) {
    // Carton background
    final box = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.14, s * 0.18, s * 0.52, s * 0.60),
      Radius.circular(s * 0.07),
    );
    canvas.drawRRect(box, Paint()..color = Colors.white);
    canvas.drawRRect(
      box,
      Paint()
        ..color = accentColor.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(s * 0.14, s * 0.18, s * 0.14, s * 0.60),
        topLeft: Radius.circular(s * 0.07),
        bottomLeft: Radius.circular(s * 0.07),
      ),
      Paint()..color = accentColor,
    );
    // Cross mark on box
    _drawCross(canvas, Offset(s * 0.45, s * 0.36), s * 0.12, secondaryColor);

    // Blister pack overlay
    final foil = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.42, s * 0.36, s * 0.44, s * 0.46),
      Radius.circular(s * 0.07),
    );
    canvas.drawRRect(foil, Paint()..color = const Color(0xFFF3F0FC));
    canvas.drawRRect(
      foil,
      Paint()
        ..color = AppColors.outlineStrong
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    for (var r = 0; r < 2; r++) {
      for (var c = 0; c < 2; c++) {
        final cx = s * (0.54 + c * 0.19);
        final cy = s * (0.49 + r * 0.18);
        _drawCapsule(canvas, Offset(cx, cy), s * 0.12, accentColor, secondaryColor);
      }
    }
  }

  void _paintVitaminBottle(Canvas canvas, double s) {
    // Ribbed cap
    final cap = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.33, s * 0.14, s * 0.34, s * 0.13),
      Radius.circular(s * 0.04),
    );
    canvas.drawRRect(cap, Paint()..color = accentColor);

    // Neck
    canvas.drawRect(
      Rect.fromLTWH(s * 0.37, s * 0.27, s * 0.26, s * 0.06),
      Paint()..color = accentColor.withValues(alpha: 0.75),
    );

    // Bottle body
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.25, s * 0.31, s * 0.50, s * 0.52),
      Radius.circular(s * 0.11),
    );
    canvas.drawRRect(
      body,
      Paint()..color = accentColor.withValues(alpha: 0.90),
    );
    // Gloss highlight
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.30, s * 0.35, s * 0.07, s * 0.42),
        Radius.circular(s * 0.04),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.20),
    );

    // Front label
    final labelRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.28, s * 0.43, s * 0.44, s * 0.28),
      Radius.circular(s * 0.05),
    );
    canvas.drawRRect(labelRect, Paint()..color = Colors.white);
    canvas.drawCircle(
      Offset(s * 0.50, s * 0.55),
      s * 0.085,
      Paint()..color = secondaryColor.withValues(alpha: 0.22),
    );
    canvas.drawCircle(
      Offset(s * 0.50, s * 0.55),
      s * 0.048,
      Paint()..color = secondaryColor,
    );
  }

  void _paintInhaler(Canvas canvas, double s) {
    // Canister top
    final canister = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.34, s * 0.12, s * 0.22, s * 0.28),
      Radius.circular(s * 0.05),
    );
    canvas.drawRRect(canister, Paint()..color = const Color(0xFFDCE4F2));
    canvas.drawRRect(
      canister,
      Paint()
        ..color = const Color(0xFFAAB8D0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // L-shaped inhaler actuator body
    final bodyPath = Path()
      ..moveTo(s * 0.30, s * 0.32)
      ..lineTo(s * 0.60, s * 0.32)
      ..lineTo(s * 0.60, s * 0.56)
      ..lineTo(s * 0.78, s * 0.56)
      ..quadraticBezierTo(s * 0.84, s * 0.56, s * 0.84, s * 0.64)
      ..lineTo(s * 0.84, s * 0.76)
      ..quadraticBezierTo(s * 0.84, s * 0.82, s * 0.76, s * 0.82)
      ..lineTo(s * 0.38, s * 0.82)
      ..quadraticBezierTo(s * 0.30, s * 0.82, s * 0.30, s * 0.72)
      ..close();
    canvas.drawPath(bodyPath, Paint()..color = accentColor);

    // White mouthpiece cap accent
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.70, s * 0.58, s * 0.12, s * 0.22),
        Radius.circular(s * 0.03),
      ),
      Paint()..color = secondaryColor,
    );
    // Label pill on inhaler
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.37, s * 0.42, s * 0.16, s * 0.24),
        Radius.circular(s * 0.04),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.9),
    );
  }

  void _paintSyrupBottle(Canvas canvas, double s) {
    // Cap
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.39, s * 0.14, s * 0.22, s * 0.11),
        Radius.circular(s * 0.03),
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.39, s * 0.14, s * 0.22, s * 0.11),
        Radius.circular(s * 0.03),
      ),
      Paint()
        ..color = AppColors.outlineStrong
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    // Bottle shoulder & body
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.30, s * 0.27, s * 0.40, s * 0.56),
      Radius.circular(s * 0.10),
    );
    canvas.drawRRect(body, Paint()..color = accentColor);
    // Label
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.31, s * 0.41, s * 0.38, s * 0.29),
        Radius.circular(s * 0.04),
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.35, s * 0.47, s * 0.30, s * 0.06),
        Radius.circular(s * 0.03),
      ),
      Paint()..color = secondaryColor,
    );
    // Measuring cup next to bottle
    final cup = Path()
      ..moveTo(s * 0.72, s * 0.63)
      ..lineTo(s * 0.85, s * 0.63)
      ..lineTo(s * 0.82, s * 0.83)
      ..lineTo(s * 0.75, s * 0.83)
      ..close();
    canvas.drawPath(cup, Paint()..color = Colors.white.withValues(alpha: 0.9));
    canvas.drawPath(
      cup,
      Paint()
        ..color = AppColors.outlineStrong
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  void _paintCreamTube(Canvas canvas, double s) {
    canvas.save();
    canvas.translate(s * 0.50, s * 0.52);
    canvas.rotate(-0.45);
    // Tube body
    final tube = Path()
      ..moveTo(-s * 0.34, -s * 0.13)
      ..lineTo(s * 0.18, -s * 0.10)
      ..lineTo(s * 0.18, s * 0.10)
      ..lineTo(-s * 0.34, s * 0.13)
      ..close();
    canvas.drawPath(tube, Paint()..color = Colors.white);
    canvas.drawPath(
      tube,
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    // Accent stripe
    canvas.drawRect(
      Rect.fromLTWH(-s * 0.18, -s * 0.08, s * 0.24, s * 0.16),
      Paint()..color = accentColor,
    );
    // Cap
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.18, -s * 0.07, s * 0.14, s * 0.14),
        Radius.circular(s * 0.03),
      ),
      Paint()..color = secondaryColor,
    );
    canvas.restore();
  }

  void _paintFirstAidKit(Canvas canvas, double s) {
    // Handle
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.38, s * 0.20, s * 0.24, s * 0.10),
        Radius.circular(s * 0.04),
      ),
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.04,
    );
    // Case body
    final kit = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.18, s * 0.28, s * 0.64, s * 0.50),
      Radius.circular(s * 0.09),
    );
    canvas.drawRRect(kit, Paint()..color = Colors.white);
    canvas.drawRRect(
      kit,
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    // Red/accent medical cross
    canvas.drawCircle(
      Offset(s * 0.50, s * 0.53),
      s * 0.15,
      Paint()..color = accentColor.withValues(alpha: 0.14),
    );
    _drawCross(canvas, Offset(s * 0.50, s * 0.53), s * 0.16, accentColor);
  }

  void _paintTestStrips(Canvas canvas, double s) {
    // Vial
    final vial = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.24, s * 0.28, s * 0.34, s * 0.52),
      Radius.circular(s * 0.06),
    );
    canvas.drawRRect(vial, Paint()..color = accentColor);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.22, s * 0.20, s * 0.38, s * 0.10),
        Radius.circular(s * 0.03),
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.26, s * 0.41, s * 0.30, s * 0.26),
        Radius.circular(s * 0.04),
      ),
      Paint()..color = Colors.white,
    );
    // Test strip beside vial
    final strip = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.65, s * 0.26, s * 0.12, s * 0.50),
      Radius.circular(s * 0.03),
    );
    canvas.drawRRect(strip, Paint()..color = Colors.white);
    canvas.drawRRect(
      strip,
      Paint()
        ..color = AppColors.outlineStrong
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawRect(
      Rect.fromLTWH(s * 0.66, s * 0.29, s * 0.10, s * 0.09),
      Paint()..color = secondaryColor,
    );
  }

  void _paintAntisepticBottle(Canvas canvas, double s) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.40, s * 0.14, s * 0.20, s * 0.10),
        Radius.circular(s * 0.03),
      ),
      Paint()..color = accentColor,
    );
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.27, s * 0.26, s * 0.46, s * 0.56),
      Radius.circular(s * 0.12),
    );
    canvas.drawRRect(
      body,
      Paint()..color = accentColor.withValues(alpha: 0.22),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    // Shield label
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.33, s * 0.39, s * 0.34, s * 0.30),
        Radius.circular(s * 0.06),
      ),
      Paint()..color = Colors.white,
    );
    _drawCross(canvas, Offset(s * 0.50, s * 0.54), s * 0.13, accentColor);
  }

  void _drawCapsule(
    Canvas canvas,
    Offset center,
    double length,
    Color leftColor,
    Color rightColor,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-math.pi / 4);
    final radius = length * 0.28;
    final leftRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(-length * 0.45, -radius, length * 0.45, radius * 2),
      topLeft: Radius.circular(radius),
      bottomLeft: Radius.circular(radius),
    );
    final rightRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(0, -radius, length * 0.45, radius * 2),
      topRight: Radius.circular(radius),
      bottomRight: Radius.circular(radius),
    );
    canvas.drawRRect(leftRect, Paint()..color = leftColor);
    canvas.drawRRect(rightRect, Paint()..color = rightColor);
    canvas.restore();
  }

  void _drawCross(Canvas canvas, Offset center, double size, Color color) {
    final thickness = size * 0.34;
    final paint = Paint()..color = color;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: size, height: thickness),
        Radius.circular(thickness * 0.3),
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: thickness, height: size),
        Radius.circular(thickness * 0.3),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _MedicineArtworkPainter oldDelegate) {
    return oldDelegate.visualType != visualType ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.secondaryColor != secondaryColor;
  }
}

/// Healthcare-themed hero showcase card for the responsive Hero section.
class HeroHealthcareVisual extends StatelessWidget {
  const HeroHealthcareVisual({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4B1B91), Color(0xFF703AD6)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.verified_rounded, color: Colors.white, size: 15),
                    SizedBox(width: 6),
                    Text(
                      'Licensed Pharmacies',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.success,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  '15-25 min ETA',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Center(
                    child: MedicineArtwork(
                      visualType: MedicineVisualType.capsuleBlister,
                      accentColor: AppColors.primary,
                      secondaryColor: AppColors.accent,
                      size: 64,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Live Price Comparison',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Paracetamol 500 mg',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryText,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _miniOfferChip('Health Care', '₹22', true),
                          _miniOfferChip('ABC Meds', '₹25', false),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Row(
            children: [
              Expanded(
                child: _HeroStatPill(
                  icon: Icons.local_pharmacy_rounded,
                  title: '6 Nearby',
                  subtitle: 'Verified Chemists',
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _HeroStatPill(
                  icon: Icons.document_scanner_rounded,
                  title: 'Instant Rx',
                  subtitle: 'Pharmacist Check',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static Widget _miniOfferChip(String name, String price, bool best) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: best ? AppColors.successContainer : AppColors.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$name • $price',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: best ? const Color(0xFF0A6E51) : AppColors.secondaryText,
        ),
      ),
    );
  }
}

class _HeroStatPill extends StatelessWidget {
  const _HeroStatPill({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 11,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
