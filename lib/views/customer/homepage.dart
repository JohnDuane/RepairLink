import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/custbotnav.dart';
import 'package:repairlink/models/provider_listing.dart';
import 'package:repairlink/models/repair_record.dart';
import 'package:repairlink/service/app_service.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';
import 'package:repairlink/views/customer/notification.dart';
import 'package:repairlink/views/customer/profile.dart';
import 'package:repairlink/views/customer/provider_detail/mainpage.dart';
import 'package:repairlink/views/customer/repair_history.dart';
import 'package:repairlink/views/customer/searchpage.dart';

const String _osmUserAgent = 'com.repairlink.app';
const LatLng _defaultCenter = LatLng(7.1907, 125.4553);
const double _nearbyRadiusKm = 10.0;

class CustomerHome extends StatefulWidget {
  const CustomerHome({super.key});

  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  int _index = 0;
  int _unread = 0;
  final AppService _service = AppService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: [
            _Dashboard(service: _service),
            CustomerSearch(onBack: () => setState(() => _index = 0)),
            CustomerNotifications(
              onUnreadChanged: (n) {
                if (n != _unread) setState(() => _unread = n);
              },
            ),
            CustomerProfile(onBack: () => setState(() => _index = 0)),
          ],
        ),
      ),
      bottomNavigationBar: CustBotNav(
        currentIndex: _index,
        notificationCount: _unread,
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}

class _Dashboard extends StatefulWidget {
  final AppService service;
  const _Dashboard({required this.service});

  @override
  State<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<_Dashboard> {
  final MapController _mapController = MapController();
  late final Stream<List<ProviderListing>> _providers =
      widget.service.providersStream();

  LatLng? _userLocation;
  bool _locating = false;
  bool _mapReady = false;
  ProviderListing? _selectedPin;

  @override
  void initState() {
    super.initState();
    _tryLoadIfAlreadyPermitted();
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  String _firstName() {
    final name = FirebaseAuth.instance.currentUser?.displayName?.trim() ?? '';
    if (name.isEmpty) return 'there';
    return name.split(RegExp(r'\s+')).first;
  }

  Future<void> _tryLoadIfAlreadyPermitted() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.whileInUse ||
          perm == LocationPermission.always) {
        await _fetchPosition();
      }
    } catch (_) {}
  }

  Future<void> _promptAndEnableLocation() async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.my_location, color: Colors.teal),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Use your location?',
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
            ),
          ],
        ),
        content: const Text(
          'RepairLink uses your location to highlight nearby repair shops and '
          'technicians and show their distance on the map.',
          style: TextStyle(color: Colors.white70, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Not now', style: TextStyle(color: Colors.white54)),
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
            child: const Text('Allow location'),
          ),
        ],
      ),
    );
    if (approved != true || !mounted) return;
    await _requestLocationPermissionAndFetch();
  }

  Future<void> _requestLocationPermissionAndFetch() async {
    setState(() => _locating = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() => _locating = false);
        _showSettingsDialog(
          title: 'Location services are off',
          message:
              'Turn on GPS / Location Services in your phone settings so we can find nearby shops.',
          onOpenSettings: () => Geolocator.openLocationSettings(),
        );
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
        if (!mounted) return;
        _showSettingsDialog(
          title: 'Permission permanently denied',
          message:
              'Enable location access for RepairLink in your app settings to see nearby shops.',
          onOpenSettings: () => Geolocator.openAppSettings(),
        );
        return;
      }

      await _fetchPosition();
      if (mounted && _userLocation != null) {
        showAppSnack(context, 'Location updated. Showing nearby providers.');
      }
    } catch (e) {
      debugPrint('Location error: $e');
      if (mounted) {
        showAppSnack(context, 'Could not get your location. Try again.');
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _fetchPosition() async {
    final lastKnown = await Geolocator.getLastKnownPosition();
    if (lastKnown != null && mounted) {
      _applyUserLocation(LatLng(lastKnown.latitude, lastKnown.longitude));
    }

    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 12),
      ),
    );
    if (!mounted) return;
    _applyUserLocation(LatLng(pos.latitude, pos.longitude));
  }

  void _applyUserLocation(LatLng loc) {
    setState(() => _userLocation = loc);
    if (_mapReady) {
      _mapController.move(loc, 11.6);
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

  double? _distanceKmFor(ProviderListing p) {
    if (_userLocation != null && p.latitude != null && p.longitude != null) {
      final meters = Geolocator.distanceBetween(
        _userLocation!.latitude,
        _userLocation!.longitude,
        p.latitude!,
        p.longitude!,
      );
      return meters / 1000.0;
    }
    return p.distanceKm > 0 ? p.distanceKm : null;
  }

  bool _isNearby(ProviderListing p) {
    if (_userLocation == null) return false;
    final km = _distanceKmFor(p);
    return km != null && km <= _nearbyRadiusKm;
  }

  String _formatDistance(double km) {
    if (km < 1) return '${(km * 1000).round()} m';
    return '${km.toStringAsFixed(1)} km';
  }

  void _openProvider(ProviderListing provider) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProviderDetailPage(provider: provider),
      ),
    );
  }

  void _openFullScreenMap(List<ProviderListing> providers) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _FullScreenNearbyMap(
          userLocation: _userLocation,
          radiusKm: _nearbyRadiusKm,
          providers: providers,
          distanceFor: _distanceKmFor,
          formatDistance: _formatDistance,
          onOpenProvider: _openProvider,
          onRequestLocation: _promptAndEnableLocation,
        ),
      ),
    );
  }

  Widget _buildNearbyMapSection(List<ProviderListing> providers) {
    final pinnedProviders = providers
        .where((p) => p.latitude != null && p.longitude != null)
        .toList();

    final mapCenter = _userLocation ??
        (pinnedProviders.isNotEmpty
            ? LatLng(
                pinnedProviders.first.latitude!,
                pinnedProviders.first.longitude!,
              )
            : _defaultCenter);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.map_outlined, color: Colors.teal, size: 20),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Nearby shops & technicians map',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => _openFullScreenMap(providers),
              style: TextButton.styleFrom(
                foregroundColor: Colors.tealAccent,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(Icons.open_in_full, size: 15),
              label: const Text('Expand', style: TextStyle(fontSize: 13)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          height: 300,
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white12),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: mapCenter,
                  initialZoom: _userLocation != null ? 11.6 : 12.0,
                  onMapReady: () {
                    _mapReady = true;
                    if (_userLocation != null) {
                      _mapController.move(_userLocation!, 11.6);
                    }
                  },
                  onTap: (_, __) {
                    if (_selectedPin != null) {
                      setState(() => _selectedPin = null);
                    }
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: _osmUserAgent,
                    maxNativeZoom: 19,
                  ),
                  if (_userLocation != null)
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: _userLocation!,
                          radius: _nearbyRadiusKm * 1000,
                          useRadiusInMeter: true,
                          color: Colors.teal.withValues(alpha: 0.14),
                          borderColor: Colors.teal,
                          borderStrokeWidth: 2,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      if (_userLocation != null)
                        Marker(
                          point: _userLocation!,
                          width: 36,
                          height: 36,
                          child: const _CustomerDot(),
                        ),
                      for (final p in pinnedProviders)
                        Marker(
                          point: LatLng(p.latitude!, p.longitude!),
                          width: 44,
                          height: 44,
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedPin = p),
                            child: _ProviderPin(
                              isShop: p.type == 'Shop',
                              highlighted: _isNearby(p),
                              selected: _selectedPin?.id == p.id,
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
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.bg.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Text(
                    '${pinnedProviders.length} pinned nearby',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Material(
                  color: AppColors.bg.withValues(alpha: 0.9),
                  shape: const CircleBorder(
                    side: BorderSide(color: Colors.white12),
                  ),
                  child: IconButton(
                    icon: Icon(
                      _userLocation != null
                          ? Icons.my_location
                          : Icons.location_searching,
                      color: Colors.tealAccent,
                      size: 20,
                    ),
                    onPressed: () {
                      if (_userLocation == null) {
                        _promptAndEnableLocation();
                      } else if (_mapReady) {
                        _mapController.move(_userLocation!, 11.6);
                      }
                    },
                  ),
                ),
              ),
              if (_selectedPin != null)
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 10,
                  child: _PinPreviewCard(
                    provider: _selectedPin!,
                    distanceLabel: _distanceKmFor(_selectedPin!) != null
                        ? _formatDistance(_distanceKmFor(_selectedPin!)!)
                        : null,
                    onTap: () => _openProvider(_selectedPin!),
                    onClose: () => setState(() => _selectedPin = null),
                  ),
                ),
              if (_userLocation == null && _selectedPin == null)
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.bg.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.teal.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          color: Colors.tealAccent,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Allow location to highlight shops near you',
                            style: TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ),
                        TextButton(
                          onPressed:
                              _locating ? null : _promptAndEnableLocation,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.tealAccent,
                            minimumSize: Size.zero,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Allow',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Map data © OpenStreetMap contributors',
          style: TextStyle(color: Colors.white38, fontSize: 11),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      children: [
        Text(
          'Hi, ${_firstName()}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 36,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          "Here's your repair overview",
          style: TextStyle(color: Colors.white60, fontSize: 18),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Active repairs',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const RepairHistoryPage(),
                ),
              ),
              child: const Text(
                'See all',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        StreamBuilder<List<RepairRecord>>(
          stream: widget.service.customerActiveRepairsStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24.0),
                  child: CircularProgressIndicator(color: Colors.teal),
                ),
              );
            }
            final repairs = snapshot.data ?? [];
            if (repairs.isEmpty) {
              return const AppCard(
                child: Center(
                  child: Text(
                    'No active repairs',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              );
            }
            return Column(
              children: repairs
                  .map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _RepairCard(repair: r),
                    ),
                  )
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 24),
        StreamBuilder<List<ProviderListing>>(
          stream: _providers,
          builder: (context, snapshot) {
            final allProviders = snapshot.data ?? const <ProviderListing>[];
            return _buildNearbyMapSection(allProviders);
          },
        ),
      ],
    );
  }
}

class _RepairCard extends StatelessWidget {
  final RepairRecord repair;
  const _RepairCard({required this.repair});

  @override
  Widget build(BuildContext context) {
    final isIssue = repair.status == 'Issue';
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      repair.device,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      repair.provider,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isIssue ? Colors.transparent : AppColors.tealDark,
                  borderRadius: BorderRadius.circular(8),
                  border: isIssue ? Border.all(color: Colors.white54) : null,
                ),
                child: Text(
                  repair.status,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
            ],
          ),
          if (isIssue && repair.note != null) ...[
            const SizedBox(height: 12),
            Text(repair.note!, style: const TextStyle(color: Colors.white70)),
          ] else if (!isIssue) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: repair.progress,
                minHeight: 6,
                backgroundColor: Colors.white12,
                color: Colors.teal,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CustomerDot extends StatelessWidget {
  const _CustomerDot();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.blueAccent.withValues(alpha: 0.25),
        ),
        child: Center(
          child: Container(
            width: 13,
            height: 13,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.blueAccent,
              border: Border.all(color: Colors.white, width: 2.5),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProviderPin extends StatelessWidget {
  final bool isShop;
  final bool highlighted;
  final bool selected;

  const _ProviderPin({
    required this.isShop,
    required this.highlighted,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = selected
        ? Colors.amber
        : highlighted
            ? Colors.teal
            : AppColors.card;

    return AnimatedScale(
      scale: selected ? 1.18 : 1.0,
      duration: const Duration(milliseconds: 150),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: bgColor,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          isShop ? Icons.storefront : Icons.build,
          color: selected ? Colors.black : Colors.white,
          size: 20,
        ),
      ),
    );
  }
}

class _PinPreviewCard extends StatelessWidget {
  final ProviderListing provider;
  final String? distanceLabel;
  final VoidCallback onTap;
  final VoidCallback onClose;

  const _PinPreviewCard({
    required this.provider,
    required this.distanceLabel,
    required this.onTap,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final subtitleParts = <String>[
      provider.type,
      if (distanceLabel != null) distanceLabel!,
      if (provider.locationLandmark.isNotEmpty)
        provider.locationLandmark
      else if (provider.specialty.isNotEmpty)
        provider.specialty,
    ];

    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(14),
      elevation: 6,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.teal.withValues(alpha: 0.6)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                ),
                clipBehavior: Clip.antiAlias,
                child: (provider.imageUrl != null &&
                        provider.imageUrl!.isNotEmpty)
                    ? Image.network(
                        provider.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.storefront,
                          color: Colors.teal,
                        ),
                      )
                    : Icon(
                        provider.type == 'Shop'
                            ? Icons.storefront
                            : Icons.build,
                        color: Colors.teal,
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      provider.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitleParts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'View',
                style: TextStyle(
                  color: Colors.tealAccent,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close, color: Colors.white54, size: 18),
                padding: const EdgeInsets.only(left: 4),
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FullScreenNearbyMap extends StatefulWidget {
  final LatLng? userLocation;
  final double radiusKm;
  final List<ProviderListing> providers;
  final double? Function(ProviderListing) distanceFor;
  final String Function(double) formatDistance;
  final ValueChanged<ProviderListing> onOpenProvider;
  final Future<void> Function() onRequestLocation;

  const _FullScreenNearbyMap({
    required this.userLocation,
    required this.radiusKm,
    required this.providers,
    required this.distanceFor,
    required this.formatDistance,
    required this.onOpenProvider,
    required this.onRequestLocation,
  });

  @override
  State<_FullScreenNearbyMap> createState() => _FullScreenNearbyMapState();
}

class _FullScreenNearbyMapState extends State<_FullScreenNearbyMap> {
  final _controller = MapController();
  ProviderListing? _selected;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pinned = widget.providers
        .where((p) => p.latitude != null && p.longitude != null)
        .toList();

    final center = widget.userLocation ??
        (pinned.isNotEmpty
            ? LatLng(pinned.first.latitude!, pinned.first.longitude!)
            : _defaultCenter);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        foregroundColor: Colors.white,
        title: const Text('Nearby map'),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _controller,
            options: MapOptions(
              initialCenter: center,
              initialZoom: 12.5,
              onTap: (_, __) => setState(() => _selected = null),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: _osmUserAgent,
                maxNativeZoom: 19,
              ),
              if (widget.userLocation != null)
                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: widget.userLocation!,
                      radius: widget.radiusKm * 1000,
                      useRadiusInMeter: true,
                      color: Colors.teal.withValues(alpha: 0.14),
                      borderColor: Colors.teal,
                      borderStrokeWidth: 2,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  if (widget.userLocation != null)
                    Marker(
                      point: widget.userLocation!,
                      width: 36,
                      height: 36,
                      child: const _CustomerDot(),
                    ),
                  for (final p in pinned)
                    Marker(
                      point: LatLng(p.latitude!, p.longitude!),
                      width: 44,
                      height: 44,
                      child: GestureDetector(
                        onTap: () => setState(() => _selected = p),
                        child: _ProviderPin(
                          isShop: p.type == 'Shop',
                          highlighted: true,
                          selected: _selected?.id == p.id,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          if (_selected != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: SafeArea(
                child: _PinPreviewCard(
                  provider: _selected!,
                  distanceLabel: widget.distanceFor(_selected!) != null
                      ? widget.formatDistance(widget.distanceFor(_selected!)!)
                      : null,
                  onTap: () => widget.onOpenProvider(_selected!),
                  onClose: () => setState(() => _selected = null),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        onPressed: () {
          if (widget.userLocation != null) {
            _controller.move(widget.userLocation!, 13.0);
          } else {
            widget.onRequestLocation();
          }
        },
        child: const Icon(Icons.my_location),
      ),
    );
  }
}