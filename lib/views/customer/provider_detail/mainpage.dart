import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:repairlink/components/common/app_dashed_button.dart';
import 'package:repairlink/data/dummy_data.dart' show shopTechnicianNames;
import 'package:repairlink/models/provider_listing.dart';
import 'package:repairlink/service/app_service.dart';

const String _osmUserAgent = 'com.repairlink.app';

class ProviderDetailPage extends StatefulWidget {
  final ProviderListing provider;

  const ProviderDetailPage({
    super.key,
    required this.provider,
  });

  @override
  State<ProviderDetailPage> createState() => _ProviderDetailPageState();
}

class _ProviderDetailPageState extends State<ProviderDetailPage> {
  final _deviceController = TextEditingController();
  final _quoteController = TextEditingController();
  final AppService _service = AppService();

  bool _isFavorite = false;
  bool _isSubmitting = false;
  bool _aboutExpanded = false;

  static const int _maxPhotos = 6;
  final List<({XFile file, Uint8List bytes})> _photos = [];

  String get _description {
    final text = widget.provider.description?.trim() ?? '';
    return text.isEmpty ? 'No description yet.' : text;
  }

  // Colors
  static const Color _background = Color(0xFF121212);
  static const Color _card = Color(0xFF1B1B1B);
  static const Color _surface = Color(0xFF193333);
  static const Color _teal = Colors.teal;

  // Spacing
  static const double _hPad = 16;
  static const double _gap = 18;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  @override
  void dispose() {
    _deviceController.dispose();
    _quoteController.dispose();
    super.dispose();
  }

  Future<void> _loadSaved() async {
    try {
      final saved = await _service.isProviderSaved(widget.provider.id);
      if (mounted) setState(() => _isFavorite = saved);
    } catch (_) {
      // Leave the heart empty if the lookup fails.
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _card,
        ),
      );
  }

  Future<void> _pickPhotos() async {
    final room = _maxPhotos - _photos.length;
    if (room <= 0) return;

    try {
      final picked = await ImagePicker().pickMultiImage(
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (picked.isEmpty) return;

      final added = <({XFile file, Uint8List bytes})>[];
      for (final file in picked.take(room)) {
        added.add((file: file, bytes: await file.readAsBytes()));
      }
      if (!mounted) return;
      setState(() => _photos.addAll(added));

      if (picked.length > room) {
        _showMessage('You can attach up to $_maxPhotos photos.');
      }
    } catch (e) {
      debugPrint('Pick photos error: $e');
      _showMessage('Could not open your photos.');
    }
  }

  Future<void> _requestQuotation() async {
    final device = _deviceController.text.trim();
    final description = _quoteController.text.trim();

    if (device.isEmpty) {
      _showMessage('Please enter the device you want repaired.');
      return;
    }
    if (description.isEmpty) {
      _showMessage('Please describe your repair concern.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    try {
      await _service.createQuoteRequest(
        providerId: widget.provider.id,
        providerName: widget.provider.name,
        device: device,
        issue: description,
        photos: [for (final p in _photos) p.file],
      );

      if (!mounted) return;
      _deviceController.clear();
      _quoteController.clear();
      setState(() => _photos.clear());
      _showMessage('Quotation request sent.');
    } catch (e) {
      debugPrint('Quote request error: $e');
      _showMessage('Could not send your request. Try again.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _toggleFavorite() async {
    final next = !_isFavorite;
    setState(() => _isFavorite = next);

    try {
      await _service.setProviderSaved(widget.provider.id, next);
      _showMessage(next ? 'Added to favorites.' : 'Removed from favorites.');
    } catch (e) {
      // Undo the heart if saving failed.
      if (mounted) setState(() => _isFavorite = !next);
      _showMessage('Could not update favorites. Try again.');
    }
  }

  void _openMoreOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 16),
              _MoreOption(
                icon: Icons.flag_outlined,
                title: 'Report this shop',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showMessage('Report feature coming soon.');
                },
              ),
              _MoreOption(
                icon: Icons.info_outline,
                title: 'About this shop',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showMessage('Shop information coming soon.');
                },
              ),
              _MoreOption(
                icon: Icons.block_outlined,
                title: 'Block this shop',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showMessage('Block feature coming soon.');
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  void _openFullScreenMap(LatLng point) {
    final address = widget.provider.address ?? '';
    final city = widget.provider.city ?? '';
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _FullScreenProviderMap(
          providerName: widget.provider.name,
          point: point,
          address: address,
          city: city,
          distanceKm: widget.provider.distanceKm,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final isShop = provider.type == 'Shop';

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Column(
          children: [
            // Header stays pinned; everything below scrolls.
            _buildHeader(),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(_hPad, 4, _hPad, 32),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ProviderImage(imageUrl: provider.imageUrl),
                    const SizedBox(height: _gap),

                    _buildProviderInformation(provider, isShop),
                    const SizedBox(height: _gap),

                    _buildQuotationCard(),
                    const SizedBox(height: _gap + 4),

                    _buildActionButtons(),
                    const SizedBox(height: _gap + 4),

                    if (isShop)
                      _buildTechnicians()
                    else
                      _buildIndependentTechnician(),

                    const SizedBox(height: _gap),
                    const Divider(color: Colors.white12, height: 1),
                    const SizedBox(height: _gap),

                    _buildAbout(isShop),
                    const SizedBox(height: _gap),
                    const Divider(color: Colors.white12, height: 1),
                    const SizedBox(height: _gap),

                    _buildLocation(),

                    // Add more sections here — they'll scroll with the page.
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: Colors.white, size: 26),
          ),
          Expanded(
            child: Text(
              widget.provider.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          // Balances the back button so the title stays centered.
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildProviderInformation(ProviderListing provider, bool isShop) {
    const metaStyle = TextStyle(color: Colors.white70, fontSize: 14);
    const dot =
        Text(' · ', style: TextStyle(color: Colors.white54, fontSize: 14));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          provider.name,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (provider.verified) ...[
              const Icon(Icons.verified_outlined, color: _teal, size: 16),
              const SizedBox(width: 4),
              Text(
                isShop ? 'Verified shop' : 'Verified technician',
                style: const TextStyle(color: _teal, fontSize: 14),
              ),
              dot,
            ],
            const Icon(Icons.star, color: Colors.amber, size: 16),
            const SizedBox(width: 4),
            Text(
              provider.rating > 0 ? provider.rating.toStringAsFixed(1) : 'New',
              style: metaStyle,
            ),
            if (provider.distanceKm > 0) ...[
              dot,
              Text('${provider.distanceKm} km', style: metaStyle),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(
          provider.specialty,
          style: const TextStyle(color: Colors.white54, fontSize: 14),
        ),
      ],
    );
  }

  Widget _fieldLabel(String text) {
    return Text(
      text,
      style: const TextStyle(color: Colors.white54, fontSize: 13),
    );
  }

  InputDecoration _quoteInputDecoration(String hint) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Colors.white12),
    );

    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white38, fontSize: 15),
      filled: true,
      fillColor: _surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: border,
      border: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: _teal),
      ),
    );
  }

  Widget _buildQuotationCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _teal, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Request a quotation',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),

          _fieldLabel('Device'),
          const SizedBox(height: 6),
          TextField(
            controller: _deviceController,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            style: const TextStyle(color: Colors.white, fontSize: 15),
            decoration: _quoteInputDecoration('e.g. Phones, Tablets, etc...'),
          ),
          const SizedBox(height: 14),

          _fieldLabel("What's wrong?"),
          const SizedBox(height: 6),
          TextField(
            controller: _quoteController,
            minLines: 3,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(color: Colors.white, fontSize: 15),
            decoration: _quoteInputDecoration('Describe your repair concern'),
          ),
          const SizedBox(height: 12),

          if (_photos.isNotEmpty) ...[
            SizedBox(
              height: 72,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _photos.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) => _PhotoThumb(
                  bytes: _photos[i].bytes,
                  onRemove: _isSubmitting
                      ? () {}
                      : () => setState(() => _photos.removeAt(i)),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (_photos.length < _maxPhotos)
            AppDashedButton(
              onTap: _isSubmitting ? () {} : _pickPhotos,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.photo_camera_outlined,
                      color: Colors.white54, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    _photos.isEmpty
                        ? 'Add photos'
                        : 'Add more (${_photos.length}/$_maxPhotos)',
                    style:
                        const TextStyle(color: Colors.white54, fontSize: 15),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton(
              onPressed: _isSubmitting ? null : _requestQuotation,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white24),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _teal,
                      ),
                    )
                  : const Text(
                      'Send request',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: _DetailAction(
            icon: _isFavorite ? Icons.favorite : Icons.favorite_border,
            iconColor: _isFavorite ? Colors.redAccent : Colors.teal,
            label: 'Favorite',
            onTap: _toggleFavorite,
          ),
        ),
        Expanded(
          child: _DetailAction(
            icon: Icons.more_horiz,
            label: 'More',
            onTap: _openMoreOptions,
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 17,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildTechnicians() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Technicians at this shop'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 12,
          children: [
            for (final name in shopTechnicianNames) _TechnicianItem(name: name),
          ],
        ),
      ],
    );
  }

  Widget _buildIndependentTechnician() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Independent technician'),
        const SizedBox(height: 12),
        _TechnicianItem(name: widget.provider.name),
      ],
    );
  }

  Widget _buildAbout(bool isShop) {
    const textStyle = TextStyle(
      color: Colors.white70,
      fontSize: 15,
      height: 1.45,
    );
    final provider = widget.provider;
    final warranty = provider.warranty ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(isShop ? 'About this shop' : 'About this technician'),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            // Only show "Read more" when the text is longer than 3 lines.
            final painter = TextPainter(
              text: TextSpan(text: _description, style: textStyle),
              maxLines: 3,
              textDirection: TextDirection.ltr,
            )..layout(maxWidth: constraints.maxWidth);
            final overflows = painter.didExceedMaxLines;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _description,
                  style: textStyle,
                  maxLines: _aboutExpanded ? null : 3,
                  overflow: _aboutExpanded
                      ? TextOverflow.visible
                      : TextOverflow.ellipsis,
                ),
                if (overflows) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () =>
                        setState(() => _aboutExpanded = !_aboutExpanded),
                    child: Text(
                      _aboutExpanded ? 'Show less' : 'Read more',
                      style: const TextStyle(
                        color: _teal,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (provider.daysLabel.isNotEmpty)
              _InfoChip(label: provider.daysLabel),
            if (provider.hoursLabel.isNotEmpty)
              _InfoChip(label: provider.hoursLabel),
            if (warranty.isNotEmpty)
              _InfoChip(
                label: warranty == 'No warranty'
                    ? warranty
                    : '$warranty warranty',
              ),
            if (provider.homeService) const _InfoChip(label: 'Home service'),
          ],
        ),
      ],
    );
  }

  Widget _buildLocation() {
    final address = widget.provider.address ?? '';
    final city = widget.provider.city ?? '';
    final distance = widget.provider.distanceKm;
    final lat = widget.provider.latitude;
    final lng = widget.provider.longitude;
    final pin = (lat != null && lng != null) ? LatLng(lat, lng) : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Location'),
        const SizedBox(height: 12),

        _ProviderLocationMap(
          point: pin,
          onTap: pin == null ? null : () => _openFullScreenMap(pin),
        ),

        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    address.isEmpty ? 'No address added' : address,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (city.isNotEmpty) city,
                      if (distance > 0) '$distance km from you',
                    ].join(' · '),
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: pin != null
                  ? () => _openFullScreenMap(pin)
                  : () => _showMessage('Exact map pin not set yet.'),
              icon: const Icon(Icons.directions_outlined, size: 18),
              label: const Text('View map'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white24),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// Square shop image with placeholder and error handling.
class _ProviderImage extends StatelessWidget {
  final String? imageUrl;

  const _ProviderImage({this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;

    return AspectRatio(
      aspectRatio: 16 / 8,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF193333),
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: url == null || url.isEmpty
            ? const _ImagePlaceholder()
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const _ImagePlaceholder(),
                loadingBuilder: (_, child, progress) =>
                    progress == null ? child : const _ImagePlaceholder(),
              ),
      ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.image_outlined, color: Colors.teal, size: 40),
          SizedBox(height: 8),
          Text(
            'Shop pubmat',
            style: TextStyle(color: Colors.white70, fontSize: 15),
          ),
        ],
      ),
    );
  }
}

// Reusable action button.
class _DetailAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color iconColor;

  const _DetailAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor = Colors.teal,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: Color(0xFF193333),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 26),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

// Reusable technician avatar.
class _TechnicianItem extends StatelessWidget {
  final String name;

  const _TechnicianItem({required this.name});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF193333),
              border: Border.all(color: Colors.teal, width: 1.5),
            ),
            child:
                const Icon(Icons.person_outline, color: Colors.teal, size: 28),
          ),
          const SizedBox(height: 6),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

// Reusable option for the More bottom sheet.
class _MoreOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _MoreOption({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: Colors.white70),
      title: Text(
        title,
        style: const TextStyle(color: Colors.white, fontSize: 15),
      ),
      trailing: const Icon(Icons.chevron_right, color: Colors.white38),
      onTap: onTap,
    );
  }
}

// Small rounded chip for the opening days and hours.
class _InfoChip extends StatelessWidget {
  final String label;

  const _InfoChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF193333),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white70, fontSize: 13),
      ),
    );
  }
}

// Real OpenStreetMap preview of the provider's pinned location (160px height).
class _ProviderLocationMap extends StatelessWidget {
  final LatLng? point;
  final VoidCallback? onTap;

  const _ProviderLocationMap({
    required this.point,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (point == null) {
      return Container(
        height: 160,
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFF1B1B1B),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.location_off_outlined,
                  color: Colors.white38, size: 32),
              SizedBox(height: 8),
              Text(
                'Exact map pin not set yet',
                style: TextStyle(color: Colors.white54, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 160,
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFF1B1B1B),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: point!,
                initialZoom: 15.0,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.none,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: _osmUserAgent,
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: point!,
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
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF121212).withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white12),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.open_in_full,
                      size: 13,
                      color: Colors.tealAccent,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Expand',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Full-screen interactive map viewer for inspecting the provider's location.
class _FullScreenProviderMap extends StatefulWidget {
  final String providerName;
  final LatLng point;
  final String address;
  final String city;
  final double distanceKm;

  const _FullScreenProviderMap({
    required this.providerName,
    required this.point,
    required this.address,
    required this.city,
    required this.distanceKm,
  });

  @override
  State<_FullScreenProviderMap> createState() => _FullScreenProviderMapState();
}

class _FullScreenProviderMapState extends State<_FullScreenProviderMap> {
  final _mapController = MapController();

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      if (widget.city.isNotEmpty) widget.city,
      if (widget.distanceKm > 0) '${widget.distanceKm} km from you',
    ].join(' · ');

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF121212),
        foregroundColor: Colors.white,
        title: Text(
          widget.providerName.isNotEmpty
              ? '${widget.providerName} location'
              : 'Provider location',
        ),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: widget.point,
              initialZoom: 15.5,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: _osmUserAgent,
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: widget.point,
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

          // Recenter button
          Positioned(
            right: 16,
            bottom: 110,
            child: FloatingActionButton(
              heroTag: 'provider_detail_recenter',
              backgroundColor: const Color(0xFF1B1B1B),
              foregroundColor: Colors.tealAccent,
              onPressed: () => _mapController.move(widget.point, 15.5),
              child: const Icon(Icons.center_focus_strong),
            ),
          ),

          // Address card at bottom
          Positioned(
            left: 16,
            right: 16,
            bottom: 20,
            child: SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF1B1B1B),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.place_outlined,
                        color: Colors.tealAccent, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.address.isEmpty
                                ? widget.providerName
                                : widget.address,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (subtitle.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoThumb extends StatelessWidget {
  final Uint8List bytes;
  final VoidCallback onRemove;

  const _PhotoThumb({required this.bytes, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 72,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(bytes, width: 72, height: 72, fit: BoxFit.cover),
          ),
          Positioned(
            top: 2,
            right: 2,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 14, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}