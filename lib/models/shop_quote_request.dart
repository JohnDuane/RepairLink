/// A quote request a customer sent to this shop.
class ShopQuoteRequest {
  final String id;
  final String device;
  final String customer;
  final String issue;
  final List<String> photoUrls;
  final DateTime receivedAt;
  final String status; // 'New', 'Quoted', 'Accepted', 'Declined'
  final double? price;
  final String? eta;
  final String? warranty;
  final String? note;

  const ShopQuoteRequest({
    required this.id,
    required this.device,
    required this.customer,
    required this.issue,
    required this.receivedAt,
    this.photoUrls = const [],
    this.status = 'New',
    this.price,
    this.eta,
    this.warranty,
    this.note,
  });

  ShopQuoteRequest copyWith({
    String? status,
    double? price,
    String? eta,
    String? warranty,
    String? note,
  }) {
    return ShopQuoteRequest(
      id: id,
      device: device,
      customer: customer,
      issue: issue,
      photoUrls: photoUrls,
      receivedAt: receivedAt,
      status: status ?? this.status,
      price: price ?? this.price,
      eta: eta ?? this.eta,
      warranty: warranty ?? this.warranty,
      note: note ?? this.note,
    );
  }
}