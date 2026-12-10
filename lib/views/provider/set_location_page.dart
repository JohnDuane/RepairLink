import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/service/provider_location_service.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';

const String _osmUserAgent = 'com.repairlink.app';

/// Full screen that Shop Owners and Independent Technicians can navigate to
/// in order to pin their physical shop or home/workshop location.
class SetLocationPage extends StatefulWidget {
  const SetLocationPage({super.key});

  @override
  State<SetLocationPage> createState() => _SetLocationPageState();
}

class _SetLocationPageState extends State<SetLocationPage> {
  final ProviderLocationService _locationService = ProviderLocationService();
  late Future<ProviderLocationData> _future;

  @override
  void initState() {
    super.initState();
    _future = _locationService.fetchMyLocationData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        foregroundColor: Colors.white,
        title: const Text('My Service Location'),
      ),
      body: FutureBuilder<ProviderLocationData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.teal),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.redAccent,
                      size: 40,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 16),
                    AppPrimaryButton(
                      label: 'Retry',
                      onPressed: () => setState(() {
                        _future = _locationService.fetchMyLocationData();
                      }),
                    ),
                  ],
                ),
              ),
            );
          }

          final info = snapshot.data!;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: OnSiteLocationCard(
              providerType: info.providerType,
              initialLatitude: info.latitude,
              initialLongitude: info.longitude,
              initialLandmark: info.landmark,
              onSaveLocation: ({
                required double latitude,
                required double longitude,
                required double accuracyMeters,
                required String landmark,
              }) async {
                await _locationService.saveOnSiteLocation(
                  latitude: latitude,
                  longitude: longitude,
                  accuracyMeters: accuracyMeters,
                  landmark: landmark,
                );
              },
            ),
          );
        },
      ),
    );
  }
}

/// Reusable on-site GPS location card.
/// Locks coordinates strictly to the provider's live physical GPS position
/// (no manual map dragging) so Shop Owners must be at their shop and
/// Independent Technicians must be at their home/workshop when setting it.
class OnSiteLocationCard extends StatefulWidget {
  final String providerType; // 'Shop' or 'Technician'
  final double? initialLatitude;
  final double? initialLongitude;
  final String? initialLandmark;
  final Future<void> Function({
    required double latitude,
    required double longitude,
    required double accuracyMeters,
    required String landmark,
  }) onSaveLocation;

  const OnSiteLocationCard({
    super.key,
    required this.providerType,
    this.initialLatitude,
    this.initialLongitude,
    this.initialLandmark,
    required this.onSaveLocation,
  });

  @override
  State<OnSiteLocationCard> createState() => _OnSiteLocationCardState();
}

class _OnSiteLocationCardState extends State<OnSiteLocationCard> {
  final MapController _mapController = MapController();
  late final TextEditingController _landmarkCon =
      TextEditingController(text: widget.initialLandmark ?? '');

  LatLng? _savedLocation;
  LatLng? _liveGpsLocation;
  double? _gpsAccuracyMeters;
  bool _capturing = false;
  bool _saving = false;
  bool _mapReady = false;

  bool get _isShop => widget.providerType.toLowerCase().contains('shop');

  String get _placeLabel => _isShop ? 'shop' : 'home / workshop';

  @override
  void initState() {
    super.initState();
    if (widget.initialLatitude != null && widget.initialLongitude != null) {
      _savedLocation = LatLng(widget.initialLatitude!, widget.initialLongitude!);
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    _landmarkCon.dispose();
    super.dispose();
  }

  Future<void> _captureCurrentOnSiteGps() async {
    setState(() => _capturing = true);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        _showSettingsDialog(
          title: 'Turn on GPS',
          message:
              'Enable Location Services on your phone while standing at your $_placeLabel.',
          onOpenSettings: () => Geolocator.openLocationSettings(),
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            showAppSnack(
              context,
              'Location permission is required to pin your $_placeLabel.',
            );
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        _showSettingsDialog(
          title: 'Location permission blocked',
          message:
              'Open app settings and allow Precise Location so clients can navigate to your $_placeLabel.',
          onOpenSettings: () => Geolocator.openAppSettings(),
        );
        return;
      }

      final accuracyStatus = await Geolocator.getLocationAccuracy();
      if (accuracyStatus == LocationAccuracyStatus.reduced) {
        if (!mounted) return;
        _showSettingsDialog(
          title: 'Precise location required',
          message:
              'Approximate location is enabled. Switch to "Precise" location in app settings so clients are guided to your exact $_placeLabel.',
          onOpenSettings: () => Geolocator.openAppSettings(),
        );
        return;
      }

      final Position pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: Duration(seconds: 15),
        ),
      );

      if (pos.isMocked) {
        if (mounted) {
          showAppSnack(
            context,
            'Mocked GPS detected. Disable fake GPS apps and capture your real location.',
          );
        }
        return;
      }

      if (pos.accuracy > 50) {
        if (mounted) {
          showAppSnack(
            context,
            'GPS signal is too weak (±${pos.accuracy.round()} m). Step near a doorway or window and tap Refresh GPS.',
          );
        }
        setState(() {
          _liveGpsLocation = LatLng(pos.latitude, pos.longitude);
          _gpsAccuracyMeters = pos.accuracy;
        });
        return;
      }

      final detected = LatLng(pos.latitude, pos.longitude);
      setState(() {
        _liveGpsLocation = detected;
        _gpsAccuracyMeters = pos.accuracy;
      });

      if (_mapReady) {
        _mapController.move(detected, 17.5);
      }

      if (mounted) {
        showAppSnack(
          context,
          'GPS locked (±${pos.accuracy.round()} m). Confirm below to save this $_placeLabel.',
        );
      }
    } catch (e) {
      debugPrint('On-site GPS error: $e');
      if (mounted) {
        showAppSnack(
          context,
          'Could not lock GPS signal. Try again outdoors or near a window.',
        );
      }
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  Future<void> _confirmAndSave() async {
    if (_liveGpsLocation == null) {
      await _captureCurrentOnSiteGps();
      if (_liveGpsLocation == null || !mounted) return;
    }

    if ((_gpsAccuracyMeters ?? 999) > 50) {
      showAppSnack(
        context,
        'GPS accuracy must be within 50 m before saving. Tap Refresh GPS.',
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              _isShop ? Icons.storefront : Icons.home_work_outlined,
              color: Colors.tealAccent,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _isShop ? 'Confirm Shop Location' : 'Confirm Home / Workshop',
                style: const TextStyle(color: Colors.white, fontSize: 17),
              ),
            ),
          ],
        ),
        content: Text(
          _isShop
              ? 'Are you currently at your physical repair shop? Clients will use this exact GPS pin to visit your shop.'
              : 'Are you currently at your home or base workshop? Clients will use this exact GPS pin to go to your location.',
          style: const TextStyle(color: Colors.white70, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Not here yet',
              style: TextStyle(color: Colors.white54),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Yes, I am here'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    try {
      await widget.onSaveLocation(
        latitude: _liveGpsLocation!.latitude,
        longitude: _liveGpsLocation!.longitude,
        accuracyMeters: _gpsAccuracyMeters ?? 0,
        landmark: _landmarkCon.text.trim(),
      );
      if (!mounted) return;
      setState(() => _savedLocation = _liveGpsLocation);
      showAppSnack(
        context,
        _isShop
            ? 'Shop location saved! Customers can now see you on the map.'
            : 'Home/workshop location saved! Customers can now see you on the map.',
      );
    } catch (e) {
      if (mounted) {
        showAppSnack(context, 'Failed to save location: $e');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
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
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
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

  @override
  Widget build(BuildContext context) {
    final activePin = _liveGpsLocation ?? _savedLocation;
    final hasUnsavedLiveFix = _liveGpsLocation != null &&
        (_savedLocation == null ||
            _liveGpsLocation!.latitude != _savedLocation!.latitude ||
            _liveGpsLocation!.longitude != _savedLocation!.longitude);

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
              Icon(
                _isShop ? Icons.storefront : Icons.home_work_outlined,
                color: Colors.tealAccent,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _isShop
                      ? 'Shop Location (On-Site)'
                      : 'Home / Workshop Location',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _savedLocation != null
                      ? Colors.teal.withValues(alpha: 0.2)
                      : Colors.amber.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _savedLocation != null ? 'Pinned' : 'Not set',
                  style: TextStyle(
                    color: _savedLocation != null
                        ? Colors.tealAccent
                        : Colors.amberAccent,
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
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline,
                  color: Colors.tealAccent,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _isShop
                        ? 'You can only set this while physically at your repair shop. Manual map dragging is disabled so clients get your real shop address.'
                        : 'You can only set this while physically at your home or base workshop where clients will visit you.',
                    style: const TextStyle(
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
          if (activePin != null) ...[
            Container(
              height: 200,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white12),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: activePin,
                      initialZoom: 17.2,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.pinchZoom |
                            InteractiveFlag.doubleTapZoom,
                      ),
                      onMapReady: () => _mapReady = true,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: _osmUserAgent,
                        maxNativeZoom: 19,
                      ),
                      if (_gpsAccuracyMeters != null)
                        CircleLayer(
                          circles: [
                            CircleMarker(
                              point: activePin,
                              radius: _gpsAccuracyMeters!,
                              useRadiusInMeter: true,
                              color: Colors.teal.withValues(alpha: 0.18),
                              borderColor: Colors.tealAccent,
                              borderStrokeWidth: 1.5,
                            ),
                          ],
                        ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: activePin,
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
                              child: Icon(
                                _isShop ? Icons.storefront : Icons.home_work,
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
                    left: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.bg.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _gpsAccuracyMeters != null
                            ? 'Live GPS · ±${_gpsAccuracyMeters!.round()} m accuracy'
                            : 'Saved coordinates: ${activePin.latitude.toStringAsFixed(5)}, ${activePin.longitude.toStringAsFixed(5)}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _landmarkCon,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              labelText: _isShop
                  ? 'Shop Landmark / Unit / Floor (optional)'
                  : 'House / Gate / Landmark Note (optional)',
              hintText: _isShop
                  ? 'e.g., 2nd Floor, Stall 12 beside BDO'
                  : 'e.g., Blue gate across Brgy. Hall',
              labelStyle: const TextStyle(color: Colors.white60, fontSize: 13),
              hintStyle: const TextStyle(color: Colors.white30, fontSize: 13),
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: AppOutlinedButton(
                  label: _capturing
                      ? 'Detecting GPS...'
                      : (activePin == null ? 'Detect My GPS' : 'Refresh GPS'),
                  onPressed:
                      _capturing || _saving ? null : _captureCurrentOnSiteGps,
                ),
              ),
              if (hasUnsavedLiveFix || _liveGpsLocation != null) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: AppPrimaryButton(
                    label: _saving
                        ? 'Saving...'
                        : (_isShop ? 'Set Shop Here' : 'Set Location Here'),
                    onPressed: _capturing || _saving ? null : _confirmAndSave,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}