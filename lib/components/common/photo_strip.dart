import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:repairlink/theme/app_colors.dart';

/// Thumbnails of a set of photos. Tap one to view it full screen.
///
/// At most [maxVisible] thumbnails are shown. When there are more photos,
/// the last thumbnail gets a "+N" overlay with the number still hidden.
class PhotoStrip extends StatelessWidget {
  final List<String> urls;
  final double size;
  final int maxVisible;

  const PhotoStrip({
    super.key,
    required this.urls,
    this.size = 80,
    this.maxVisible = 3,
  });

  void _open(BuildContext context, int index) {
    Navigator.push(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => PhotoViewer(urls: urls, initialIndex: index),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = urls.length > maxVisible ? maxVisible : urls.length;
    final hidden = urls.length - visible;

    // A single row. It scrolls sideways if the screen is very narrow.
    return SizedBox(
      height: size,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: visible,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) => _Thumbnail(
          url: urls[i],
          size: size,
          hiddenCount: i == visible - 1 ? hidden : 0,
          onTap: () => _open(context, i),
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  final String url;
  final double size;
  final int hiddenCount;
  final VoidCallback onTap;

  const _Thumbnail({
    required this.url,
    required this.size,
    required this.hiddenCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _NetworkPhoto(url: url, fit: BoxFit.cover),
              if (hiddenCount > 0)
                ColoredBox(
                  color: Colors.black.withValues(alpha: 0.6),
                  child: Center(
                    child: Text(
                      '+$hiddenCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-screen viewer. Swipe for the next photo, pinch or double tap to zoom.
class PhotoViewer extends StatefulWidget {
  final List<String> urls;
  final int initialIndex;

  const PhotoViewer({super.key, required this.urls, this.initialIndex = 0});

  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> {
  late final PageController _controller;
  late int _index;

  final Set<int> _fingers = {};
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _removeFinger(PointerEvent event) {
    setState(() => _fingers.remove(event.pointer));
  }

  @override
  Widget build(BuildContext context) {
    // Swiping is paused while zoomed or pinching, so dragging moves the photo.
    final locked = _zoomed || _fingers.length > 1;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_index + 1} of ${widget.urls.length}'),
      ),
      body: Listener(
        onPointerDown: (e) => setState(() => _fingers.add(e.pointer)),
        onPointerUp: _removeFinger,
        onPointerCancel: _removeFinger,
        child: ScrollConfiguration(
          // Allows swiping with a mouse too (web, desktop, emulator).
          behavior: ScrollConfiguration.of(context).copyWith(
            dragDevices: {
              PointerDeviceKind.touch,
              PointerDeviceKind.mouse,
              PointerDeviceKind.stylus,
              PointerDeviceKind.trackpad,
            },
          ),
          child: PageView.builder(
            controller: _controller,
            physics: locked
                ? const NeverScrollableScrollPhysics()
                : const PageScrollPhysics(),
            itemCount: widget.urls.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) => _ZoomablePhoto(
              url: widget.urls[i],
              onZoomChanged: (zoomed) {
                if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ZoomablePhoto extends StatefulWidget {
  final String url;
  final ValueChanged<bool> onZoomChanged;

  const _ZoomablePhoto({required this.url, required this.onZoomChanged});

  @override
  State<_ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<_ZoomablePhoto> {
  final _transform = TransformationController();
  Offset _tapPosition = Offset.zero;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _transform.addListener(_checkZoom);
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _checkZoom() {
    final zoomed = _transform.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed == _zoomed) return;
    setState(() => _zoomed = zoomed);
    widget.onZoomChanged(zoomed);
  }

  /// Zooms to 2x around the tapped point, or back to normal.
  void _toggleZoom() {
    final p = _tapPosition;
    _transform.value = _zoomed
        ? Matrix4.identity()
        : Matrix4(
            2, 0, 0, 0, //
            0, 2, 0, 0, //
            0, 0, 1, 0, //
            -p.dx, -p.dy, 0, 1,
          );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (details) => _tapPosition = details.localPosition,
      onDoubleTap: _toggleZoom,
      child: InteractiveViewer(
        transformationController: _transform,
        panEnabled: _zoomed,
        maxScale: 4,
        child: SizedBox.expand(
          child: _NetworkPhoto(url: widget.url, fit: BoxFit.contain),
        ),
      ),
    );
  }
}

class _NetworkPhoto extends StatelessWidget {
  final String url;
  final BoxFit fit;

  const _NetworkPhoto({required this.url, required this.fit});

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      fit: fit,
      loadingBuilder: (_, child, progress) => progress == null
          ? child
          : const Center(child: CircularProgressIndicator(color: Colors.teal)),
      errorBuilder: (_, __, ___) => const ColoredBox(
        color: AppColors.imageBg,
        child: Center(
          child: Icon(Icons.broken_image_outlined, color: Colors.teal),
        ),
      ),
    );
  }
}