import 'package:cloud_firestore/cloud_firestore.dart';

/// Which filter chip a notification belongs to.
enum NotificationCategory { repair, quote }

/// The specific event. Decides the icon and the filter category.
enum NotificationKind {
  repairIssue(NotificationCategory.repair),
  repairStarted(NotificationCategory.repair),
  repairComplete(NotificationCategory.repair),
  quoteReceived(NotificationCategory.quote);

  final NotificationCategory category;
  const NotificationKind(this.category);

  static NotificationKind fromName(String? name) {
    return NotificationKind.values.firstWhere(
      (k) => k.name == name,
      orElse: () => NotificationKind.repairIssue,
    );
  }
}

/// One item in the customer notifications list.
class AppNotification {
  final String id;
  final NotificationKind kind;
  final String title;
  final String body;
  final String? actionLabel; // e.g. 'View note', 'View quote'
  final String? repairId; // the repair this notification is about
  final String? quoteId; // the quote request this notification is about
  final DateTime createdAt;
  final bool isRead;

  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    this.actionLabel,
    this.repairId,
    this.quoteId,
    required this.createdAt,
    this.isRead = false,
  });

  factory AppNotification.fromMap(String id, Map<String, dynamic> data) {
    return AppNotification(
      id: id,
      kind: NotificationKind.fromName(data['kind'] as String?),
      title: data['title'] as String? ?? '',
      body: data['body'] as String? ?? '',
      actionLabel: data['actionLabel'] as String?,
      repairId: data['repairId'] as String?,
      quoteId: data['quoteId'] as String?,
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isRead: data['isRead'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'kind': kind.name,
        'title': title,
        'body': body,
        if (actionLabel != null) 'actionLabel': actionLabel,
        if (repairId != null) 'repairId': repairId,
        if (quoteId != null) 'quoteId': quoteId,
        'createdAt': Timestamp.fromDate(createdAt),
        'isRead': isRead,
      };

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      kind: kind,
      title: title,
      body: body,
      actionLabel: actionLabel,
      repairId: repairId,
      quoteId: quoteId,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
    );
  }

  bool get isToday {
    final now = DateTime.now();
    return createdAt.year == now.year &&
        createdAt.month == now.month &&
        createdAt.day == now.day;
  }

  /// '10m', '3h', 'Mon', or 'Nov 12'.
  String get timeLabel {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (isToday) return '${diff.inHours}h';
    if (diff.inDays < 7) return weekdays[createdAt.weekday - 1];
    return '${months[createdAt.month - 1]} ${createdAt.day}';
  }
}