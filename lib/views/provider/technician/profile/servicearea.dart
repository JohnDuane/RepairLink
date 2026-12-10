import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/data/dummy_data.dart' show techTravelDistances;
import 'package:repairlink/service/app_service.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';

const String _osmUserAgent = 'com.repairlink.app';
const LatLng _defaultCenter = LatLng(7.1907, 125.4553); // Davao City

/// Technician "Service area": interactive map pin with auto-detected barangay
/// and city, GPS verification, landmark input, travel coverage radius, and
/// home service toggle.
class ServiceAreaPage extends StatefulWidget {
  const ServiceAreaPage({super.key});

  @override
  State<ServiceAreaPage> createState() => _ServiceAreaPageState();
}

class _ServiceAreaPageState extends State<ServiceAreaPage> {
  final _landmarkCon = TextEditingController();
  final _mapController = MapController();
  final _appService = AppService();

  bool _loading = true;
  bool _saving = false;
  bool _locating = false;
  bool _resolvingAddress = false;
  bool _mapReady = false;
  int _geocodeRequestId = 0;

  LatLng? _pinLocation;
  double? _accuracyMeters;
  bool _verifiedOnSite = false;

  String _detectedBarangay = '';
  String _detectedCity = '';

  late String _selectedDistance;
  bool _homeServiceEnabled = true;

  List<String> get _distanceOptions => techTravelDistances.isNotEmpty
      ? techTravelDistances
      : const ['5 km', '10 km', '15 km', '25 km'];

  @override
  void initState() {
    super.initState();
    _selectedDistance = _distanceOptions.first;
    _loadCurrentArea();
  }

  @override
  void dispose() {
    _landmarkCon.dispose();
    _mapController.dispose();
    super.dispose();
  }

  double _parseRadiusKm(String label) {
    final lower = label.toLowerCase();
    final match = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(lower);
    if (match != null) {
      return double.tryParse(match.group(1)!) ?? 5.0;
    }
    if (lower.contains('only') || lower.contains('none')) return 0.5;
    return 10.0;
  }

  double _zoomForRadius(double km) {
    if (km <= 1) return 15.0;
    if (km <= 3) return 13.5;
    if (km <= 5) return 12.6;
    if (km <= 10) return 11.6;
    if (km <= 20) return 10.6;
    return 9.8;
  }

  String _firstNonEmpty(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final value = (map[key] as String?)?.trim() ?? '';
      if (value.isNotEmpty) return value;
    }
    return '';
  }

  Future<void> _reverseGeocode(LatLng point) async {
    final requestId = ++_geocodeRequestId;
    if (mounted) {
      setState(() => _resolvingAddress = true);
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8)
      ..badCertificateCallback = (X509Certificate cert, String host, int port) =>
          host == 'nominatim.openstreetmap.org';
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': point.latitude.toString(),
        'lon': point.longitude.toString(),
        'zoom': '18',
        'addressdetails': '1',
      });

      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.userAgentHeader, _osmUserAgent);
      request.headers.set(HttpHeaders.acceptLanguageHeader, 'en');

      final response = await request.close().timeout(
            const Duration(seconds: 8),
          );
      if (response.statusCode != HttpStatus.ok) return;

      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return;

      final addr = decoded['address'];
      if (addr is! Map<String, dynamic>) return;

      final city = _firstNonEmpty(addr, const [
        'city',
        'town',
        'municipality',
        'county',
        'state_district',
        'state',
      ]);

      String barangay = _firstNonEmpty(addr, const [
        'quarter',
        'neighbourhood',
        'village',
        'suburb',
        'hamlet',
        'city_district',
        'road',
      ]);

      if (barangay.toLowerCase() == city.toLowerCase()) {
        barangay = _firstNonEmpty(
          addr,
          const ['road', 'pedestrian', 'residential'],
        );
      }

      if (!mounted || requestId != _geocodeRequestId) return;
      setState(() {
        _detectedBarangay = barangay;
        _detectedCity = city;
      });
    } catch (e) {
      debugPrint('Reverse geocode error: $e');
    } finally {
      client.close();
      if (mounted && requestId == _geocodeRequestId) {
        setState(() => _resolvingAddress = false);
      }
    }
  }

  void _setPinAndResolve(
    LatLng point, {
    double? accuracy,
    required bool verified,
    double? moveZoom,
  }) {
    setState(() {
      _pinLocation = point;
      _accuracyMeters = accuracy;
      _verifiedOnSite = verified;
      _detectedBarangay = '';
      _detectedCity = '';
    });
    if (moveZoom != null) {
      _moveMapToPin(zoom: moveZoom);
    }
    _reverseGeocode(point);
  }

  Future<void> _loadCurrentArea() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        final doc =
            await FirebaseFirestore.instance.collection('users').doc(uid).get();
        final data = doc.data();
        if (data != null && mounted) {
          _detectedBarangay = (data['address'] as String? ?? '').trim();
          _detectedCity = (data['city'] as String? ?? '').trim();
          _landmarkCon.text =
              (data['locationLandmark'] as String? ?? '').trim();

          final savedDistance = (data['travelDistance'] as String?) ??
              (data['serviceDistance'] as String?) ??
              '';
          if (savedDistance.isNotEmpty &&
              _distanceOptions.contains(savedDistance)) {
            _selectedDistance = savedDistance;
          }

          if (data['homeService'] is bool) {
            _homeServiceEnabled = data['homeService'] as bool;
          }

          final lat = (data['latitude'] as num?)?.toDouble();
          final lng = (data['longitude'] as num?)?.toDouble();
          if (lat != null && lng != null) {
            _pinLocation = LatLng(lat, lng);
          }

          _accuracyMeters =
              (data['locationAccuracyMeters'] as num?)?.toDouble();
          _verifiedOnSite = data['locationVerifiedOnSite'] == true;
        }
      }
    } catch (e) {
      debugPrint('Load service area error: $e');
      if (mounted) {
        showAppSnack(context, 'Could not load your saved service area.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        _moveMapToPin();
        if (_pinLocation != null &&
            (_detectedBarangay.isEmpty || _detectedCity.isEmpty)) {
          _reverseGeocode(_pinLocation!);
        }
      }
    }
  }

  void _moveMapToPin({double? zoom}) {
    if (!_mapReady) return;
    final target = _pinLocation ?? _defaultCenter;
    final targetZoom = zoom ?? _zoomForRadius(_parseRadiusKm(_selectedDistance));
    _mapController.move(target, targetZoom);
  }

  Future<void> _useCurrentGpsLocation() async {
    setState(() => _locating = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        _showSettingsDialog(
          title: 'Location services are off',
          message:
              'Turn on GPS / Location Services in your phone settings to pin your exact work location.',
          onOpenSettings: () => Geolocator.openLocationSettings(),
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            showAppSnack(context, 'Location permission was denied.');
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        _showSettingsDialog(
          title: 'Location permission permanently denied',
          message:
              'Enable location access for RepairLink in your app settings, or tap directly on the map to set your pin.',
          onOpenSettings: () => Geolocator.openAppSettings(),
        );
        return;
      }

      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 15),
          ),
        );
      } on TimeoutException {
        pos = await Geolocator.getLastKnownPosition();
      }

      if (pos == null) {
        if (mounted) {
          showAppSnack(
            context,
            'GPS timed out. Move near a window or tap directly on the map.',
          );
        }
        return;
      }

      if (!mounted) return;
      _setPinAndResolve(
        LatLng(pos.latitude, pos.longitude),
        accuracy: pos.accuracy,
        verified: true,
        moveZoom: 15.0,
      );
      showAppSnack(
        context,
        'GPS location captured (±${pos.accuracy.round()} m).',
      );
    } catch (e) {
      debugPrint('Technician GPS error: $e');
      if (mounted) {
        showAppSnack(
          context,
          'Could not get GPS location. You can tap the map to pin manually.',
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _openFullScreenPicker() async {
    final result = await Navigator.push<
        ({LatLng point, double? accuracy, bool verified})>(
      context,
      MaterialPageRoute(
        builder: (context) => _FullScreenServiceMapPicker(
          initialPin: _pinLocation,
          radiusKm: _parseRadiusKm(_selectedDistance),
        ),
      ),
    );
    if (result == null || !mounted) return;
    _setPinAndResolve(
      result.point,
      accuracy: result.accuracy,
      verified: result.verified,
      moveZoom: _zoomForRadius(_parseRadiusKm(_selectedDistance)),
    );
  }

  void _showSettingsDialog({
    required String title,
    required String message,
    required VoidCallback onOpenSettings,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title, style: const TextStyle(color: Colors.white)),
        content: Text(message, style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.white54),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              onOpenSettings();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
            ),
            child: const Text('Open settings'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveArea() async {
    if (_pinLocation == null) {
      showAppSnack(
        context,
        'Pin your location on the map or tap "Use my GPS" first.',
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      if (_detectedBarangay.isEmpty && _detectedCity.isEmpty) {
        await _reverseGeocode(_pinLocation!);
      }

      await _appService.updateProviderServiceArea(
        address: _detectedBarangay,
        city: _detectedCity,
        travelDistance: _selectedDistance,
        travelRadiusKm: _parseRadiusKm(_selectedDistance),
        homeService: _homeServiceEnabled,
        latitude: _pinLocation!.latitude,
        longitude: _pinLocation!.longitude,
        accuracyMeters: _accuracyMeters,
        landmark: _landmarkCon.text.trim(),
        verifiedOnSite: _verifiedOnSite,
      );
      if (!mounted) return;
      showAppSnack(context, 'Service area saved.');
      Navigator.pop(context);
    } catch (e) {
      debugPrint('Save service area error: $e');
      if (!mounted) return;
      showAppSnack(context, 'Could not save service area. Try again.');
      setState(() => _saving = false);
    }
  }

  InputDecoration _inputDecoration(String hint) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Colors.white12),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white38, fontSize: 15),
      filled: true,
      fillColor: AppColors.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: border,
      border: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: Colors.teal),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final radiusKm = _parseRadiusKm(_selectedDistance);
    final center = _pinLocation ?? _defaultCenter;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Service area',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
        titleSpacing: 0,
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: Colors.teal),
              )
            : Column(
                children: [
                  Expanded(
                    child: AbsorbPointer(
                      absorbing: _saving,
                      child: ListView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        children: [
                          // Interactive Map
                          _buildMapCard(center, radiusKm),
                          const SizedBox(height: 12),

                          // GPS & Expand controls
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _locating
                                      ? null
                                      : _useCurrentGpsLocation,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.tealAccent,
                                    side: BorderSide(
                                      color: Colors.teal.withValues(alpha: 0.6),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  icon: _locating
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.tealAccent,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.my_location,
                                          size: 18,
                                        ),
                                  label: Text(
                                    _locating ? 'Locating...' : 'Use my GPS',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              OutlinedButton.icon(
                                onPressed: _openFullScreenPicker,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(
                                    color: Colors.white24,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.open_in_full,
                                  size: 16,
                                ),
                                label: const Text('Expand'),
                              ),
                            ],
                          ),

                          const SizedBox(height: 22),

                          // Auto-detected Barangay & City + Landmark field
                          const SectionLabel('PINNED LOCATION'),
                          _buildDetectedLocationCard(),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _landmarkCon,
                            textCapitalization: TextCapitalization.sentences,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                            ),
                            decoration: _inputDecoration(
                              'Landmark / Specific location (e.g. Beside 7-Eleven)',
                            ),
                          ),

                          const SizedBox(height: 24),

                          // Travel distance
                          const SectionLabel('HOW FAR WILL YOU TRAVEL?'),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final distance in _distanceOptions)
                                _DistanceChip(
                                  label: distance,
                                  selected: _selectedDistance == distance,
                                  onTap: () {
                                    setState(
                                      () => _selectedDistance = distance,
                                    );
                                    _moveMapToPin(
                                      zoom: _zoomForRadius(
                                        _parseRadiusKm(distance),
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          // Home service toggle
                          AppCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Home service',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Customers can request an on-site visit',
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.6),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: _homeServiceEnabled,
                                  onChanged: (value) => setState(
                                    () => _homeServiceEnabled = value,
                                  ),
                                  thumbColor:
                                      WidgetStateProperty.all(Colors.white),
                                  trackColor: WidgetStateProperty.resolveWith(
                                    (states) => states
                                            .contains(WidgetState.selected)
                                        ? Colors.teal
                                        : Colors.white24,
                                  ),
                                  trackOutlineColor: WidgetStateProperty.all(
                                    Colors.transparent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: AppPrimaryButton(
                      label: 'Save area',
                      isLoading: _saving,
                      onPressed: _saveArea,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildDetectedLocationCard() {
    final hasPin = _pinLocation != null;

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            Icons.place_outlined,
            color: hasPin ? Colors.tealAccent : Colors.white38,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: !hasPin
                ? const Text(
                    'Tap the map or use GPS to auto-detect your barangay and city',
                    style: TextStyle(color: Colors.white54, fontSize: 13),
                  )
                : _resolvingAddress
                    ? const Row(
                        children: [
                          SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.tealAccent,
                            ),
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Detecting barangay and city...',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'Barangay: ',
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 13,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  _detectedBarangay.isNotEmpty
                                      ? _detectedBarangay
                                      : 'Not detected',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _detectedBarangay.isNotEmpty
                                        ? Colors.white
                                        : Colors.white38,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Text(
                                'City: ',
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 13,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  _detectedCity.isNotEmpty
                                      ? _detectedCity
                                      : 'Not detected',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _detectedCity.isNotEmpty
                                        ? Colors.white
                                        : Colors.white38,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
          ),
          if (hasPin && !_resolvingAddress)
            IconButton(
              tooltip: 'Refresh address',
              onPressed: () => _reverseGeocode(_pinLocation!),
              icon: const Icon(
                Icons.refresh,
                color: Colors.white54,
                size: 18,
              ),
              constraints: const BoxConstraints(),
              padding: const EdgeInsets.all(6),
            ),
        ],
      ),
    );
  }

  Widget _buildMapCard(LatLng center, double radiusKm) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 230,
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _pinLocation != null ? Colors.teal : Colors.white12,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: _zoomForRadius(radiusKm),
                  onMapReady: () {
                    _mapReady = true;
                    _moveMapToPin();
                  },
                  onTap: (_, point) {
                    _setPinAndResolve(
                      point,
                      accuracy: null,
                      verified: false,
                    );
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: _osmUserAgent,
                  ),
                  if (_pinLocation != null)
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: _pinLocation!,
                          radius: radiusKm * 1000,
                          useRadiusInMeter: true,
                          color: Colors.teal.withValues(alpha: 0.16),
                          borderColor: Colors.teal,
                          borderStrokeWidth: 2,
                        ),
                      ],
                    ),
                  if (_pinLocation != null)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _pinLocation!,
                          width: 48,
                          height: 48,
                          child: Transform.translate(
                            offset: const Offset(0, -18),
                            child: const Icon(
                              Icons.location_on,
                              color: Colors.teal,
                              size: 40,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),

              // Status pill (top-left)
              Positioned(
                top: 10,
                left: 10,
                right: 54,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.bg.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _pinLocation == null
                            ? Icons.touch_app_outlined
                            : (_verifiedOnSite
                                ? Icons.verified_outlined
                                : Icons.location_on_outlined),
                        size: 14,
                        color: _pinLocation != null
                            ? Colors.tealAccent
                            : Colors.amber,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          _pinLocation == null
                              ? 'Tap the map or use GPS to set your pin'
                              : _verifiedOnSite
                                  ? 'GPS verified${_accuracyMeters != null ? ' (±${_accuracyMeters!.round()}m)' : ''}'
                                  : 'Pinned on map (${_pinLocation!.latitude.toStringAsFixed(4)}, ${_pinLocation!.longitude.toStringAsFixed(4)})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Zoom buttons (top-right)
              Positioned(
                top: 10,
                right: 10,
                child: Column(
                  children: [
                    _MapIconBtn(
                      icon: Icons.add,
                      onTap: () {
                        if (!_mapReady) return;
                        final cam = _mapController.camera;
                        _mapController.move(
                          cam.center,
                          (cam.zoom + 1).clamp(3.0, 18.0),
                        );
                      },
                    ),
                    const SizedBox(height: 6),
                    _MapIconBtn(
                      icon: Icons.remove,
                      onTap: () {
                        if (!_mapReady) return;
                        final cam = _mapController.camera;
                        _mapController.move(
                          cam.center,
                          (cam.zoom - 1).clamp(3.0, 18.0),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Tap anywhere on the map to adjust your pin, or open Expand for full-screen panning.',
          style: TextStyle(color: Colors.white54, fontSize: 12),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Full-screen interactive map picker
// ---------------------------------------------------------------------------

class _FullScreenServiceMapPicker extends StatefulWidget {
  final LatLng? initialPin;
  final double radiusKm;

  const _FullScreenServiceMapPicker({
    required this.initialPin,
    required this.radiusKm,
  });

  @override
  State<_FullScreenServiceMapPicker> createState() =>
      _FullScreenServiceMapPickerState();
}

class _FullScreenServiceMapPickerState
    extends State<_FullScreenServiceMapPicker> {
  final _mapController = MapController();
  late LatLng _selectedPin;
  double? _accuracyMeters;
  bool _verifiedOnSite = false;
  bool _locating = false;
  bool _mapReady = false;

  @override
  void initState() {
    super.initState();
    _selectedPin = widget.initialPin ?? _defaultCenter;
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _locateMe() async {
    setState(() => _locating = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          showAppSnack(context, 'Turn on GPS / Location Services first.');
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          showAppSnack(context, 'Location permission is required for GPS.');
        }
        return;
      }

      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 15),
          ),
        );
      } on TimeoutException {
        pos = await Geolocator.getLastKnownPosition();
      }

      if (pos == null || !mounted) return;
      final point = LatLng(pos.latitude, pos.longitude);
      setState(() {
        _selectedPin = point;
        _accuracyMeters = pos!.accuracy;
        _verifiedOnSite = true;
      });
      if (_mapReady) {
        _mapController.move(point, 15.5);
      }
    } catch (e) {
      debugPrint('Full-screen GPS error: $e');
      if (mounted) {
        showAppSnack(context, 'Could not get GPS fix. Tap the map instead.');
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        foregroundColor: Colors.white,
        title: const Text('Pin your service location'),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _selectedPin,
              initialZoom: 14.0,
              onMapReady: () => _mapReady = true,
              onTap: (_, point) {
                setState(() {
                  _selectedPin = point;
                  _accuracyMeters = null;
                  _verifiedOnSite = false;
                });
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: _osmUserAgent,
              ),
              CircleLayer(
                circles: [
                  CircleMarker(
                    point: _selectedPin,
                    radius: widget.radiusKm * 1000,
                    useRadiusInMeter: true,
                    color: Colors.teal.withValues(alpha: 0.16),
                    borderColor: Colors.teal,
                    borderStrokeWidth: 2,
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _selectedPin,
                    width: 48,
                    height: 48,
                    child: Transform.translate(
                      offset: const Offset(0, -18),
                      child: const Icon(
                        Icons.location_on,
                        color: Colors.teal,
                        size: 44,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // My GPS FAB
          Positioned(
            right: 16,
            bottom: 100,
            child: FloatingActionButton(
              heroTag: 'tech_service_area_gps',
              backgroundColor: AppColors.card,
              foregroundColor: Colors.tealAccent,
              onPressed: _locating ? null : _locateMe,
              child: _locating
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.tealAccent,
                      ),
                    )
                  : const Icon(Icons.my_location),
            ),
          ),

          // Bottom confirm bar
          Positioned(
            left: 16,
            right: 16,
            bottom: 20,
            child: SafeArea(
              top: false,
              child: AppPrimaryButton(
                label: 'Confirm location',
                onPressed: () => Navigator.pop(context, (
                  point: _selectedPin,
                  accuracy: _accuracyMeters,
                  verified: _verifiedOnSite,
                )),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Small UI helpers
// ---------------------------------------------------------------------------

class _MapIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MapIconBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.bg.withValues(alpha: 0.85),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: Colors.white12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      ),
    );
  }
}

class _DistanceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DistanceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.tealDark : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? Colors.teal : Colors.white24,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}