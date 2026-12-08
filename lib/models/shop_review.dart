/// A review a customer left for this shop (shop owner "Customer reviews").
class ShopReview {
  final String id;
  final String customer; // real name, hidden when [showName] is false
  final String device;
  final int quality; // 1 to 5
  final int speed; // 1 to 5
  final int price; // 1 to 5
  final String text;
  final bool showName; // false = the customer posted anonymously
  final DateTime writtenAt;

  const ShopReview({
    required this.id,
    required this.customer,
    required this.device,
    required this.quality,
    required this.speed,
    required this.price,
    this.text = '',
    this.showName = true,
    required this.writtenAt,
  });

  /// Average of the three ratings.
  double get overall => (quality + speed + price) / 3;

  /// [overall] rounded to whole stars (1 to 5).
  int get stars => overall.round();

  /// The name to show in the list.
  String get displayName => showName ? customer : 'Anonymous';
}