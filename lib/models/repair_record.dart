import 'package:cloud_firestore/cloud_firestore.dart';

/// One repair job as the customer sees it.
/// [status] is 'Pending', 'Repairing', 'Issue' or 'Complete'.
class RepairRecord {
  final String id;
  final String device;
  final String provider;
  final String status;
  final double progress; // 0 to 1, used while repairing
  final String? note; // technician note, mostly for 'Issue'
  final String? technician; // technician who left the note
  final DateTime? updatedAt;

  const RepairRecord({
    required this.id,
    required this.device,
    required this.provider,
    required this.status,
    this.progress = 0,
    this.note,
    this.technician,
    this.updatedAt,
  });

  factory RepairRecord.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    return RepairRecord(
      id: doc.id,
      device: data['device'] as String? ?? '',
      provider: data['provider'] as String? ?? '',
      status: data['status'] as String? ?? 'Pending',
      progress: (data['progress'] as num?)?.toDouble() ?? 0,
      note: data['note'] as String?,
      technician: data['technician'] as String?,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'device': device,
      'provider': provider,
      'status': status,
      'progress': progress,
      if (note != null) 'note': note,
      if (technician != null) 'technician': technician,
      'updatedAt': updatedAt != null
          ? Timestamp.fromDate(updatedAt!)
          : FieldValue.serverTimestamp(),
    };
  }
}