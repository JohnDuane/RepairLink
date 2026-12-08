/// A technician working at the shop.
class StaffMember {
  final String id;
  final String name;
  final String specialty;
  final bool busy;

  const StaffMember({
    required this.id,
    required this.name,
    required this.specialty,
    this.busy = false,
  });

  factory StaffMember.fromMap(String id, Map<String, dynamic> data) {
    return StaffMember(
      id: id,
      name: data['name'] as String? ?? '',
      specialty: data['specialty'] as String? ?? '',
      busy: data['busy'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'specialty': specialty,
        'busy': busy,
      };
}