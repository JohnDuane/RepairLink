import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:repairlink/models/admin_announcement.dart';

class AdminService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ---------- Stat counters (real-time) ----------
  Stream<int> totalUsersStream() =>
      _db.collection('users').snapshots().map((s) => s.size);

  Stream<int> providersCountStream() => _db
      .collection('users')
      .where('role', isEqualTo: 'provider')
      .snapshots()
      .map((s) => s.size);

  Stream<int> activeRepairsStream() => _db
      .collection('repairs')
      .where('status', isEqualTo: 'active')
      .snapshots()
      .map((s) => s.size);

  Stream<int> awaitingVerificationStream() => _db
      .collection('verifications')
      .where('status', isEqualTo: 'pending')
      .snapshots()
      .map((s) => s.size);

  Stream<int> openReportsStream() => _db
      .collection('reports')
      .where('status', isEqualTo: 'open')
      .snapshots()
      .map((s) => s.size);

  Stream<int> repairsWithIssuesStream() => _db
      .collection('repairs')
      .where('status', isEqualTo: 'issue')
      .snapshots()
      .map((s) => s.size);

  // ---------- Oldest pending verification ----------
  Future<String> oldestVerificationWait() async {
    final snap = await _db
        .collection('verifications')
        .where('status', isEqualTo: 'pending')
        .orderBy('submittedAt')
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return 'None pending';
    final ts = snap.docs.first['submittedAt'] as Timestamp?;
    if (ts == null) return 'None pending';
    final diff = DateTime.now().difference(ts.toDate());
    if (diff.inDays > 0) return 'Oldest waiting ${diff.inDays}d';
    if (diff.inHours > 0) return 'Oldest waiting ${diff.inHours}h';
    return 'Oldest waiting ${diff.inMinutes}m';
  }

  // ---------- Sign-ups chart ----------
  Future<List<(String, int)>> signUpsPerMonth({int months = 6}) async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month - months + 1, 1);
    final snap = await _db
        .collection('users')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .get();

    final counts = <String, int>{};
    for (int i = 0; i < months; i++) {
      final m = DateTime(start.year, start.month + i, 1);
      counts[_monthLabel(m)] = 0;
    }
    for (final doc in snap.docs) {
      final ts = doc['createdAt'] as Timestamp?;
      if (ts == null) continue;
      final label = _monthLabel(ts.toDate());
      if (counts.containsKey(label)) counts[label] = counts[label]! + 1;
    }
    return counts.entries.map((e) => (e.key, e.value)).toList();
  }

  String _monthLabel(DateTime d) => const [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ][d.month - 1];

  // ---------- Announcements ----------
  Stream<List<AdminAnnouncement>> announcementsStream() => _db
      .collection('announcements')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(AdminAnnouncement.fromFirestore).toList());

  Future<void> createAnnouncement(AdminAnnouncement a) async {
    await _db.collection('announcements').add(a.toFirestore());
  }

  Future<void> updateAnnouncementStatus(String id, String status) async {
    await _db.collection('announcements').doc(id).update({'status': status});
  }

  Future<void> deleteAnnouncement(String id) async {
    await _db.collection('announcements').doc(id).delete();
  }
}