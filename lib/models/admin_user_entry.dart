/// Represents a user row in the Admin Users directory.
class AdminUserEntry {
  final String id;
  final String name;
  final String email;
  final String role; // 'Customer', 'Technician', 'Shop'
  final String status; // 'Active', 'Verified', 'Unverified', 'Suspended'
  final DateTime joinedAt;

  const AdminUserEntry({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    required this.joinedAt,
  });

  /// Extracts up to two uppercase initials (e.g., "Maria Santos" -> "MS").
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  /// Formats joined date as "Nov 12".
  String get joinedLabel {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[joinedAt.month - 1]} ${joinedAt.day}';
  }
}