import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class Services {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static Future<void>? _googleInitFuture;

  Future<void> _initGoogle() {
    return _googleInitFuture ??= GoogleSignIn.instance.initialize();
  }

  /// [role] is 'Customer', 'Technician' or 'Shop'.
  Future<void> addUser({
    required String uid,
    required String firstName,
    String middleName = '',
    required String lastName,
    required String email,
    required String role,
  }) async {
    final isProvider = role != 'Customer';
    final fullName = [firstName, middleName, lastName]
        .where((part) => part.isNotEmpty)
        .join(' ');

    await _db.collection('users').doc(uid).set({
      'firstName': firstName,
      'middleName': middleName,
      'lastName': lastName,
      'name': fullName,
      'email': email,
      'role': isProvider ? 'provider' : 'customer',
      if (isProvider) 'providerType': role.toLowerCase(),
      if (isProvider) 'verificationStatus': 'unverified',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Returns 'admin', 'customer', 'technician' or 'shop'.
  /// Returns null when the user has no profile yet (registration unfinished).
  Future<String?> getUserRole(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;

    final data = doc.data();
    if (data == null) return null;

    if (data['role'] == 'admin') return 'admin';

    if (data['role'] == 'provider') {
      return (data['providerType'] as String?) ?? 'technician';
    }
    return 'customer';
  }

  /// Signs in with Google only. The Firestore profile is created later,
  /// in registration step 3, after the user picks a role.
  Future<UserCredential> signInWithGoogle() async {
    await _initGoogle();

    final googleUser = await GoogleSignIn.instance.authenticate();
    final credential = GoogleAuthProvider.credential(
      idToken: googleUser.authentication.idToken,
    );

    return await FirebaseAuth.instance.signInWithCredential(credential);
  }

  /// Signs out of Firebase and Google (so the account picker shows again).
  Future<void> signOut() async {
    try {
      await _initGoogle();
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Not signed in with Google, nothing to do.
    }
    await FirebaseAuth.instance.signOut();
  }
}