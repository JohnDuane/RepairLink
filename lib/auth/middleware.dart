import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:repairlink/auth/login.dart';
import 'package:repairlink/auth/registration/reg3.dart';
import 'package:repairlink/service/services.dart';
import 'package:repairlink/views/admin/homepage.dart';
import 'package:repairlink/views/customer/homepage.dart';
import 'package:repairlink/views/provider/shop_owner/homepage.dart';
import 'package:repairlink/views/provider/technician/homepage.dart';

/// Role middleware. Call it right after login or registration:
///
///   await Middleware.redirect(context);
///
/// It checks the signed-in user's role in Firestore and pushes straight to
/// that role's homepage.
///
///   admin      -> lib/views/admin/homepage.dart
///   customer   -> lib/views/customer/homepage.dart
///   technician -> lib/views/provider/technician/homepage.dart
///   shop       -> lib/views/provider/shop_owner/homepage.dart
///
/// Nobody signed in -> Login. No profile yet (unfinished signup) -> step 3.
class Middleware {
  static Future<void> redirect(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;

    Widget page;

    if (user == null) {
      page = const Login();
    } else {
      try {
        final role = await Services().getUserRole(user.uid);

        switch (role) {
          case 'admin':
            page = const AdminHome();
            break;
          case 'customer':
            page = const CustomerHome();
            break;
          case 'technician':
            page = const TechHome();
            break;
          case 'shop':
            page = const ShopHome();
            break;
          default:
            page = const RegRole();
        }
      } catch (e) {
        debugPrint('Middleware error: $e');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Couldn't load your account. Try again.")),
          );
        }
        return;
      }
    }

    if (!context.mounted) return;

    // Replaces the whole stack so Back can't return to login or registration.
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => page),
      (route) => false,
    );
  }
}