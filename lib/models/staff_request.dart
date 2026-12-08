import 'package:cloud_firestore/cloud_firestore.dart';
/// A pending item in the shop's staff list.
///
/// [direction] is 'sent' (the shop invited a technician) or 'received'
/// (a technician asked to join the shop).
class StaffRequest {
  final String id;
  final String name;
  final String direction;
  final String? specialty; // received requests only
  final String? message; // received requests only
  final DateTime createdAt;

  const StaffRequest({
    required this.id,
    required this.name,
    required this.direction,
    required this.createdAt,
    this.specialty,
    this.message,
  });

  bool get isSent => direction == 'sent';
  bool get isReceived => direction == 'received';

  factory StaffRequest.fromMap(String id, Map<String, dynamic> data) {
    return StaffRequest(
      id: id,
      name: data['name'] as String? ?? '',
      direction: data['direction'] as String? ?? 'received',
      specialty: data['specialty'] as String?,
      message: data['message'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'direction': direction,
        'createdAt': Timestamp.fromDate(createdAt),
        if (specialty != null) 'specialty': specialty,
        if (message != null) 'message': message,
      };
}