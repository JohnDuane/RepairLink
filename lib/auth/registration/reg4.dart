import 'package:flutter/material.dart';
import 'package:repairlink/auth/middleware.dart';
import 'package:repairlink/auth/registration/reg_widgets.dart';
import 'package:repairlink/components/common/app_buttons.dart';

/// Step 4: success screen. [role] is 'Customer', 'Technician' or 'Shop'.
class RegDone extends StatelessWidget {
  final String role;

  const RegDone({super.key, required this.role});

  void _goHome(BuildContext context) {
    // The middleware detects the saved role and opens that homepage.
    Middleware.redirect(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: RegScaffold(
        step: 3,
        child: Column(
          children: [
            const SizedBox(height: 16),
            const Icon(
              Icons.check_circle_outline,
              size: 96,
              color: Colors.teal,
            ),
            const SizedBox(height: 24),
            const Text(
              "You're all set!",
              style: TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'You have successfully made an account.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 15),
            ),
            const SizedBox(height: 32),
            AppPrimaryButton(
              label: 'Go to homepage',
              onPressed: () => _goHome(context),
            ),
          ],
        ),
      ),
    );
  }
}