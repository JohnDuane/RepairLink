import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_chips.dart';
import 'package:repairlink/components/common/app_inputs.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/components/custseacards.dart';
import 'package:repairlink/data/dummy_data.dart' show categoriesCollection;
import 'package:repairlink/models/provider_listing.dart';
import 'package:repairlink/service/app_service.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';
import 'package:repairlink/views/customer/provider_detail/mainpage.dart';

const String _osmUserAgent = 'com.repairlink.app';

class CustomerSearch extends StatefulWidget {
  final VoidCallback? onBack;
  const CustomerSearch({super.key, this.onBack});

  @override
  State<CustomerSearch> createState() => _CustomerSearchState();
}

class _CustomerSearchState extends State<CustomerSearch> {
  final _searchCon = TextEditingController();
  final AppService _service = AppService();
  late final Stream<List<ProviderListing>> _providers =
      _service.providersStream();

  String _filter = 'All';
  String? _category;
  LatLng? _userLocation;
  bool _locating = false;
  bool _radiusFilterActive = true;
  double _radiusKm = 10.0;

  @override
  void initState() {
    super.initState();
    _tryLoadIfAlreadyPermitted();
  }

  @override
  void dispose() {
    _searchCon.dispose();
    super.dispose();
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
          'technicians and show their distance.',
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

  List<ProviderListing> _filtered(List<ProviderListing> all) {
    final query = _searchCon.text.trim().toLowerCase();
    final list = all.where((provider) {
      if (_filter == 'Shops' && provider.type != 'Shop') return false;
      if (_filter == 'Technicians' && provider.type != 'Technician') {
        return false;
      }
      if (_category != null && !provider.categories.contains(_category)) {
        return false;
      }
      if (_userLocation != null && _radiusFilterActive) {
        final km = _distanceKmFor(provider);
        if (km != null && km > _radiusKm) return false;
      }
      if (query.isEmpty) return true;
      return provider.name.toLowerCase().contains(query) ||
          provider.specialty.toLowerCase().contains(query);
    }).toList();

    if (_userLocation != null) {
      list.sort((a, b) {
        final da = _distanceKmFor(a) ?? double.infinity;
        final db = _distanceKmFor(b) ?? double.infinity;
        return da.compareTo(db);
      });
    }
    return list;
  }

  String _formatDistance(double km) {
    if (km < 1) return '${(km * 1000).round()} m';
    return '${km.toStringAsFixed(1)} km';
  }

  String _meta(ProviderListing p) {
    final km = _distanceKmFor(p);
    final parts = <String>[
      p.type,
      if (p.rating > 0) p.rating.toStringAsFixed(1),
      if (km != null) _formatDistance(km),
    ];
    return parts.join(' · ');
  }

  void _openProvider(ProviderListing provider) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProviderDetailPage(provider: provider),
      ),
    );
  }

  Future<void> _pickCategory() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: Text(
                    'Categories',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                ListTile(
                  title: const Text(
                    'All categories',
                    style: TextStyle(color: Colors.white),
                  ),
                  trailing: _category == null
                      ? const Icon(Icons.check, color: Colors.teal)
                      : null,
                  onTap: () => Navigator.pop(context, ''),
                ),
                for (final category in categoriesCollection)
                  ListTile(
                    title: Text(
                      category,
                      style: const TextStyle(color: Colors.white),
                    ),
                    trailing: _category == category
                        ? const Icon(Icons.check, color: Colors.teal)
                        : null,
                    onTap: () => Navigator.pop(context, category),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (picked == null) return;
    setState(() => _category = picked.isEmpty ? null : picked);
  }

  Future<void> _openLocationRadiusSheet(List<ProviderListing> providers) async {
    if (_userLocation == null) {
      await _promptAndEnableLocation();
    }
    if (_userLocation == null || !mounted) return;

    final result = await showModalBottomSheet<({double radius, bool active})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _LocationRadiusSheet(
        userLocation: _userLocation!,
        initialRadiusKm: _radiusKm,
        initialActive: _radiusFilterActive,
        providers: providers,
        onRefreshLocation: _requestLocationPermissionAndFetch,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _radiusKm = result.radius;
      _radiusFilterActive = result.active;
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ProviderListing>>(
      stream: _providers,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState == ConnectionState.waiting;
        final allProviders = snapshot.data ?? const <ProviderListing>[];
        final results = _filtered(allProviders);

        return CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                    child: Row(
                      children: [
                        if (widget.onBack != null || Navigator.canPop(context))
                          IconButton(
                            icon: const Icon(
                              Icons.arrow_back,
                              color: Colors.white,
                            ),
                            onPressed:
                                widget.onBack ?? () => Navigator.pop(context),
                          ),
                        const SizedBox(width: 4),
                        const Expanded(
                          child: Text(
                            'Search',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Location radius',
                          icon: const Icon(Icons.tune, color: Colors.white),
                          onPressed: () =>
                              _openLocationRadiusSheet(allProviders),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: AppSearchField(
                      controller: _searchCon,
                      hint: 'Search repairs or shops',
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        for (final filter in const [
                          'All',
                          'Shops',
                          'Technicians',
                        ]) ...[
                          AppFilterChip(
                            label: filter,
                            selected: _filter == filter,
                            onTap: () => setState(() => _filter = filter),
                          ),
                          const SizedBox(width: 8),
                        ],
                        AppFilterChip(
                          label: _category ?? 'Categories',
                          selected: _category != null,
                          trailingIcon: Icons.expand_more,
                          onTap: _pickCategory,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _LocationBanner(
                      hasLocation: _userLocation != null,
                      locating: _locating,
                      radiusKm: _radiusKm,
                      radiusActive: _radiusFilterActive,
                      nearbyCount: results.length,
                      onEnableTap: _promptAndEnableLocation,
                      onChangeRadiusTap: () =>
                          _openLocationRadiusSheet(allProviders),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
            if (loading)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: CircularProgressIndicator(color: Colors.teal),
                  ),
                ),
              )
            else if (snapshot.hasError)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: EmptyState(
                    icon: Icons.error_outline,
                    title: 'Could not load listings',
                    subtitle: '${snapshot.error}',
                  ),
                ),
              )
            else if (results.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: EmptyState(
                    icon: Icons.storefront_outlined,
                    title: 'No listings found in this area',
                    subtitle: _userLocation != null && _radiusFilterActive
                        ? 'Try increasing your search radius or clearing filters.'
                        : 'Try a different search or filter.',
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.62,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final provider = results[index];
                      return CustSearchCard(
                        name: provider.name,
                        specialty: provider.specialty,
                        meta: _meta(provider),
                        imageUrl: provider.imageUrl,
                        onTap: () => _openProvider(provider),
                      );
                    },
                    childCount: results.length,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _LocationBanner extends StatelessWidget {
  final bool hasLocation;
  final bool locating;
  final double radiusKm;
  final bool radiusActive;
  final int nearbyCount;
  final VoidCallback onEnableTap;
  final VoidCallback onChangeRadiusTap;

  const _LocationBanner({
    required this.hasLocation,
    required this.locating,
    required this.radiusKm,
    required this.radiusActive,
    required this.nearbyCount,
    required this.onEnableTap,
    required this.onChangeRadiusTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: locating
          ? null
          : (hasLocation ? onChangeRadiusTap : onEnableTap),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: hasLocation
              ? Colors.teal.withValues(alpha: 0.14)
              : AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasLocation
                ? Colors.teal.withValues(alpha: 0.5)
                : Colors.white12,
          ),
        ),
        child: Row(
          children: [
            if (locating)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.tealAccent,
                ),
              )
            else
              Icon(
                hasLocation ? Icons.location_on : Icons.my_location_outlined,
                color: Colors.tealAccent,
                size: 18,
              ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                locating
                    ? 'Getting your location...'
                    : hasLocation
                        ? (radiusActive
                            ? 'Nearby · Within ${radiusKm.round()} km ($nearbyCount)'
                            : 'Your location · Any distance ($nearbyCount)')
                        : 'Enable location to find nearby shops',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Text(
              hasLocation ? 'Change' : 'Allow',
              style: const TextStyle(
                color: Colors.tealAccent,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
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

class _LocationRadiusSheet extends StatefulWidget {
  final LatLng userLocation;
  final double initialRadiusKm;
  final bool initialActive;
  final List<ProviderListing> providers;
  final Future<void> Function() onRefreshLocation;

  const _LocationRadiusSheet({
    required this.userLocation,
    required this.initialRadiusKm,
    required this.initialActive,
    required this.providers,
    required this.onRefreshLocation,
  });

  @override
  State<_LocationRadiusSheet> createState() => _LocationRadiusSheetState();
}

class _LocationRadiusSheetState extends State<_LocationRadiusSheet> {
  final _sheetMapCon = MapController();
  late double _radiusKm = widget.initialRadiusKm;
  late bool _active = widget.initialActive;
  bool _sheetMapReady = false;

  double _zoomFor(double km) {
    if (km <= 2) return 13.6;
    if (km <= 5) return 12.4;
    if (km <= 10) return 11.4;
    if (km <= 25) return 10.1;
    return 9.0;
  }

  void _updateRadius(double km) {
    setState(() {
      _radiusKm = km;
      _active = true;
    });
    if (_sheetMapReady) {
      _sheetMapCon.move(widget.userLocation, _zoomFor(km));
    }
  }

  @override
  void dispose() {
    _sheetMapCon.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pinned = widget.providers
        .where((p) => p.latitude != null && p.longitude != null)
        .toList();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Search location & radius',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () async {
                    await widget.onRefreshLocation();
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.tealAccent,
                  ),
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Refresh GPS'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              height: 200,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white12),
              ),
              clipBehavior: Clip.antiAlias,
              child: FlutterMap(
                mapController: _sheetMapCon,
                options: MapOptions(
                  initialCenter: widget.userLocation,
                  initialZoom: _zoomFor(_radiusKm),
                  onMapReady: () => _sheetMapReady = true,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: _osmUserAgent,
                    maxNativeZoom: 19,
                  ),
                  if (_active)
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: widget.userLocation,
                          radius: _radiusKm * 1000,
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
                        point: widget.userLocation,
                        width: 30,
                        height: 30,
                        child: const _CustomerDot(),
                      ),
                      for (final p in pinned)
                        Marker(
                          point: LatLng(p.latitude!, p.longitude!),
                          width: 28,
                          height: 28,
                          child: _ProviderPin(
                            isShop: p.type == 'Shop',
                            highlighted: true,
                            selected: false,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Distance radius',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
                Text(
                  _active ? '${_radiusKm.round()} km' : 'Any distance',
                  style: const TextStyle(
                    color: Colors.tealAccent,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            Slider(
              value: _radiusKm,
              min: 2,
              max: 50,
              divisions: 24,
              activeColor: Colors.teal,
              inactiveColor: Colors.white24,
              onChanged: _updateRadius,
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final km in const [3.0, 5.0, 10.0, 25.0])
                  IntrinsicWidth(
                    child: SizedBox(
                      height: 34,
                      child: AppFilterChip(
                        label: '${km.round()} km',
                        selected: _active && _radiusKm.round() == km.round(),
                        onTap: () => _updateRadius(km),
                      ),
                    ),
                  ),
                IntrinsicWidth(
                  child: SizedBox(
                    height: 34,
                    child: AppFilterChip(
                      label: 'Any',
                      selected: !_active,
                      onTap: () => setState(() => _active = false),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: AppOutlinedButton(
                    label: 'Cancel',
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppPrimaryButton(
                    label: 'Apply',
                    onPressed: () => Navigator.pop(
                      context,
                      (radius: _radiusKm, active: _active),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}