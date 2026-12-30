import 'dart:convert';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import '../models/order.dart';
import '../theme/app_colors.dart';

/// Interactive OpenStreetMap live delivery tracking card for customers.
class LiveDeliveryMapCard extends StatefulWidget {
  const LiveDeliveryMapCard({super.key, required this.order});

  final CustomerOrder order;

  @override
  State<LiveDeliveryMapCard> createState() => _LiveDeliveryMapCardState();
}

class _LiveDeliveryMapCardState extends State<LiveDeliveryMapCard> {
  final MapController _mapController = MapController();
  LatLng _pharmacyPoint = const LatLng(11.2588, 75.7804);
  LatLng _customerPoint = const LatLng(11.2750, 75.7740);
  List<LatLng> _routePoints = const [];
  bool _loadingRoute = true;

  @override
  void initState() {
    super.initState();
    _resolvePoints();
  }

  @override
  void didUpdateWidget(covariant LiveDeliveryMapCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.id != widget.order.id ||
        oldWidget.order.deliveryAddress != widget.order.deliveryAddress ||
        oldWidget.order.pharmacyAddress != widget.order.pharmacyAddress) {
      _resolvePoints();
    } else if (oldWidget.order.deliveryPartnerLat !=
            widget.order.deliveryPartnerLat ||
        oldWidget.order.deliveryPartnerLng !=
            widget.order.deliveryPartnerLng) {
      _fitCamera();
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<LatLng?> _geocode(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return null;
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': trimmed,
        'format': 'json',
        'limit': '1',
      });
      final res = await http.get(uri, headers: {
        'User-Agent': 'MediCoreCustomerApp/1.0',
      }).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final list = jsonDecode(res.body) as List<dynamic>;
        if (list.isNotEmpty) {
          final first = list.first as Map<String, dynamic>;
          final lat = double.tryParse('${first['lat']}');
          final lon = double.tryParse('${first['lon']}');
          if (lat != null && lon != null) return LatLng(lat, lon);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _resolvePoints() async {
    final pQuery = widget.order.pharmacyAddress.trim().isNotEmpty
        ? widget.order.pharmacyAddress
        : widget.order.pharmacyName;
    final cQuery = widget.order.deliveryAddress;
    final results = await Future.wait([_geocode(pQuery), _geocode(cQuery)]);
    if (!mounted) return;
    final p = results[0] ?? _pharmacyPoint;
    final c = results[1] ?? LatLng(p.latitude + 0.015, p.longitude - 0.008);
    List<LatLng> poly = [p, c];
    try {
      final uri = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/${p.longitude},${p.latitude};${c.longitude},${c.latitude}?overview=full&geometries=geojson',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final routes = (data['routes'] as List<dynamic>?) ?? const [];
        if (routes.isNotEmpty) {
          final coords =
              ((routes.first as Map<String, dynamic>)['geometry']
                  as Map<String, dynamic>)['coordinates'] as List<dynamic>;
          poly = coords.map((pt) {
            final pair = pt as List<dynamic>;
            return LatLng(
              (pair[1] as num).toDouble(),
              (pair[0] as num).toDouble(),
            );
          }).toList();
        }
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _pharmacyPoint = p;
      _customerPoint = c;
      _routePoints = poly;
      _loadingRoute = false;
    });
    _fitCamera();
  }

  LatLng _partnerPoint() {
    final lat = widget.order.deliveryPartnerLat;
    final lng = widget.order.deliveryPartnerLng;
    if (lat != null && lng != null) {
      return LatLng(lat, lng);
    }
    final poly =
        _routePoints.isNotEmpty ? _routePoints : [_pharmacyPoint, _customerPoint];
    return switch (widget.order.currentStage) {
      OrderStage.placed ||
      OrderStage.confirmed ||
      OrderStage.preparing =>
        poly.first,
      OrderStage.outForDelivery => poly[poly.length ~/ 2],
      OrderStage.delivered => poly.last,
    };
  }

  void _fitCamera() {
    final pts = [_pharmacyPoint, _customerPoint, _partnerPoint()];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(pts),
            padding: const EdgeInsets.all(42),
          ),
        );
      } catch (_) {}
    });
  }

  @override
  Widget build(BuildContext context) {
    final partnerPos = _partnerPoint();
    final hasLiveGps = widget.order.deliveryPartnerLat != null &&
        widget.order.deliveryPartnerLng != null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.map_rounded,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Live Delivery Map',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryText,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: hasLiveGps
                      ? AppColors.successContainer
                      : AppColors.secondary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  hasLiveGps
                      ? 'Live GPS'
                      : (_loadingRoute
                          ? 'Locating...'
                          : widget.order.currentStage.title),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: hasLiveGps
                        ? const Color(0xFF0A7456)
                        : AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 240,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: partnerPos,
                  initialZoom: 13.5,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.medicore',
                  ),
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: _routePoints.isNotEmpty
                            ? _routePoints
                            : [_pharmacyPoint, _customerPoint],
                        strokeWidth: 4,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _pharmacyPoint,
                        width: 36,
                        height: 36,
                        child: _CustomerMapPin(
                          icon: Icons.local_pharmacy_rounded,
                          color: AppColors.primary,
                          tooltip: widget.order.pharmacyName,
                        ),
                      ),
                      Marker(
                        point: _customerPoint,
                        width: 36,
                        height: 36,
                        child: _CustomerMapPin(
                          icon: Icons.home_rounded,
                          color: AppColors.error,
                          tooltip: widget.order.deliveryAddress,
                        ),
                      ),
                      Marker(
                        point: partnerPos,
                        width: 40,
                        height: 40,
                        child: _CustomerMapPin(
                          icon: Icons.delivery_dining_rounded,
                          color: AppColors.success,
                          tooltip:
                              'Delivery Partner: ${widget.order.deliveryPartnerName}',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: const [
              _LegendDot(color: AppColors.primary, label: 'Pharmacy'),
              _LegendDot(color: AppColors.success, label: 'Delivery Partner'),
              _LegendDot(color: AppColors.error, label: 'Your Location'),
            ],
          ),
        ],
      ),
    );
  }
}

class _CustomerMapPin extends StatelessWidget {
  const _CustomerMapPin({
    required this.icon,
    required this.color,
    required this.tooltip,
  });

  final IconData icon;
  final Color color;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.secondaryText,
          ),
        ),
      ],
    );
  }
}
