enum RepairStatus {
  pending('Pending'),
  repairing('Repairing'),
  complete('Complete'),
  issue('Issue');

  final String label;
  const RepairStatus(this.label);

  static RepairStatus fromName(String? name) {
    return RepairStatus.values.firstWhere(
      (s) => s.name == name,
      orElse: () => RepairStatus.pending,
    );
  }
}

/// One repair job shown on the customer dashboard.
class Repair {
  final String device;
  final String provider;
  final RepairStatus status;
  final double progress; // 0 to 1, used when repairing
  final String? note;

  const Repair({
    required this.device,
    required this.provider,
    required this.status,
    this.progress = 0,
    this.note,
  });

  factory Repair.fromMap(Map<String, dynamic> data) {
    return Repair(
      device: data['device'] as String? ?? '',
      provider: data['provider'] as String? ?? '',
      status: RepairStatus.fromName(data['status'] as String?),
      progress: (data['progress'] as num?)?.toDouble() ?? 0,
      note: data['note'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
        'device': device,
        'provider': provider,
        'status': status.name,
        'progress': progress,
        if (note != null) 'note': note,
      };
}