import 'package:flutter/material.dart';
import 'package:repairlink/auth/login.dart';
import 'package:repairlink/auth/middleware.dart';
import 'package:repairlink/auth/registration/reg2.dart';
import 'package:repairlink/auth/registration/reg_widgets.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_inputs.dart';
import 'package:repairlink/components/common/or_divider.dart';
import 'package:repairlink/service/services.dart';
import 'package:repairlink/utils/snackbars.dart';

/// Step 1: first, middle and last name. Also holds "Sign up with Google",
/// which skips step 2 and goes straight to step 3.
class Register extends StatefulWidget {
  const Register({super.key});

  @override
  State<Register> createState() => _RegisterState();
}

class _RegisterState extends State<Register> {
  final _formKey = GlobalKey<FormState>();
  final _firstCon = TextEditingController();
  final _middleCon = TextEditingController();
  final _lastCon = TextEditingController();
  final _services = Services();

  bool _isLoading = false;

  @override
  void dispose() {
    _firstCon.dispose();
    _middleCon.dispose();
    _lastCon.dispose();
    super.dispose();
  }

  void _next() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RegAccount(
          firstName: _firstCon.text.trim(),
          middleName: _middleCon.text.trim(),
          lastName: _lastCon.text.trim(),
        ),
      ),
    );
  }

  Future<void> _googleSignIn() async {
    setState(() => _isLoading = true);

    try {
      await _services.signInWithGoogle();
      if (!mounted) return;

      // The middleware sends existing users to their homepage and new
      // Google users to step 3 (role), so step 2 is skipped.
      await Middleware.redirect(context);
    } catch (e) {
      debugPrint('Google sign-in error: $e');
      showAppSnack(context, 'Google sign-in failed. Try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RegScaffold(
      step: 0,
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            const RegHeading(
              title: "What's your name?",
              subtitle: 'Tell us who you are.',
            ),
            TextFormField(
              controller: _firstCon,
              style: const TextStyle(color: Colors.white),
              textCapitalization: TextCapitalization.words,
              decoration: appInputDecoration('First name'),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Enter your first name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _middleCon,
              style: const TextStyle(color: Colors.white),
              textCapitalization: TextCapitalization.words,
              decoration: appInputDecoration('Middle name (optional)'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _lastCon,
              style: const TextStyle(color: Colors.white),
              textCapitalization: TextCapitalization.words,
              decoration: appInputDecoration('Last name'),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Enter your last name';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            AppPrimaryButton(label: 'Next', onPressed: _next),
            const SizedBox(height: 16),
            const OrDivider(),
            const SizedBox(height: 16),
            GoogleAuthButton(
              label: 'Sign up with Google',
              onPressed: _isLoading ? null : _googleSignIn,
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Already have an account? ',
                  style: TextStyle(color: Colors.white70),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (context) => const Login()),
                    );
                  },
                  child: const Text(
                    'Sign in',
                    style: TextStyle(
                      color: Colors.teal,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}