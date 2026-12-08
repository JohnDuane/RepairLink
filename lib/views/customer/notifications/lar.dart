import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/app_dashed_button.dart';
import 'package:repairlink/models/review.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _date(DateTime d) => '${_months[d.month - 1]} ${d.day}';

/// "Leave a review" page, opened from a "Repair complete" notification
/// (or from "To review" in My reviews).
///
/// The customer rates quality, speed and price. The overall score is the
/// average of the three. Pops with the new [WrittenReview] when posted, or
/// with null if the customer goes back.
class LeaveReviewPage extends StatefulWidget {
  final ReviewableRepair repair;

  const LeaveReviewPage({super.key, required this.repair});

  @override
  State<LeaveReviewPage> createState() => _LeaveReviewPageState();
}

class _LeaveReviewPageState extends State<LeaveReviewPage> {
  final _textCon = TextEditingController();

  int _quality = 0;
  int _speed = 0;
  int _price = 0;
  bool _showName = true;

  @override
  void dispose() {
    _textCon.dispose();
    super.dispose();
  }

  String get _name {
    final name = FirebaseAuth.instance.currentUser?.displayName?.trim() ?? '';
    return name.isEmpty ? 'Customer' : name;
  }

  /// Average of the criteria rated so far (0 when none are rated yet).
  double get _overall {
    final rated = [_quality, _speed, _price].where((v) => v > 0).toList();
    if (rated.isEmpty) return 0;
    return rated.reduce((a, b) => a + b) / rated.length;
  }

  void _submit() {
    if (_quality == 0 || _speed == 0 || _price == 0) {
      showAppSnack(context, 'Rate the quality, speed and price.');
      return;
    }

    final review = WrittenReview(
      device: widget.repair.device,
      provider: widget.repair.provider,
      stars: _overall.round(),
      quality: _quality,
      speed: _speed,
      price: _price,
      text: _textCon.text.trim(),
      showName: _showName,
      writtenAt: DateTime.now(),
    );

    // TODO: save the review to Firestore.
    showAppSnack(context, 'Review posted.');
    Navigator.pop(context, review);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.repair;
    final overall = _overall;

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Colors.white12),
    );

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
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
                    'Leave a review',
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
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                children: [
                  // Title
                  Text(
                    'How was ${r.provider}?',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${r.device} · Finished ${_date(r.finishedAt)}',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 16),

                  // Ratings
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppCard(
                          color: AppColors.bg,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Column(
                            children: [
                              const Text(
                                'Overall',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                overall == 0 ? '-' : overall.toStringAsFixed(1),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 40,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              _Stars(value: overall, size: 28),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        _RatingRow(
                          label: 'Quality of work',
                          value: _quality,
                          onChanged: (v) => setState(() => _quality = v),
                        ),
                        const SizedBox(height: 10),
                        _RatingRow(
                          label: 'Speed',
                          value: _speed,
                          onChanged: (v) => setState(() => _speed = v),
                        ),
                        const SizedBox(height: 10),
                        _RatingRow(
                          label: 'Price',
                          value: _price,
                          onChanged: (v) => setState(() => _price = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Written review
                  TextField(
                    controller: _textCon,
                    minLines: 4,
                    maxLines: 6,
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
                  const SizedBox(height: 12),

                  // TODO: connect to image_picker + Cloudinary upload.
                  AppDashedButton(
                    onTap: () => showComingSoon(context, 'Add a photo'),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.photo_camera_outlined,
                          color: Colors.white54,
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Add a photo',
                          style: TextStyle(color: Colors.white54, fontSize: 15),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Show my name
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Show my name',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _showName
                                    ? 'Reviewing as $_name'
                                    : 'Reviewing anonymously',
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _showName,
                          onChanged: (v) => setState(() => _showName = v),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          thumbColor: WidgetStateProperty.all(Colors.white),
                          trackColor: WidgetStateProperty.resolveWith(
                            (states) => states.contains(WidgetState.selected)
                                ? Colors.teal
                                : Colors.white24,
                          ),
                          trackOutlineColor:
                              WidgetStateProperty.all(Colors.transparent),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Action
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: AppPrimaryButton(label: 'Post review', onPressed: _submit),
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

/// Label on the left, tappable stars on the right.
class _RatingRow extends StatelessWidget {
  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  const _RatingRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ),
        _Stars(value: value.toDouble(), size: 26, onChanged: onChanged),
      ],
    );
  }
}

/// Five stars. Amber up to [value] (a half star for .5 and up), grey after.
/// Tappable when [onChanged] is given, display only otherwise.
class _Stars extends StatelessWidget {
  final double value;
  final double size;
  final ValueChanged<int>? onChanged;

  const _Stars({required this.value, required this.size, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onChanged == null ? null : () => onChanged!(i),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
              child: Icon(
                value >= i
                    ? Icons.star
                    : (value >= i - 0.5 ? Icons.star_half : Icons.star),
                size: size,
                color: value >= i - 0.5 ? Colors.amber : Colors.white24,
              ),
            ),
          ),
      ],
    );
  }
}