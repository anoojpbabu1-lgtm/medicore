import 'dart:async';
import 'dart:convert';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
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
  StreamSubscription<Position>? _posSub;
  final MapController _mapController = MapController();

  LatLng _pharmacyPoint = const LatLng(11.2588, 75.7804);
  LatLng _customerPoint = const LatLng(11.2750, 75.7740);
  List<LatLng> _routePoints = const [];

  @override
  void initState() {
    super.initState();
    _resolveRoutePoints();
    if (widget.profile.isOnline || widget.order.isActiveDelivery) {
      _syncLocation();
    }
  }

  @override
  void dispose() {
    _posSub?.cancel();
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
        'User-Agent': 'MediCoreApp/1.0',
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

  Future<void> _resolveRoutePoints() async {
    final pQuery = widget.order.pharmacyAddress.trim().isNotEmpty
        ? widget.order.pharmacyAddress
        : widget.order.pharmacyName;
    final cQuery = widget.order.deliveryAddress;
    final results = await Future.wait([_geocode(pQuery), _geocode(cQuery)]);
    if (!mounted) return;
    final p = results[0] ?? _pharmacyPoint;
    final c = results[1] ??
        LatLng(p.latitude + 0.015, p.longitude - 0.008);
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
          poly = coords
              .map((pt) {
                final pair = pt as List<dynamic>;
                return LatLng(
                  (pair[1] as num).toDouble(),
                  (pair[0] as num).toDouble(),
                );
              })
              .toList();
        }
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _pharmacyPoint = p;
      _customerPoint = c;
      _routePoints = poly;
    });
    _fitMap();
  }

  void _fitMap() {
    final pts = [
      _pharmacyPoint,
      _customerPoint,
      if (_currentPosition != null)
        LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
    ];
    if (pts.length >= 2) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        try {
          _mapController.fitCamera(
            CameraFit.bounds(
              bounds: LatLngBounds.fromPoints(pts),
              padding: const EdgeInsets.all(48),
            ),
          );
        } catch (_) {}
      });
    }
  }

  void _startLiveGpsStream() {
    _posSub?.cancel();
    _posSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 15,
      ),
    ).listen((pos) {
      DeliveryService.instance.updatePartnerLocation(
        uid: widget.profile.uid,
        latitude: pos.latitude,
        longitude: pos.longitude,
        orderId: widget.order.id,
      );
      if (!mounted) return;
      setState(() {
        _currentPosition = pos;
        _locationStatus =
            'Live GPS: ${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}';
      });
    }, onError: (_) {});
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
        orderId: widget.order.id,
      );
      if (!mounted) return;
      setState(() {
        _currentPosition = pos;
        _locationStatus =
            'Live GPS: ${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}';
      });
      _fitMap();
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
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: _pharmacyPoint,
                        initialZoom: 13.5,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.medicoreDelivery',
                        ),
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: _routePoints.isNotEmpty
                                  ? _routePoints
                                  : [_pharmacyPoint, _customerPoint],
                              strokeWidth: 4.5,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: _pharmacyPoint,
                              width: 40,
                              height: 40,
                              child: _MapPin(
                                icon: Icons.local_pharmacy_rounded,
                                color: AppColors.primary,
                                tooltip: widget.order.pharmacyName,
                              ),
                            ),
                            Marker(
                              point: _customerPoint,
                              width: 40,
                              height: 40,
                              child: _MapPin(
                                icon: Icons.location_on_rounded,
                                color: AppColors.error,
                                tooltip: destAddress,
                              ),
                            ),
                            if (_currentPosition != null)
                              Marker(
                                point: LatLng(
                                  _currentPosition!.latitude,
                                  _currentPosition!.longitude,
                                ),
                                width: 42,
                                height: 42,
                                child: const _MapPin(
                                  icon: Icons.delivery_dining_rounded,
                                  color: AppColors.success,
                                  tooltip: 'Your Live Location',
                                ),
                              ),
                          ],
                        ),
                      ],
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
        ),

          // Destination & Call Controls
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MediCard(
                  color: AppColors.lightPurple,
                  borderColor: AppColors.lightPurpleBorder,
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
                    _startLiveGpsStream();
                  },
                  child: Text(
                    _navActive ? 'Navigation Active' : 'Start Navigation',
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.lightPurple,
                    foregroundColor: AppColors.primary,
                  ),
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

class _MapPin extends StatelessWidget {
  const _MapPin({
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
          border: Border.all(color: AppColors.white, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: AppColors.white, size: 20),
      ),
    );
  }
}
