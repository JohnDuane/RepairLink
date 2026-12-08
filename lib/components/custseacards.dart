import 'package:flutter/material.dart';
import 'package:repairlink/theme/app_colors.dart';

/// Customer search card: square image, name, specialty and a meta line
/// (e.g. "Shop · 4.6 · 1.2 km"). Used in the search grid.
///
/// [imageUrl] is optional. Without it (or if it fails to load), a teal
/// placeholder icon is shown.
class CustSearchCard extends StatelessWidget {
  final String name;
  final String specialty;
  final String meta;
  final String? imageUrl;
  final VoidCallback? onTap;

  const CustSearchCard({
    super.key,
    required this.name,
    required this.specialty,
    required this.meta,
    this.imageUrl,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: _CardImage(imageUrl: imageUrl),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            specialty,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            meta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  }

class _CardImage extends StatelessWidget {
  final String? imageUrl;

  const _CardImage({this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    if (url == null || url.isEmpty) return const _Placeholder();

    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stack) => const _Placeholder(),
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const _Placeholder();
      },
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.imageBg,
      alignment: Alignment.center,
      child: const Icon(Icons.image_outlined, color: Colors.teal, size: 26),
    );
  }
}