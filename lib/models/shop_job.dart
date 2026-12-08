/// One repair job in the shop (shop owner "Jobs" tab, dashboard and
/// repair history).
class ShopJob {
  final String id;
  final String device;
  final String customer;
  final String tech;
  final String status; // 'Pending', 'Repairing', 'Issue', 'Complete'
  final double progress; // 0 to 1
  final String? note;
  final DateTime? updatedAt; // last status change (the finish date if Complete)

  const ShopJob({
    required this.id,
    required this.device,
    required this.customer,
    required this.tech,
    required this.status,
    this.progress = 0,
    this.note,
    this.updatedAt,
  });

  ShopJob copyWith({
    String? status,
    double? progress,
    String? note,
    DateTime? updatedAt,
  }) {
    return ShopJob(
      id: id,
      device: device,
      customer: customer,
      tech: tech,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      note: note ?? this.note,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}