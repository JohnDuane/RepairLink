import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProviderLocationData {
  final String providerType; // 'Shop' or 'Technician'
  final double? latitude;
  final double? longitude;
  final String landmark;
  final double? accuracyMeters;
  final bool verifiedOnSite;

  const ProviderLocationData({
    required this.providerType,
    this.latitude,
    this.longitude,
    this.landmark = '',
    this.accuracyMeters,
    this.verifiedOnSite = false,
  });
}

class ProviderLocationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<ProviderLocationData> fetchMyLocationData() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw Exception('You must be signed in to manage your location.');
    }

    final doc = await _db.collection('users').doc(uid).get();
    final data = doc.data() ?? <String, dynamic>{};

    final rawRole = (data['role'] ?? data['type'] ?? 'Technician').toString();
    final providerType =
        rawRole.toLowerCase().contains('shop') ? 'Shop' : 'Technician';

    return ProviderLocationData(
      providerType: providerType,
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
      landmark: (data['locationLandmark'] ?? '').toString(),
      accuracyMeters: (data['locationAccuracyMeters'] as num?)?.toDouble(),
      verifiedOnSite: data['locationVerifiedOnSite'] == true,
    );
  }

  Future<void> saveOnSiteLocation({
    required double latitude,
    required double longitude,
    required double accuracyMeters,
    String landmark = '',
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw Exception('You must be signed in to save your location.');
    }

    await _db.collection('users').doc(uid).set(
      {
        'latitude': latitude,
        'longitude': longitude,
        'locationLandmark': landmark,
        'locationAccuracyMeters': accuracyMeters,
        'locationVerifiedOnSite': true,
        'locationUpdatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }
}