enum AnnouncementStatus { published, scheduled, draft }

class AdminAnnouncement {
  final String id;
  final String audience; // 'All users', 'Customers', 'Providers'
  final AnnouncementStatus status;
  final String title;
  final String message;
  final String footerLabel; // e.g. 'Goes out Dec 12 · 11:00 PM'
  final String actionLabel; // 'Edit', 'View', 'Continue editing'

  const AdminAnnouncement({
    required this.id,
    required this.audience,
    required this.status,
    required this.title,
    required this.message,
    required this.footerLabel,
    required this.actionLabel,
  });
}