import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/app_colors.dart';
import '../../../shared/widgets/medi_card.dart';
import '../models/delivery_models.dart';
import '../services/delivery_service.dart';

class RouteNavigationScreen extends StatefulWidget {
  final DeliveryOrderRecord order;
  final DeliveryPartnerProfile profile;

  const RouteNavigationScreen({
    super.key,
    required this.order,
    required this.profile,
  });

  @override
  State<RouteNavigationScreen> createState() => _RouteNavigationScreenState();
}

class _RouteNavigationScreenState extends State<RouteNavigationScreen> {
  Position? _currentPosition;
  String _locationStatus = 'Tap refresh to sync GPS';
  bool _navActive = false;

  @override
  void initState() {
    super.initState();
    if (widget.profile.isOnline || widget.order.isActiveDelivery) {
      _syncLocation();
    }
  }

  Future<void> _syncLocation() async {
    if (!widget.profile.isOnline && !widget.order.isActiveDelivery) {
      setState(() => _locationStatus = 'Location paused while offline');
      return;
    }
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() => _locationStatus = 'Location permission not granted');
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      await DeliveryService.instance.updatePartnerLocation(
        uid: widget.profile.uid,
        latitude: pos.latitude,
        longitude: pos.longitude,
      );
      if (!mounted) return;
      setState(() {
        _currentPosition = pos;
        _locationStatus =
            'Live GPS: ${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _locationStatus = 'Using estimated route');
    }
  }

  Future<void> _openInGoogleMaps() async {
    final destination = Uri.encodeComponent(
      widget.order.deliveryAddress.isNotEmpty
          ? widget.order.deliveryAddress
          : widget.order.pharmacyName,
    );
    final url = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$destination&travelmode=driving',
    );
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _callPhone(String phone) async {
    if (phone.trim().isEmpty) return;
    final uri = Uri(scheme: 'tel', path: phone.trim());
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final destAddress = widget.order.deliveryAddress.isNotEmpty
        ? widget.order.deliveryAddress
        : 'Customer Delivery Location';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Route Navigation',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            Text(
              '${widget.order.etaLabel} · ${widget.order.distanceKm.toStringAsFixed(1)} km remaining',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.secondaryText,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _syncLocation,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          // Route Map Canvas
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.lightPurple.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Stack(
                children: [
                  CustomPaint(
                    size: Size.infinite,
                    painter: _RouteMapPainter(),
                  ),
                  Positioned(
                    top: 16,
                    left: 16,
                    right: 16,
                    child: MediCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      child: Row(
                        children: [
                          const Icon(Icons.my_location_rounded,
                              size: 16, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _currentPosition != null
                                  ? _locationStatus
                                  : 'Pharmacy (${widget.order.pharmacyName}) → Customer Drop',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 14,
                    left: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.turn_right_rounded,
                              color: AppColors.white, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _navActive
                                  ? 'Navigating toward $destAddress'
                                  : 'Head toward ${widget.order.pharmacyName} then $destAddress',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Destination & Call Controls
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MediCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Destination Address',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.secondaryText,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  destAddress,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            widget.order.etaLabel,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _callPhone(widget.order.pharmacyPhone),
                              icon: const Icon(Icons.call_outlined, size: 16),
                              label: const Text('Call Pharmacy'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _callPhone(widget.order.customerPhone),
                              icon: const Icon(Icons.call_outlined, size: 16),
                              label: const Text('Call Customer'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () {
                    setState(() => _navActive = true);
                    _syncLocation();
                  },
                  child: Text(
                    _navActive ? 'Navigation Active' : 'Start Navigation',
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _openInGoogleMaps,
                  child: const Text('Open Directions in Google Maps'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;

    for (var x = 0.0; x < size.width; x += 36) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = 0.0; y < size.height; y += 36) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final p1 = Offset(size.width * 0.25, size.height * 0.65);
    final p2 = Offset(size.width * 0.52, size.height * 0.48);
    final p3 = Offset(size.width * 0.72, size.height * 0.28);

    final routePaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(p1.dx, p1.dy)
      ..quadraticBezierTo(p2.dx - 20, p2.dy + 20, p2.dx, p2.dy)
      ..lineTo(p3.dx, p3.dy);
    canvas.drawPath(path, routePaint);

    final dotPaint = Paint()..color = AppColors.primary;
    canvas.drawCircle(p1, 7, dotPaint);
    canvas.drawCircle(p2, 8, Paint()..color = AppColors.success);
    canvas.drawCircle(p3, 8, Paint()..color = AppColors.error);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
