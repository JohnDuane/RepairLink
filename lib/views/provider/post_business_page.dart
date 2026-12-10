//post_business_page.dart

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:repairlink/components/business_fields.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/app_chips.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/data/dummy_data.dart' show techTravelDistances;
import 'package:repairlink/models/business_profile.dart';
import 'package:repairlink/service/business_service.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';

const String _osmUserAgent = 'com.repairlink.app';

/// Same user agent that already works in service_area.dart.
const String _apiUserAgent = _osmUserAgent;

/// Hosts allowed to pass the same relaxed certificate check that
/// service_area.dart uses for Nominatim.
const Set<String> _trustedGeoHosts = {
  'nominatim.openstreetmap.org',
  'overpass-api.de',
  'overpass.kumi.systems',
};

/// Overpass mirrors, tried in order. The main server often times out or
/// rate-limits, which used to leave the barangay blank.
const List<(String, String)> _overpassEndpoints = [
  ('overpass-api.de', '/api/interpreter'),
  ('overpass.kumi.systems', '/api/interpreter'),
];

/// Nominatim address keys that can hold a barangay, best match first.
/// 'city_district' is left out on purpose: in Davao that is Talomo,
/// Buhangin, etc., not the barangay.
const List<String> _barangayAddressKeys = [
  'suburb',
  'village',
  'quarter',
  'neighbourhood',
  'hamlet',
];

const LatLng _defaultCenter = LatLng(7.1907, 125.4553);

/// One-time form that publishes a technician or shop to customer search.
/// It is "Services and rates" and "Service area" combined.
class PostBusinessPage extends StatefulWidget {
  const PostBusinessPage({super.key});

  @override
  State<PostBusinessPage> createState() => _PostBusinessPageState();
}

class _PostBusinessPageState extends State<PostBusinessPage> {
  final _formKey = GlobalKey<FormState>();
  final _profile = BusinessProfile(
    businessName: FirebaseAuth.instance.currentUser?.displayName ?? '',
  );

  final MapController _mapController = MapController();
  final TextEditingController _landmarkCon = TextEditingController();
  final TextEditingController _barangayCon = TextEditingController();

  LatLng? _selectedLocation;
  String _barangay = '';
  String _city = '';
  bool _barangayManual = false; // detection failed, user types it in
  bool _mapReady = false;
  bool _locating = false;
  bool _reverseGeocoding = false;
  bool _isLoading = false;
  int _geocodeSeq = 0;

  double get _travelRadiusKm {
    final parsed = double.tryParse(
      _profile.travelDistance.replaceAll(RegExp(r'[^0-9.]'), ''),
    );
    return (parsed != null && parsed > 0) ? parsed : 5.0;
  }

  double _zoomForRadius(double km) {
    if (km <= 3) return 13.2;
    if (km <= 5) return 12.4;
    if (km <= 10) return 11.4;
    return 10.6;
  }

  @override
  void initState() {
    super.initState();
    _tryCenterOnCurrentLocation();
  }

  @override
  void dispose() {
    _mapController.dispose();
    _landmarkCon.dispose();
    _barangayCon.dispose();
    super.dispose();
  }

  Future<void> _tryCenterOnCurrentLocation() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return;
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.whileInUse ||
          perm == LocationPermission.always) {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 10),
          ),
        );
        if (!mounted || _selectedLocation != null) return;
        final current = LatLng(pos.latitude, pos.longitude);
        if (_mapReady) {
          _mapController.move(current, _zoomForRadius(_travelRadiusKm));
        }
      }
    } catch (_) {}
  }

  Future<void> _useCurrentLocation() async {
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
        if (permission == LocationPermission.denied) {
          if (mounted) {
            showAppSnack(context, 'Location permission was declined.');
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          showAppSnack(
            context,
            'Location permission is blocked. Enable it in app settings.',
          );
        }
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: Duration(seconds: 15),
        ),
      );

      if (!mounted) return;
      final point = LatLng(pos.latitude, pos.longitude);
      if (_mapReady) {
        _mapController.move(point, _zoomForRadius(_travelRadiusKm));
      }
      await _selectMapLocation(point);
    } catch (e) {
      debugPrint('Current location error: $e');
      if (mounted) {
        showAppSnack(context, 'Could not get your current location.');
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _selectMapLocation(LatLng point) async {
    setState(() {
      _selectedLocation = point;
      _reverseGeocoding = true;
      // Drop the old barangay and city so stale ones can never be posted.
      _barangay = '';
      _city = '';
      _profile.address = '';
      _profile.city = '';
      _barangayManual = false;
      _barangayCon.clear();
    });
    if (_mapReady) {
      _mapController.move(point, _zoomForRadius(_travelRadiusKm));
    }
    await _fillBarangayAndCity(point);
  }

  void _onSelectTravelDistance(String distance) {
    setState(() => _profile.travelDistance = distance);
    if (_mapReady && _selectedLocation != null) {
      _mapController.move(_selectedLocation!, _zoomForRadius(_travelRadiusKm));
    }
  }

  Future<dynamic> _getJson(
    Uri uri, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final client = HttpClient()
      ..connectionTimeout = timeout
      ..badCertificateCallback =
          (X509Certificate cert, String host, int port) =>
              _trustedGeoHosts.contains(host);
    try {
      final req = await client.getUrl(uri).timeout(timeout);
      req.headers.set(HttpHeaders.userAgentHeader, _apiUserAgent);
      req.headers.set(HttpHeaders.acceptLanguageHeader, 'en');
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final res = await req.close().timeout(timeout);
      if (res.statusCode != 200) {
        debugPrint('Geocode ${uri.host} returned HTTP ${res.statusCode}');
        await res.drain<void>();
        return null;
      }
      final body = await res.transform(utf8.decoder).join().timeout(timeout);
      return jsonDecode(body);
    } catch (e) {
      debugPrint('Geocode error (${uri.host}): $e');
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Exact name of the barangay boundary (admin_level 10) that contains the
  /// point, or '' if none. Tries each Overpass mirror until one answers.
  Future<String> _findBarangay(LatLng point) async {
    final query = '[out:json][timeout:12];'
        'is_in(${point.latitude},${point.longitude})->.a;'
        'area.a["boundary"="administrative"]["admin_level"="10"]["name"];'
        'out tags;';

    for (final (host, path) in _overpassEndpoints) {
      final data = await _getJson(
        Uri.https(host, path, {'data': query}),
        timeout: const Duration(seconds: 15),
      );
      if (data is! Map) continue; // network error or HTTP 429/504, next mirror

      final elements = data['elements'] as List? ?? [];
      // Overpass answers 200 with an empty list and a "remark" when it
      // times out on the server side. That is a failure, not "no barangay".
      if (elements.isEmpty && (data['remark'] ?? '').toString().isNotEmpty) {
        debugPrint('Overpass ($host) remark: ${data['remark']}');
        continue;
      }

      for (final element in elements) {
        final name = _firstNonEmpty([element['tags']?['name']]);
        if (name.isNotEmpty) {
          debugPrint('Barangay from Overpass ($host): $name');
          return name;
        }
      }
      return ''; // valid answer, there is no barangay boundary here
    }
    return '';
  }

  Future<dynamic> _reverseNominatim(LatLng point, {required int zoom}) {
    return _getJson(
      Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': '${point.latitude}',
        'lon': '${point.longitude}',
        'addressdetails': '1',
        'zoom': '$zoom',
      }),
    );
  }

  /// City from a Nominatim address map. Same keys as service_area.dart.
  String _cityFromAddress(Map addr) => _firstNonEmpty([
        addr['city'],
        addr['town'],
        addr['municipality'],
        addr['county'],
        addr['state_district'],
        addr['state'],
      ]);

  /// True if [value] looks like a barangay name and not the city or a district.
  bool _isUsableAreaName(String value, String city) {
    if (value.isEmpty) return false;
    final lower = value.toLowerCase();
    return lower != city.toLowerCase() &&
        !lower.endsWith(' city') &&
        !lower.endsWith('district');
  }

  /// Barangay from a Nominatim address map, or ''.
  String _barangayFromAddress(Map addr, String city) {
    final candidates = <String>[
      for (final key in _barangayAddressKeys) _firstNonEmpty([addr[key]]),
    ].where((v) => _isUsableAreaName(v, city)).toList();

    // Anything labelled "Barangay ..." / "Brgy ..." wins.
    for (final v in candidates) {
      final lower = v.toLowerCase();
      if (lower.startsWith('barangay') || lower.startsWith('brgy')) return v;
    }
    return candidates.isNotEmpty ? candidates.first : '';
  }

  /// Barangay from a coarse (zoom 14) Nominatim result, where the matched
  /// object itself is often the barangay.
  String _barangayFromCoarse(dynamic data, String city) {
    if (data is! Map) return '';
    const areaTypes = {'suburb', 'village', 'quarter', 'neighbourhood', 'hamlet'};
    final type = (data['addresstype'] ?? '').toString();
    final name = _firstNonEmpty([data['name']]);
    if (areaTypes.contains(type) && _isUsableAreaName(name, city)) {
      return name;
    }
    final addr = data['address'];
    return addr is Map ? _barangayFromAddress(addr, city) : '';
  }

  Future<void> _fillBarangayAndCity(LatLng point) async {
    final seq = ++_geocodeSeq;

    // Start Overpass now, but don't make the city wait for it.
    final overpassFuture = _findBarangay(point);

    final data = await _reverseNominatim(point, zoom: 18);
    if (!mounted || seq != _geocodeSeq) return;

    final Map addr = data is Map ? (data['address'] as Map? ?? {}) : {};
    debugPrint('Nominatim address: $addr');

    final city = _cityFromAddress(addr);
    if (city.isNotEmpty) {
      setState(() {
        _city = city;
        _profile.city = city;
      });
    }

    // 1) Overpass boundary. 2) Nominatim address fields.
    var barangay = await overpassFuture;
    if (!mounted || seq != _geocodeSeq) return;

    if (barangay.isEmpty) {
      barangay = _barangayFromAddress(addr, city);
      if (barangay.isNotEmpty) debugPrint('Barangay from Nominatim: $barangay');
    }

    // 3) Coarser Nominatim lookup (~1 request per second allowed).
    if (barangay.isEmpty) {
      await Future.delayed(const Duration(milliseconds: 1100));
      if (!mounted || seq != _geocodeSeq) return;
      final coarse = await _reverseNominatim(point, zoom: 14);
      barangay = _barangayFromCoarse(coarse, city);
      if (barangay.isNotEmpty) {
        debugPrint('Barangay from Nominatim zoom 14: $barangay');
      }
    }

    if (!mounted || seq != _geocodeSeq) return;

    setState(() {
      _reverseGeocoding = false;
      _barangay = barangay;
      // Nothing found: let the user type it instead of saving coordinates.
      _barangayManual = barangay.isEmpty;
      _barangayCon.text = barangay;
      _city = city;
      _profile.address = barangay;
      _profile.city = city;
    });
  }

  String _firstNonEmpty(List<dynamic> values) {
    for (final v in values) {
      final s = (v ?? '').toString().trim();
      if (s.isNotEmpty) return s;
    }
    return '';
  }

  InputDecoration _inputDecoration(String hint) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: color),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white38),
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: border(Colors.white12),
      focusedBorder: border(Colors.teal),
      errorBorder: border(Colors.redAccent),
      focusedErrorBorder: border(Colors.redAccent),
    );
  }

  Future<void> _post() async {
    if (!_formKey.currentState!.validate()) {
      showAppSnack(context, 'Fill in the fields marked in red.');
      return;
    }
    if (_selectedLocation == null) {
      showAppSnack(
        context,
        'Tap on the map or use GPS to pin your business location.',
      );
      return;
    }
    if (_reverseGeocoding) {
      showAppSnack(
        context,
        'Please wait while we detect your barangay and city.',
      );
      return;
    }
    if (_barangay.trim().isEmpty) {
      showAppSnack(
        context,
        'We could not detect your barangay. Please type it in.',
      );
      return;
    }
    if (_city.trim().isEmpty) {
      showAppSnack(
        context,
        'We could not detect your city. Tap "Retry detection" or move the pin.',
      );
      return;
    }

    _profile.address = _barangay.trim();
    _profile.city = _city.trim();

    final error = _profile.detailsError();
    if (error != null) {
      showAppSnack(context, error);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    try {
      final posted = await BusinessService().postBusiness(_profile);
      if (posted) {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null) {
          await FirebaseFirestore.instance.collection('users').doc(uid).set({
            'barangay': _barangay.trim(),
            'address': _barangay.trim(),
            'city': _city.trim(),
            'travelRadiusKm': _travelRadiusKm,
            'latitude': _selectedLocation!.latitude,
            'longitude': _selectedLocation!.longitude,
            'locationLandmark': _landmarkCon.text.trim(),
            'locationUpdatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      }
      if (!mounted) return;
      showAppSnack(
        context,
        posted
            ? 'Posted. Customers can now find you.'
            : 'Your business is already posted.',
      );
      Navigator.pop(context);
    } catch (e) {
      debugPrint('Post business error: $e');
      if (!mounted) return;
      showAppSnack(context, 'Could not post. Try again.');
      setState(() => _isLoading = false);
    }
  }

  Widget _buildLocationMapCard() {
    final pin = _selectedLocation;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                color: Colors.tealAccent,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Service Area Map',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: pin != null
                      ? Colors.teal.withValues(alpha: 0.2)
                      : Colors.amber.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  pin != null
                      ? 'Pinned · ${_profile.travelDistance}'
                      : 'Not pinned',
                  style: TextStyle(
                    color: pin != null ? Colors.tealAccent : Colors.amberAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.teal.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.teal.withValues(alpha: 0.35)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: Colors.tealAccent, size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tap anywhere on the map or use your current GPS location. Barangay and city are set automatically, and the circle previews your travel radius.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: 240,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: pin ?? _defaultCenter,
                    initialZoom: _zoomForRadius(_travelRadiusKm),
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                    onMapReady: () => _mapReady = true,
                    onTap: (_, tappedPoint) => _selectMapLocation(tappedPoint),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: _osmUserAgent,
                      maxNativeZoom: 19,
                    ),
                    if (pin != null)
                      CircleLayer(
                        circles: [
                          CircleMarker(
                            point: pin,
                            radius: _travelRadiusKm * 1000,
                            useRadiusInMeter: true,
                            color: Colors.teal.withValues(alpha: 0.14),
                            borderColor: Colors.teal,
                            borderStrokeWidth: 2,
                          ),
                        ],
                      ),
                    if (pin != null)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: pin,
                            width: 46,
                            height: 46,
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.teal,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.4),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.storefront,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.bg.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.radar,
                          size: 13,
                          color: Colors.tealAccent,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Radius · ${_profile.travelDistance}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Column(
                    children: [
                      Material(
                        color: AppColors.bg.withValues(alpha: 0.9),
                        shape: const CircleBorder(
                          side: BorderSide(color: Colors.white12),
                        ),
                        child: IconButton(
                          tooltip: 'Use current GPS location',
                          onPressed: _locating ? null : _useCurrentLocation,
                          icon: _locating
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.tealAccent,
                                  ),
                                )
                              : const Icon(
                                  Icons.my_location,
                                  color: Colors.tealAccent,
                                  size: 20,
                                ),
                        ),
                      ),
                      if (pin != null) ...[
                        const SizedBox(height: 8),
                        Material(
                          color: AppColors.bg.withValues(alpha: 0.9),
                          shape: const CircleBorder(
                            side: BorderSide(color: Colors.white12),
                          ),
                          child: IconButton(
                            tooltip: 'Recenter on pin',
                            onPressed: () {
                              if (_mapReady) {
                                _mapController.move(
                                  pin,
                                  _zoomForRadius(_travelRadiusKm),
                                );
                              }
                            },
                            icon: const Icon(
                              Icons.center_focus_strong,
                              color: Colors.white70,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Positioned(
                  left: 8,
                  right: 8,
                  bottom: 8,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.bg.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_reverseGeocoding) ...[
                            const SizedBox(
                              width: 11,
                              height: 11,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.8,
                                color: Colors.tealAccent,
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            child: Text(
                              _reverseGeocoding
                                  ? 'Detecting barangay & city...'
                                  : pin != null
                                      ? 'Pinned: ${pin.latitude.toStringAsFixed(5)}, ${pin.longitude.toStringAsFixed(5)}'
                                      : 'Tap anywhere on the map to pin location',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppOutlinedButton(
            icon: Icons.my_location,
            label: _locating ? 'Locating...' : 'Use current GPS location',
            onPressed: _locating ? null : _useCurrentLocation,
          ),
        ],
      ),
    );
  }

  Widget _buildAutoDetectedLocationCard() {
    final hasPin = _selectedLocation != null;
    final needsManual =
        hasPin && !_reverseGeocoding && (_barangayManual || _city.isEmpty);

    String barangayValue() {
      if (_barangay.isNotEmpty) return _barangay;
      if (!hasPin) return 'Pin map to set';
      return _reverseGeocoding ? 'Detecting...' : 'Not found';
    }

    String cityValue() {
      if (_city.isNotEmpty) return _city;
      if (!hasPin) return 'Pin map to set';
      return _reverseGeocoding ? 'Detecting...' : 'Not found';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasPin ? Colors.teal.withValues(alpha: 0.4) : Colors.white12,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.place_outlined,
                color: Colors.tealAccent,
                size: 18,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Detected Location',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.teal.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _reverseGeocoding
                      ? 'Detecting...'
                      : (needsManual ? 'Needs input' : 'Set by map'),
                  style: const TextStyle(
                    color: Colors.tealAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _DetectedFieldTile(
                  label: 'BARANGAY',
                  value: barangayValue(),
                  isPlaceholder: _barangay.isEmpty,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DetectedFieldTile(
                  label: 'CITY',
                  value: cityValue(),
                  isPlaceholder: _city.isEmpty,
                ),
              ),
            ],
          ),
          if (needsManual) ...[
            const SizedBox(height: 12),
            if (_barangayManual)
              TextField(
                controller: _barangayCon,
                textCapitalization: TextCapitalization.words,
                style: const TextStyle(color: Colors.white, fontSize: 15),
                decoration: _inputDecoration(
                  'Barangay not found. Type it here',
                ),
                onChanged: (v) => setState(() {
                  _barangay = v.trim();
                  _profile.address = _barangay;
                }),
              ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _selectMapLocation(_selectedLocation!),
                icon: const Icon(
                  Icons.refresh,
                  size: 16,
                  color: Colors.tealAccent,
                ),
                label: const Text(
                  'Retry detection',
                  style: TextStyle(color: Colors.tealAccent, fontSize: 12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildServiceAreaSection() {
    const inputStyle = TextStyle(color: Colors.white, fontSize: 15);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLocationMapCard(),
        const SizedBox(height: 14),
        _buildAutoDetectedLocationCard(),
        const SizedBox(height: 16),
        const SectionLabel('LANDMARK'),
        TextFormField(
          controller: _landmarkCon,
          style: inputStyle,
          textCapitalization: TextCapitalization.sentences,
          decoration: _inputDecoration(
            'e.g., 2nd Floor, Stall 12 beside BDO or blue gate',
          ),
        ),
        const SizedBox(height: 20),
        const SectionLabel('HOW FAR WILL YOU TRAVEL?'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final d in techTravelDistances)
              IntrinsicWidth(
                child: SizedBox(
                  height: 36,
                  child: AppFilterChip(
                    label: d,
                    selected: _profile.travelDistance == d,
                    onTap: () => _onSelectTravelDistance(d),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 20),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Home service',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Customers can request a visit',
                      style: TextStyle(color: Colors.white60, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _profile.homeService,
                onChanged: (v) => setState(() => _profile.homeService = v),
                thumbColor: WidgetStateProperty.all(Colors.white),
                trackColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? Colors.teal
                      : Colors.white24,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        foregroundColor: Colors.white,
        title: const Text('Post your business'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: AbsorbPointer(
                absorbing: _isLoading,
                child: Form(
                  key: _formKey,
                  // A Column keeps every field mounted, so validation also
                  // checks the ones scrolled off screen.
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BusinessDetailsFields(profile: _profile),
                        const SizedBox(height: 24),
                        const Divider(color: Colors.white12),
                        const SizedBox(height: 16),
                        const Text(
                          'Service area',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _buildServiceAreaSection(),
                        const SizedBox(height: 16),
                        const Text(
                          'You can only post once. You can still edit your '
                          'details later from your profile.',
                          style: TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: AppPrimaryButton(
                label: 'Post business',
                onPressed: _post,
                isLoading: _isLoading,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetectedFieldTile extends StatelessWidget {
  final String label;
  final String value;
  final bool isPlaceholder;

  const _DetectedFieldTile({
    required this.label,
    required this.value,
    required this.isPlaceholder,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 10.5,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isPlaceholder ? Colors.white38 : Colors.white,
              fontSize: 14,
              fontWeight: isPlaceholder ? FontWeight.normal : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}