/// A finished repair the customer can still review.
class ReviewableRepair {
  final String id;
  final String device;
  final String provider;
  final DateTime finishedAt;

  const ReviewableRepair({
    required this.id,
    required this.device,
    required this.provider,
    required this.finishedAt,
  });
}

/// A review the customer already wrote.
///
/// [stars] is the overall score (1 to 5). [quality], [speed] and [price] are
/// the three ratings behind it; they are null on older reviews that only
/// have an overall score.
class WrittenReview {
  final String device;
  final String provider;
  final int stars;
  final int? quality;
  final int? speed;
  final int? price;
  final String text;
  final bool showName; // false = the review is posted anonymously
  final DateTime writtenAt;

  const WrittenReview({
    required this.device,
    required this.provider,
    required this.stars,
    this.quality,
    this.speed,
    this.price,
    required this.text,
    this.showName = true,
    required this.writtenAt,
  });
}