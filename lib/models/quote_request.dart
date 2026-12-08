/// A quotation request the customer sent to a shop or technician.
class QuoteRequest {
  final String id;
  final String device;
  final String provider;
  final String issue;
  final String status; // 'Quoted', 'Waiting', 'Accepted', 'Declined'
  final DateTime sentAt;
  final double? price; // null until the provider replies
  final String? eta;
  final String? warranty;
  final String? note;

  const QuoteRequest({
    required this.id,
    required this.device,
    required this.provider,
    required this.issue,
    required this.status,
    required this.sentAt,
    this.price,
    this.eta,
    this.warranty,
    this.note,
  });
}