/// A shop or technician shown in customer search.
/// (Named ProviderListing to avoid clashing with the `provider` package.)
class ProviderListing {
  final String name;
  final String specialty;
  final String type; // 'Shop' or 'Technician'
  final double rating;
  final double distanceKm;
  final List<String> categories;
  final String? imageUrl;

  const ProviderListing({
    required this.name,
    required this.specialty,
    required this.type,
    required this.rating,
    required this.distanceKm,
    required this.categories,
    this.imageUrl,
  });

  factory ProviderListing.fromMap(Map<String, dynamic> data) {
    return ProviderListing(
      name: data['name'] as String? ?? '',
      specialty: data['specialty'] as String? ?? '',
      type: data['type'] as String? ?? 'Technician',
      rating: (data['rating'] as num?)?.toDouble() ?? 0,
      distanceKm: (data['distanceKm'] as num?)?.toDouble() ?? 0,
      categories: List<String>.from(data['categories'] as List? ?? const []),
      imageUrl: data['imageUrl'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'specialty': specialty,
        'type': type,
        'rating': rating,
        'distanceKm': distanceKm,
        'categories': categories,
        if (imageUrl != null) 'imageUrl': imageUrl,
      };
}