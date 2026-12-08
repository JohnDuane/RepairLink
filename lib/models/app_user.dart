import 'package:cloud_firestore/cloud_firestore.dart';

/// A user profile stored at `users/{uid}` in Firestore.
///
/// Firestore stores `role` as 'customer' | 'provider' | 'admin'.
/// Providers also have a `providerType` ('technician' | 'shop').
class AppUser {
  final String uid;
  final String firstName;
  final String middleName;
  final String lastName;
  final String email;
  final String role; // 'customer', 'provider' or 'admin'
  final String? providerType; // 'technician' or 'shop' (providers only)
  final String? verificationStatus; // providers only
  final DateTime? createdAt;

  const AppUser({
    required this.uid,
    required this.firstName,
    this.middleName = '',
    required this.lastName,
    required this.email,
    required this.role,
    this.providerType,
    this.verificationStatus,
    this.createdAt,
  });

  /// Builds a brand-new profile from the registration step 3 choice.
  /// [signupRole] is 'Customer', 'Technician' or 'Shop'.
  factory AppUser.newSignup({
    required String uid,
    required String firstName,
    String middleName = '',
    required String lastName,
    required String email,
    required String signupRole,
  }) {
    final isProvider = signupRole != 'Customer';
    return AppUser(
      uid: uid,
      firstName: firstName,
      middleName: middleName,
      lastName: lastName,
      email: email,
      role: isProvider ? 'provider' : 'customer',
      providerType: isProvider ? signupRole.toLowerCase() : null,
      verificationStatus: isProvider ? 'unverified' : null,
    );
  }

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) {
    return AppUser(
      uid: uid,
      firstName: data['firstName'] as String? ?? '',
      middleName: data['middleName'] as String? ?? '',
      lastName: data['lastName'] as String? ?? '',
      email: data['email'] as String? ?? '',
      role: data['role'] as String? ?? 'customer',
      providerType: data['providerType'] as String?,
      verificationStatus: data['verificationStatus'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Used when writing a NEW profile (createdAt is set by the server).
  Map<String, dynamic> toMap() {
    return {
      'firstName': firstName,
      'middleName': middleName,
      'lastName': lastName,
      'name': fullName,
      'email': email,
      'role': role,
      if (providerType != null) 'providerType': providerType,
      if (verificationStatus != null) 'verificationStatus': verificationStatus,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  String get fullName => [firstName, middleName, lastName]
      .where((part) => part.isNotEmpty)
      .join(' ');

  bool get isProvider => role == 'provider';

  /// What the middleware switches on:
  /// 'admin', 'customer', 'technician' or 'shop'.
  String get homeRole {
    if (role == 'admin') return 'admin';
    if (isProvider) return providerType ?? 'technician';
    return 'customer';
  }
}