import 'package:flutter/material.dart';

/// Every hard-coded hex color in the app lives here.
/// (Colors.teal, Colors.white70 and friends can stay inline.)
class AppColors {
  AppColors._();

  static const bg = Color(0xFF121212); // page background
  static const card = Color(0xFF1B1B1B); // cards, sheets, dialogs
  static const cardAlt = Color(0xFF1E1E1E); // role cards in registration
  static const surface = Color(0xFF193333); // inputs, chips, action circles
  static const tealDark = Color(0xFF1F5F6B); // selected chips, status pills
  static const imageBg = Color(0xFF1A3A3A); // image placeholders
  static const mapBg = Color(0xFF162626); // map placeholder
}