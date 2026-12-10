import 'package:cloud_firestore/cloud_firestore.dart';

class ProviderListing {
  final String id;
  final String name;
  final String type; // 'Shop' or 'Technician'
  final String specialty;
  final double rating;
  final int reviewCount;
  final double distanceKm;
  final String? imageUrl;
  final List<String> categories;
  final String? description;
  final bool verified;
  final String? warranty;
  final String daysLabel;
  final String hoursLabel;
  final bool homeService;
  final String? address;
  final String? city;
  final double? latitude;
  final double? longitude;
  final String locationLandmark;
  final bool locationVerifiedOnSite;

  const ProviderListing({
    required this.id,
    required this.name,
    required this.type,
    required this.specialty,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.distanceKm = 0.0,
    this.imageUrl,
    this.categories = const [],
    this.description,
    this.verified = false,
    this.warranty,
    this.daysLabel = '',
    this.hoursLabel = '',
    this.homeService = false,
    this.address,
    this.city,
    this.latitude,
    this.longitude,
    this.locationLandmark = '',
    this.locationVerifiedOnSite = false,
  });

  factory ProviderListing.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final rawRole = (data['type'] ?? data['role'] ?? 'Technician').toString();
    final normalizedType =
        rawRole.toLowerCase().contains('shop') ? 'Shop' : 'Technician';

    // Support either an explicit daysLabel string or a workingDays list
    String resolvedDays = (data['daysLabel'] ?? '').toString();
    if (resolvedDays.isEmpty && data['workingDays'] is List) {
      resolvedDays = (data['workingDays'] as List)
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .join(', ');
    }

    // Support either an explicit hoursLabel string or openTime/closeTime fields
    String resolvedHours = (data['hoursLabel'] ?? '').toString();
    if (resolvedHours.isEmpty &&
        data['openTime'] != null &&
        data['closeTime'] != null) {
      resolvedHours = '${data['openTime']} - ${data['closeTime']}';
    }

    return ProviderListing(
      id: doc.id,
      name: (data['businessName'] ?? data['name'] ?? 'Repair Provider')
          .toString(),
      type: normalizedType,
      specialty: (data['specialty'] ?? '').toString(),
      rating: (data['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (data['reviewCount'] as num?)?.toInt() ?? 0,
      distanceKm: (data['distanceKm'] as num?)?.toDouble() ?? 0.0,
      imageUrl: data['imageUrl'] as String?,
      categories: (data['categories'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      description: (data['description'] ?? data['bio']) as String?,
      verified: data['verified'] == true || data['isVerified'] == true,
      warranty: data['warranty'] as String?,
      daysLabel: resolvedDays,
      hoursLabel: resolvedHours,
      homeService:
          data['homeService'] == true || data['offersHomeService'] == true,
      address: data['address'] as String?,
      city: data['city'] as String?,
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
      locationLandmark: (data['locationLandmark'] ?? '').toString(),
      locationVerifiedOnSite: data['locationVerifiedOnSite'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'type': type,
      'specialty': specialty,
      'rating': rating,
      'reviewCount': reviewCount,
      'distanceKm': distanceKm,
      'imageUrl': imageUrl,
      'categories': categories,
      'description': description,
      'verified': verified,
      'warranty': warranty,
      'daysLabel': daysLabel,
      'hoursLabel': hoursLabel,
      'homeService': homeService,
      'address': address,
      'city': city,
      'latitude': latitude,
      'longitude': longitude,
      'locationLandmark': locationLandmark,
      'locationVerifiedOnSite': locationVerifiedOnSite,
    };
  }
}