import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/app_chips.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/models/shop_review.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/data/dummy_data.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _date(DateTime d) => '${_months[d.month - 1]} ${d.day}';

/// Shop owner "Customer reviews" page: average ratings, filters, and reviews.
class CustomerReviews extends StatefulWidget {
  const CustomerReviews({super.key});

  @override
  State<CustomerReviews> createState() => _CustomerReviewsState();
}

class _CustomerReviewsState extends State<CustomerReviews> {
  static const _filters = ['All', '5 stars', 'Anonymous'];

  String _filter = 'All';

  // TODO: replace with the shop's reviews from Firestore.
  List<ShopReview> _reviews = [...shopReviewsCollection];

  bool _matches(ShopReview r, String filter) {
    switch (filter) {
      case '5 stars':
        return r.stars == 5;
      case 'Anonymous':
        return !r.showName;
      default:
        return true;
    }
  }

  int _count(String filter) =>
      _reviews.where((r) => _matches(r, filter)).length;

  List<ShopReview> get _results {
    final list = _reviews.where((r) => _matches(r, _filter)).toList();

    // Show the newest reviews first.
    list.sort((a, b) => b.writtenAt.compareTo(a.writtenAt));
    return list;
  }

  /// Average of one rating over every review (0 when there are none).
  double _average(int Function(ShopReview r) pick) {
    if (_reviews.isEmpty) return 0;
    return _reviews.map(pick).reduce((a, b) => a + b) / _reviews.length;
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Customer reviews',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(0, 12, 0, 24),
                children: [
                  // Average ratings
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _SummaryCard(
                      hasReviews: _reviews.isNotEmpty,
                      quality: _average((r) => r.quality),
                      speed: _average((r) => r.speed),
                      price: _average((r) => r.price),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Filter chips
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _filters.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final f = _filters[i];
                        return AppFilterChip(
                          label: '$f ${_count(f)}',
                          selected: _filter == f,
                          onTap: () => setState(() => _filter = f),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Reviews
                  if (results.isEmpty)
                    const EmptyState(
                      icon: Icons.rate_review_outlined,
                      title: 'No reviews here',
                      subtitle: 'Try a different filter.',
                    )
                  else
                    for (final r in results)
                      Padding(
                        padding:
                            const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: _ReviewCard(review: r),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Widgets
// ---------------------------------------------------------------------------

/// Teal card: overall score with stars, then a bar for each rating.
class _SummaryCard extends StatelessWidget {
  final bool hasReviews;
  final double quality;
  final double speed;
  final double price;

  const _SummaryCard({
    required this.hasReviews,
    required this.quality,
    required this.speed,
    required this.price,
  });

  @override
  Widget build(BuildContext context) {
    // Rounded first, so the stars always match the number that is shown.
    final overall = double.parse(
      ((quality + speed + price) / 3).toStringAsFixed(1),
    );

    return AppCard(
      borderColor: Colors.teal,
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
                      'Overall',
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasReviews ? overall.toStringAsFixed(1) : '-',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              _Stars(value: overall, size: 22),
            ],
          ),
          const SizedBox(height: 14),
          _ScoreBar(
            label: 'Quality',
            value: quality,
            hasReviews: hasReviews,
          ),
          const SizedBox(height: 10),
          _ScoreBar(
            label: 'Speed',
            value: speed,
            hasReviews: hasReviews,
          ),
          const SizedBox(height: 10),
          _ScoreBar(
            label: 'Price',
            value: price,
            hasReviews: hasReviews,
          ),
        ],
      ),
    );
  }
}

/// "Quality ▬▬▬▬▬ 4.7": label, a bar out of 5 and the value.
class _ScoreBar extends StatelessWidget {
  final String label;
  final double value;
  final bool hasReviews;

  const _ScoreBar({
    required this.label,
    required this.value,
    required this.hasReviews,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 56,
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: value / 5,
              minHeight: 6,
              backgroundColor: Colors.white12,
              color: Colors.teal,
            ),
          ),
        ),
        SizedBox(
          width: 36,
          child: Text(
            hasReviews ? value.toStringAsFixed(1) : '-',
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

/// One review: customer name, stars, device, date, individual ratings, and text.
class _ReviewCard extends StatelessWidget {
  final ShopReview review;

  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    final r = review;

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
                      r.displayName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${r.device} · ${_date(r.writtenAt)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _Stars(value: r.stars.toDouble(), size: 16),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Quality ${r.quality} · Speed ${r.speed} · Price ${r.price}',
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 12,
            ),
          ),
          if (r.text.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              r.text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Five stars: amber up to [value] (a half star for .5 and up), grey after.
class _Stars extends StatelessWidget {
  final double value;
  final double size;

  const _Stars({
    required this.value,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            value >= i
                ? Icons.star
                : (value >= i - 0.5 ? Icons.star_half : Icons.star),
            size: size,
            color: value >= i - 0.5 ? Colors.amber : Colors.white24,
          ),
      ],
    );
  }
}