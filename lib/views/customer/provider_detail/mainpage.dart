import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:repairlink/models/provider_listing.dart';

import 'package:repairlink/data/dummy_data.dart';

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

  bool _isFavorite = false;
  bool _isSaved = false;
  bool _isSubmitting = false;
  bool _aboutExpanded = false;

  

  String get _description =>
      '${widget.provider.name} repairs phones, laptops, and tablets, from '
      'cracked screens to battery and charging port replacements. Every '
      'repair comes with a 30-day warranty. Walk-ins are welcome.';

  // Colors
  static const Color _background = Color(0xFF121212);
  static const Color _card = Color(0xFF1B1B1B);
  static const Color _surface = Color(0xFF193333);
  static const Color _teal = Colors.teal;

  // Spacing
  static const double _hPad = 16;
  static const double _gap = 18;

  @override
  void dispose() {
    _deviceController.dispose();
    _quoteController.dispose();
    super.dispose();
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

  Future<void> _requestQuotation() async {
    final description = _quoteController.text.trim();

    if (_deviceController.text.trim().isEmpty) {
      _showMessage('Please enter the device you want repaired.');
      return;
    }

    if (description.isEmpty) {
      _showMessage('Please describe your repair concern.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    // TODO: Connect this to the quotation request service.
    await Future.delayed(const Duration(milliseconds: 500));

    if (!mounted) return;

    setState(() => _isSubmitting = false);
    _deviceController.clear();
    _quoteController.clear();
    _showMessage('Quotation request UI completed. Firebase integration pending.');
  }

  void _toggleFavorite() {
    setState(() => _isFavorite = !_isFavorite);
    _showMessage(_isFavorite ? 'Added to favorites.' : 'Removed from favorites.');
  }

  void _toggleSave() {
    setState(() => _isSaved = !_isSaved);
    _showMessage(_isSaved ? 'Shop saved.' : 'Shop removed from saved items.');
  }

  void _shareShop() {
    // Placeholder until a share service is integrated.
    Clipboard.setData(ClipboardData(text: widget.provider.name));
    _showMessage('Shop name copied to clipboard.');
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

                    if (isShop) _buildTechnicians() else _buildIndependentTechnician(),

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
          IconButton(
            onPressed: _toggleFavorite,
            icon: Icon(
              _isFavorite ? Icons.favorite : Icons.favorite_border,
              color: _isFavorite ? Colors.redAccent : Colors.white,
              size: 26,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProviderInformation(ProviderListing provider, bool isShop) {
    const metaStyle = TextStyle(color: Colors.white70, fontSize: 14);
    const dot = Text(' · ', style: TextStyle(color: Colors.white54, fontSize: 14));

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
            if (isShop) ...[
              const Icon(Icons.verified_outlined, color: _teal, size: 16),
              const SizedBox(width: 4),
              const Text(
                'Verified shop',
                style: TextStyle(color: _teal, fontSize: 14),
              ),
              dot,
            ],
            const Icon(Icons.star, color: Colors.amber, size: 16),
            const SizedBox(width: 4),
            Text(provider.rating.toStringAsFixed(1), style: metaStyle),
            dot,
            Text('${provider.distanceKm} km', style: metaStyle),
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

          // TODO: connect to image_picker + Cloudinary upload.
          _DashedButton(
            onTap: () => _showMessage('Photo upload coming soon.'),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.photo_camera_outlined,
                    color: Colors.white54, size: 18),
                SizedBox(width: 8),
                Text(
                  'Add a photo',
                  style: TextStyle(color: Colors.white54, fontSize: 15),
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
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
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
            icon: Icons.chat_bubble_outline,
            label: 'Message',
            onTap: () => _showMessage('Messaging feature coming soon.'),
          ),
        ),
        Expanded(
          child: _DetailAction(
            icon: _isSaved ? Icons.bookmark : Icons.bookmark_border,
            label: _isSaved ? 'Saved' : 'Save',
            onTap: _toggleSave,
          ),
        ),
        Expanded(
          child: _DetailAction(
            icon: Icons.share_outlined,
            label: 'Share',
            onTap: _shareShop,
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
        const Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _InfoChip(label: providerOpenDays),
            _InfoChip(label: providerOpenHours),
          ],
        ),
      ],
    );
  }

  Widget _buildLocation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Location'),
        const SizedBox(height: 12),

        // TODO: replace _MapPlaceholder with the Leaflet map (flutter_map).
        // Keep the same 160px height so the layout doesn't change.
        const _MapPlaceholder(),

        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    providerAddress,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$providerCity · ${widget.provider.distanceKm} km from you',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: () => _showMessage('Directions coming soon.'),
              icon: const Icon(Icons.directions_outlined, size: 18),
              label: const Text('Directions'),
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

  const _DetailAction({
    required this.icon,
    required this.label,
    required this.onTap,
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
              child: Icon(icon, color: Colors.teal, size: 26),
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
            child: const Icon(Icons.person_outline, color: Colors.teal, size: 28),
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

// Temporary map stand-in. Swap this widget for the Leaflet map later.
class _MapPlaceholder extends StatelessWidget {
  const _MapPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 160,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF162626),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(child: CustomPaint(painter: _MapPainter())),
          const Padding(
            padding: EdgeInsets.only(bottom: 18),
            child: Icon(Icons.location_on, color: Colors.teal, size: 40),
          ),
        ],
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    Paint line(double width, double alpha) => Paint()
      ..color = Colors.teal.withValues(alpha: alpha)
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;

    // Main roads
    canvas.drawLine(Offset(-10, h * 0.78), Offset(w + 10, h * 0.30), line(9, 0.30));
    canvas.drawLine(Offset(w * 0.22, -10), Offset(w * 0.40, h + 10), line(7, 0.26));

    // Side streets
    canvas.drawLine(Offset(-10, h * 0.20), Offset(w + 10, h * 0.12), line(3, 0.22));
    canvas.drawLine(Offset(-10, h * 0.95), Offset(w + 10, h * 0.88), line(3, 0.22));
    canvas.drawLine(Offset(w * 0.72, -10), Offset(w * 0.78, h + 10), line(3, 0.20));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Dashed-border button used for "Add a photo".
class _DashedButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;

  const _DashedButton({required this.child, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: double.infinity,
          height: 46,
          child: child,
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.teal.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(10),
    ).deflate(0.6);

    final path = Path()..addRRect(rrect);

    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 5), paint);
        distance += 9;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}