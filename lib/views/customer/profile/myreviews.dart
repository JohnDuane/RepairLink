import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/app_chips.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';
import 'package:repairlink/models/review.dart';

import 'package:repairlink/data/dummy_data.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _date(DateTime d) => '${_months[d.month - 1]} ${d.day}';

/// My reviews: "To review" and "Written" tabs.
class MyReviews extends StatefulWidget {
  const MyReviews({super.key});

  @override
  State<MyReviews> createState() => _MyReviewsState();
}

class _MyReviewsState extends State<MyReviews> {
  bool _showWritten = false;

  // TODO: replace with Firestore data.
  final List<ReviewableRepair> _toReview = [...reviewableRepairsCollection];

  final List<WrittenReview> _written = [...writtenReviewsCollection];

  Future<void> _writeReview(ReviewableRepair repair) async {
    final result = await showModalBottomSheet<(int, String)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => _ReviewSheet(repair: repair),
    );

    if (result == null || !mounted) return;

    // TODO: save the review to Firestore.
    setState(() {
      _toReview.remove(repair);
      _written.insert(
        0,
        WrittenReview(
          device: repair.device,
          provider: repair.provider,
          stars: result.$1,
          text: result.$2,
          writtenAt: DateTime.now(),
        ),
      );
    });
    showAppSnack(context, 'Review posted.');
  }

  @override
  Widget build(BuildContext context) {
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
                    'My reviews',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Tabs
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  AppFilterChip(
                    label: 'To review (${_toReview.length})',
                    selected: !_showWritten,
                    onTap: () => setState(() => _showWritten = false),
                  ),
                  const SizedBox(width: 8),
                  AppFilterChip(
                    label: 'Written (${_written.length})',
                    selected: _showWritten,
                    onTap: () => setState(() => _showWritten = true),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Expanded(child: _showWritten ? _buildWritten() : _buildToReview()),
          ],
        ),
      ),
    );
  }

  Widget _buildToReview() {
    if (_toReview.isEmpty) {
      return const EmptyState(
        icon: Icons.star_border,
        title: 'Nothing to review',
        subtitle: 'Completed repairs will show up here.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: _toReview.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final r = _toReview[i];
        return AppCard(
          onTap: () => _writeReview(r),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.device,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      r.provider,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Finished ${_date(r.finishedAt)}',
                      style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Write a review',
                style: TextStyle(
                  color: Colors.teal,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWritten() {
    if (_written.isEmpty) {
      return const EmptyState(
        icon: Icons.rate_review_outlined,
        title: 'No reviews yet',
        subtitle: 'Reviews you write will show up here.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: _written.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final r = _written[i];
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
                          r.provider,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          r.device,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _Stars(value: r.stars),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                r.text,
                style: const TextStyle(color: Colors.white70, height: 1.4),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _date(r.writtenAt),
                    style: const TextStyle(
                      color: Colors.white38,
                      fontSize: 12,
                    ),
                  ),
                  Row(
                    children: [
                      _LinkText(
                        label: 'Edit',
                        onTap: () => showComingSoon(context, 'Edit review'),
                      ),
                      const SizedBox(width: 16),
                      _LinkText(
                        label: 'Delete',
                        onTap: () => setState(() => _written.remove(r)),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Widgets
// ---------------------------------------------------------------------------

/// Bottom sheet for writing a review. Pops with (stars, text).
class _ReviewSheet extends StatefulWidget {
  final ReviewableRepair repair;

  const _ReviewSheet({required this.repair});

  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  final _textCon = TextEditingController();
  int _stars = 0;

  @override
  void dispose() {
    _textCon.dispose();
    super.dispose();
  }

  void _submit() {
    if (_stars == 0) {
      showAppSnack(context, 'Tap a star to rate.');
      return;
    }
    Navigator.pop(context, (_stars, _textCon.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Colors.white12),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.repair.provider,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            widget.repair.device,
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 44),
                  onPressed: () => setState(() => _stars = i),
                  icon: Icon(
                    i <= _stars ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 32,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _textCon,
            minLines: 3,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(color: Colors.white, fontSize: 15),
            decoration: InputDecoration(
              hintText: 'Tell others about your repair (optional)',
              hintStyle: const TextStyle(color: Colors.white38),
              filled: true,
              fillColor: AppColors.surface,
              enabledBorder: border,
              border: border,
              focusedBorder: border.copyWith(
                borderSide: const BorderSide(color: Colors.teal),
              ),
            ),
          ),
          const SizedBox(height: 16),
          AppPrimaryButton(label: 'Post review', onPressed: _submit),
        ],
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  final int value;

  const _Stars({required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            i <= value ? Icons.star : Icons.star_border,
            color: Colors.amber,
            size: 16,
          ),
      ],
    );
  }
}

class _LinkText extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _LinkText({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.teal,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}