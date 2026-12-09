/// Represents a customer complaint or flagged review in the Admin Reports tab.
class AdminReport {
  final String id;
  final String type; // 'Shop report', 'Review flagged', 'Technician report'
  final String title;
  final String description;
  final String reporter;
  final DateTime createdAt;
  final String status; // 'Open', 'Resolved'
  final String? resolution; // e.g. 'Dismissed', 'Action taken', 'Review removed'

  const AdminReport({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.reporter,
    required this.createdAt,
    this.status = 'Open',
    this.resolution,
  });

  bool get isReviewFlag => type == 'Review flagged';

  String get secondaryActionLabel => isReviewFlag ? 'Keep review' : 'Dismiss';
  String get primaryActionLabel => isReviewFlag ? 'Remove review' : 'Take action';

  /// Formats relative time as "2h ago", "6h ago", or "1d ago".
  String get timeAgoLabel {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 60) return '${diff.inMinutes.clamp(1, 59)}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  AdminReport copyWith({
    String? status,
    String? resolution,
  }) {
    return AdminReport(
      id: id,
      type: type,
      title: title,
      description: description,
      reporter: reporter,
      createdAt: createdAt,
      status: status ?? this.status,
      resolution: resolution ?? this.resolution,
    );
  }
}