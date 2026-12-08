import 'package:flutter/material.dart';

/// One snackbar helper for the whole app.
/// Replaces _snack, regSnack, _comingSoon and _showComingSoon.
void showAppSnack(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Placeholder for features that are not built yet.
void showComingSoon(BuildContext context, String title) {
  showAppSnack(context, '$title — coming soon');
}