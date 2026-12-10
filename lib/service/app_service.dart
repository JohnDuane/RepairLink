import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:repairlink/models/app_notification.dart';
import 'package:repairlink/models/provider_listing.dart';
import 'package:repairlink/models/quote_request.dart';
import 'package:repairlink/models/repair_record.dart';
import 'package:repairlink/models/shop_job.dart';
import 'package:repairlink/models/shop_quote_request.dart';
import 'package:repairlink/service/cloudinary_service.dart';

class AppService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final CloudinaryService _cloudinary = CloudinaryService();

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  // =========================================================================
  // PROVIDERS (customer search + saved)
  // =========================================================================

  /// All providers (shops and technicians), live.
  Stream<List<ProviderListing>> providersStream() {
    return _db
        .collection('users')
        .where('role', isEqualTo: 'provider')
        .where('isPosted', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.docs.map(ProviderListing.fromFirestore).toList());
  }

  /// One-time fetch of all providers.
  Future<List<ProviderListing>> fetchProviders() async {
    final snap = await _db
        .collection('users')
        .where('role', isEqualTo: 'provider')
        .where('isPosted', isEqualTo: true)
        .get();
    return snap.docs.map(ProviderListing.fromFirestore).toList();
  }

  /// The providers the customer saved (users/{uid}.savedProviders).
  Stream<List<ProviderListing>> savedProvidersStream() {
    if (_uid == null) return Stream.value([]);
    return _db
        .collection('users')
        .doc(_uid)
        .snapshots()
        .asyncMap((userDoc) async {
      final savedIds =
          List<String>.from(userDoc.data()?['savedProviders'] ?? const []);
      if (savedIds.isEmpty) return <ProviderListing>[];
      final results = <ProviderListing>[];
      for (var i = 0; i < savedIds.length; i += 10) {
        final end = i + 10 > savedIds.length ? savedIds.length : i + 10;
        final snap = await _db
            .collection('users')
            .where(FieldPath.documentId, whereIn: savedIds.sublist(i, end))
            .get();
        results.addAll(snap.docs
            .where((d) => d.data()['isPosted'] == true)
            .map(ProviderListing.fromFirestore));
      }
      return results;
    });
  }

  Future<bool> isProviderSaved(String providerId) async {
    if (_uid == null) return false;
    final doc = await _db.collection('users').doc(_uid).get();
    final saved = List<String>.from(doc.data()?['savedProviders'] ?? const []);
    return saved.contains(providerId);
  }

  Future<void> setProviderSaved(String providerId, bool saved) async {
    if (_uid == null) return;
    await _db.collection('users').doc(_uid).set({
      'savedProviders': saved
          ? FieldValue.arrayUnion([providerId])
          : FieldValue.arrayRemove([providerId]),
    }, SetOptions(merge: true));
  }

  // =========================================================================
  // CUSTOMER STREAMS
  // =========================================================================

  Stream<List<RepairRecord>> customerActiveRepairsStream() {
    if (_uid == null) return Stream.value([]);
    return _db
        .collection('repairs')
        .where('customerId', isEqualTo: _uid)
        .where('status', whereIn: ['Pending', 'Repairing', 'Issue'])
        .snapshots()
        .map((snap) =>
            snap.docs.map((doc) => RepairRecord.fromFirestore(doc)).toList());
  }

  Stream<List<RepairRecord>> customerAllRepairsStream() {
    if (_uid == null) return Stream.value([]);
    return _db
        .collection('repairs')
        .where('customerId', isEqualTo: _uid)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((doc) => RepairRecord.fromFirestore(doc)).toList());
  }

  Stream<List<AppNotification>> customerNotificationsStream() {
    if (_uid == null) return Stream.value([]);
    return _db
        .collection('notifications')
        .where('userId', isEqualTo: _uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => AppNotification.fromMap(doc.id, doc.data()))
            .toList());
  }

  /// Marks a single notification as read.
  Future<void> markNotificationRead(String id) async {
    await _db.collection('notifications').doc(id).update({'isRead': true});
  }

  Future<void> createQuoteRequest({
    required String providerId,
    required String providerName,
    required String device,
    required String issue,
    List<XFile> photos = const [],
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Not signed in');
    final photoUrls = <String>[];
    for (final photo in photos) {
      photoUrls.add(await _cloudinary.uploadImage(photo));
    }
    final name = user.displayName?.trim() ?? '';
    await _db.collection('quote_requests').add({
      'customerId': user.uid,
      'customerName': name.isEmpty ? 'Customer' : name,
      'providerId': providerId,
      'providerName': providerName,
      'device': device,
      'issue': issue,
      'photoUrls': photoUrls,
      'status': 'New',
      'receivedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<QuoteRequest>> customerQuoteRequestsStream() {
    if (_uid == null) return Stream.value([]);
    return _db
        .collection('quote_requests')
        .where('customerId', isEqualTo: _uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((doc) {
        final d = doc.data();
        final status = d['status'] as String? ?? 'New';
        return QuoteRequest(
          id: doc.id,
          device: d['device'] ?? '',
          provider: d['providerName'] ?? 'Provider',
          issue: d['issue'] ?? '',
          status: status == 'New' ? 'Waiting' : status,
          sentAt:
              (d['receivedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          price: (d['price'] as num?)?.toDouble(),
          eta: d['eta'],
          warranty: d['warranty'],
          note: d['note'],
        );
      }).toList()
        ..sort((a, b) => b.sentAt.compareTo(a.sentAt));
      return list;
    });
  }

  // =========================================================================
  // PROVIDER STREAMS
  // =========================================================================

  Stream<List<ShopJob>> providerJobsStream() {
    if (_uid == null) return Stream.value([]);
    return _db
        .collection('repairs')
        .where('providerId', isEqualTo: _uid)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((doc) {
              final data = doc.data();
              return ShopJob(
                id: doc.id,
                device: data['device'] ?? '',
                customer: data['customerName'] ?? 'Customer',
                tech: data['technicianName'] ?? 'Unassigned',
                status: data['status'] ?? 'Pending',
                progress: (data['progress'] as num?)?.toDouble() ?? 0,
                note: data['note'],
                updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
              );
            }).toList());
  }

  Stream<List<ShopQuoteRequest>> providerQuoteRequestsStream() {
    if (_uid == null) return Stream.value([]);
    return _db
        .collection('quote_requests')
        .where('providerId', isEqualTo: _uid)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((doc) {
        final data = doc.data();
        return ShopQuoteRequest(
          id: doc.id,
          device: data['device'] ?? '',
          customer: data['customerName'] ?? 'Customer',
          issue: data['issue'] ?? '',
          photoUrls: List<String>.from(data['photoUrls'] ?? const []),
          receivedAt:
              (data['receivedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          status: data['status'] ?? 'New',
          price: (data['price'] as num?)?.toDouble(),
          eta: data['eta'],
          warranty: data['warranty'],
          note: data['note'],
        );
      }).toList()
        ..sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
      return list;
    });
  }

  Future<void> updateRepairStatus(
      String repairId, String status, double progress) async {
    await _db.collection('repairs').doc(repairId).update({
      'status': status,
      'progress': progress,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> submitQuote({
    required String requestId,
    required double price,
    required String eta,
    required String warranty,
    required String note,
  }) async {
    await _db.collection('quote_requests').doc(requestId).update({
      'status': 'Quoted',
      'price': price,
      'eta': eta,
      'warranty': warranty,
      'note': note,
      'quotedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Technician / shop sends an estimate. Updates the quote doc AND drops
  /// a notification for the customer.
  Future<void> sendQuoteEstimate({
    required String quoteId,
    required double price,
    required String eta,
    required String warranty,
    String? note,
  }) async {
    final quoteRef = _db.collection('quote_requests').doc(quoteId);
    final quoteSnap = await quoteRef.get();
    if (!quoteSnap.exists) throw StateError('Quote request not found');
    final quote = quoteSnap.data()!;
    final customerId = quote['customerId'] as String?;
    final device = (quote['device'] as String?) ?? 'your device';
    final providerName = (quote['providerName'] as String?) ?? 'Your provider';

    await quoteRef.update({
      'status': 'Quoted',
      'price': price,
      'eta': eta,
      'warranty': warranty,
      'note': note,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (customerId == null || customerId.isEmpty) return;
    await _db.collection('notifications').add({
      'userId': customerId,
      'kind': 'quoteReceived',
      'title': 'Estimate received',
      'body': '$providerName replied to your $device quote request.',
      'actionLabel': 'View quote',
      'quoteId': quoteId,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Customer accepts or declines a quote. Updates the doc and notifies
  /// the technician/shop that sent it.
  Future<void> respondToQuote({
    required String quoteId,
    required bool accept,
  }) async {
    final quoteRef = _db.collection('quote_requests').doc(quoteId);
    final quoteSnap = await quoteRef.get();
    if (!quoteSnap.exists) throw StateError('Quote not found');
    final quote = quoteSnap.data()!;
    final providerId = quote['providerId'] as String?;
    final device = (quote['device'] as String?) ?? 'a device';
    final customerName = (quote['customerName'] as String?) ?? 'A customer';

    await quoteRef.update({
      'status': accept ? 'Accepted' : 'Declined',
      'respondedAt': FieldValue.serverTimestamp(),
    });

    if (providerId == null || providerId.isEmpty) return;
    await _db.collection('notifications').add({
      'userId': providerId,
      'kind': accept ? 'quoteAccepted' : 'quoteDeclined',
      'title': accept ? 'Quote accepted' : 'Quote declined',
      'body': accept
          ? '$customerName accepted your estimate for $device.'
          : '$customerName declined your estimate for $device.',
      'actionLabel': 'View quote',
      'quoteId': quoteId,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Technician starts the repair. Creates a repair doc, updates the quote,
  /// and notifies the customer.
  Future<void> startRepairFromQuote({
    required String quoteId,
    required String device,
  }) async {
    if (_uid == null) throw StateError('Not signed in');
    final quoteRef = _db.collection('quote_requests').doc(quoteId);
    final quoteSnap = await quoteRef.get();
    if (!quoteSnap.exists) throw StateError('Quote not found');

    final quote = quoteSnap.data()!;
    final customerId = quote['customerId'] as String;
    final customerName = quote['customerName'] as String? ?? 'Customer';
    final batch = _db.batch();

    final repairRef = _db.collection('repairs').doc();
    batch.set(repairRef, {
      'device': device,
      'customerId': customerId,
      'customerName': customerName,
      'providerId': _uid,
      'status': 'Repairing',
      'progress': 0.1,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    batch.update(quoteRef, {
      'status': 'In Progress',
      'startedAt': FieldValue.serverTimestamp(),
    });

    final notifRef = _db.collection('notifications').doc();
    batch.set(notifRef, {
      'userId': customerId,
      'kind': 'repairStarted',
      'title': 'Repair started',
      'body': 'Your $device repair has started.',
      'actionLabel': 'View repair',
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> updateProviderOnSiteLocation({
    required double latitude,
    required double longitude,
    required double accuracyMeters,
    String landmark = '',
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw Exception('Not signed in');
    await _db.collection('users').doc(uid).set({
      'latitude': latitude,
      'longitude': longitude,
      'locationLandmark': landmark,
      'locationAccuracyMeters': accuracyMeters,
      'locationVerifiedOnSite': true,
      'locationUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateProviderServiceArea({
    required String address,
    required String city,
    required String travelDistance,
    required double travelRadiusKm,
    required bool homeService,
    double? latitude,
    double? longitude,
    double? accuracyMeters,
    String landmark = '',
    bool verifiedOnSite = false,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Not signed in');
    final payload = <String, dynamic>{
      'address': address,
      'city': city,
      'travelDistance': travelDistance,
      'travelRadiusKm': travelRadiusKm,
      'homeService': homeService,
      'locationLandmark': landmark,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (latitude != null && longitude != null) {
      payload['latitude'] = latitude;
      payload['longitude'] = longitude;
      payload['locationVerifiedOnSite'] = verifiedOnSite;
      payload['locationUpdatedAt'] = FieldValue.serverTimestamp();
      if (accuracyMeters != null) {
        payload['locationAccuracyMeters'] = accuracyMeters;
      }
    }
    await _db
        .collection('users')
        .doc(uid)
        .set(payload, SetOptions(merge: true));
  }
}