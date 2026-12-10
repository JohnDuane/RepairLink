import 'package:cloud_firestore/cloud_firestore.dart';

enum AnnouncementStatus { published, scheduled, draft }

class AdminAnnouncement {
  final String? id;
  final String title;
  final String message;
  final String audience; // 'all' | 'customers' | 'providers'
  final AnnouncementStatus status;
  final DateTime? scheduledAt;
  final DateTime? createdAt;
  final String? createdBy;

  const AdminAnnouncement({
    this.id,
    required this.title,
    required this.message,
    required this.audience,
    required this.status,
    this.scheduledAt,
    this.createdAt,
    this.createdBy,
  });

  factory AdminAnnouncement.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return AdminAnnouncement(
      id: doc.id,
      title: d['title'] as String? ?? '',
      message: d['message'] as String? ?? '',
      audience: d['audience'] as String? ?? 'all',
      status: AnnouncementStatus.values.byName(d['status'] as String? ?? 'draft'),
      scheduledAt: (d['scheduledAt'] as Timestamp?)?.toDate(),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      createdBy: d['createdBy'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'title': title,
        'message': message,
        'audience': audience,
        'status': status.name,
        'scheduledAt':
            scheduledAt != null ? Timestamp.fromDate(scheduledAt!) : null,
        'createdAt': Timestamp.now(),
        'createdBy': createdBy,
      };

  String get actionLabel => switch (status) {
        AnnouncementStatus.published => 'Published',
        AnnouncementStatus.scheduled => 'Scheduled',
        AnnouncementStatus.draft => 'Draft',
      };
}