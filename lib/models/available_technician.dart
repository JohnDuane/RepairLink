/// An independent technician a shop owner can invite to join the team.
class AvailableTechnician {
  final String id;
  final String name;
  final String specialty;
  final bool verified;

  const AvailableTechnician({
    required this.id,
    required this.name,
    required this.specialty,
    this.verified = false,
  });

  factory AvailableTechnician.fromMap(String id, Map<String, dynamic> data) {
    return AvailableTechnician(
      id: id,
      name: data['name'] as String? ?? '',
      specialty: data['specialty'] as String? ?? '',
      // TODO: derive this from users/{uid}.verificationStatus.
      verified: data['verified'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'specialty': specialty,
        'verified': verified,
      };
}