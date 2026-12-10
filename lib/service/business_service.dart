import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:repairlink/models/business_profile.dart';
import 'package:repairlink/service/cloudinary_service.dart';

/// Posting and editing a technician's or shop's business.
/// Everything is stored on the provider's own `users/{uid}` document.
class BusinessService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final CloudinaryService _cloudinary = CloudinaryService();

  DocumentReference<Map<String, dynamic>>? get _myDoc {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return uid == null ? null : _db.collection('users').doc(uid);
  }

  DocumentReference<Map<String, dynamic>> get _requireDoc {
    final doc = _myDoc;
    if (doc == null) throw StateError('Not signed in');
    return doc;
  }

  /// True while the signed-in provider has not posted yet.
  Stream<bool> needsPostingStream() {
    final doc = _myDoc;
    if (doc == null) return Stream.value(false);

    return doc.snapshots().map((snap) {
      final data = snap.data();
      return data != null &&
          data['role'] == 'provider' &&
          data['isPosted'] != true;
    });
  }

  /// The posted business, or null if nothing has been posted yet.
  Future<BusinessProfile?> fetchMyBusiness() async {
    final data = (await _requireDoc.get()).data();
    if (data == null || data['isPosted'] != true) return null;
    return BusinessProfile.fromMap(data);
  }

  Future<void> _uploadPhoto(BusinessProfile profile) async {
    final photo = profile.newPhoto;
    if (photo == null) return;
    profile.imageUrl = await _cloudinary.uploadImage(photo);
    // Cleared so a retry doesn't upload the same photo twice.
    profile.newPhoto = null;
  }

  /// Publishes the business. Returns false if it was already posted.
  ///
  /// A transaction, so two quick taps or two devices can't both post.
  Future<bool> postBusiness(BusinessProfile profile) async {
    final doc = _requireDoc;
    await _uploadPhoto(profile);

    return _db.runTransaction<bool>((tx) async {
      final data = (await tx.get(doc)).data();
      if (data == null || data['role'] != 'provider') return false;
      if (data['isPosted'] == true) return false;

      tx.update(doc, {
        ...profile.detailsMap(),
        ...profile.areaMap(),
        'isPosted': true,
        'postedAt': FieldValue.serverTimestamp(),
      });
      return true;
    });
  }

  /// Saves the "Services and rates" page.
  Future<void> updateDetails(BusinessProfile profile) async {
    final doc = _requireDoc;
    await _uploadPhoto(profile);
    await doc.update({
      ...profile.detailsMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Saves the "Service area" page.
  Future<void> updateArea(BusinessProfile profile) async {
    await _requireDoc.update({
      ...profile.areaMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}