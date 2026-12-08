import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:repairlink/auth/registration/reg3.dart';
import 'package:repairlink/auth/registration/reg_widgets.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_inputs.dart';
import 'package:repairlink/utils/snackbars.dart';

/// Step 2: email and password. Creates the Firebase Auth account.
class RegAccount extends StatefulWidget {
  final String firstName;
  final String middleName;
  final String lastName;

  const RegAccount({
    super.key,
    required this.firstName,
    this.middleName = '',
    required this.lastName,
  });

  @override
  State<RegAccount> createState() => _RegAccountState();
}

class _RegAccountState extends State<RegAccount> {
  final _formKey = GlobalKey<FormState>();
  final _emailCon = TextEditingController();
  final _passCon = TextEditingController();
  final _confirmCon = TextEditingController();

  bool _hidePassword = true;
  bool _hideConfirm = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailCon.dispose();
    _passCon.dispose();
    _confirmCon.dispose();
    super.dispose();
  }

  String _errorMessage(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'That email is already registered.';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'weak-password':
        return 'Choose a stronger password.';
      case 'network-request-failed':
        return 'No connection. Check your internet and try again.';
      default:
        return 'Registration failed. Try again.';
    }
  }

  Future<void> _createAccount() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailCon.text.trim(),
        password: _passCon.text,
      );

      final fullName = [widget.firstName, widget.middleName, widget.lastName]
          .where((part) => part.isNotEmpty)
          .join(' ');
      await credential.user?.updateDisplayName(fullName);

      if (!mounted) return;

      // Replace this page so Back can't return to a step that would try to
      // create the same account again.
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => RegRole(
            firstName: widget.firstName,
            middleName: widget.middleName,
            lastName: widget.lastName,
          ),
        ),
      );
    } on FirebaseAuthException catch (e) {
      debugPrint('Register error: $e');
      showAppSnack(context, _errorMessage(e.code));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RegScaffold(
      step: 1,
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            const RegHeading(
              title: 'Create your login',
              subtitle: 'Use an email and a password.',
            ),
            TextFormField(
              controller: _emailCon,
              style: const TextStyle(color: Colors.white),
              keyboardType: TextInputType.emailAddress,
              decoration: appInputDecoration('Email'),
              validator: (value) {
                final email = value?.trim() ?? '';
                if (email.isEmpty) return 'Enter your email';
                final valid =
                    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
                if (!valid) return 'Enter a valid email';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _passCon,
              obscureText: _hidePassword,
              style: const TextStyle(color: Colors.white),
              decoration: appInputDecoration(
                'Password',
                suffixIcon: IconButton(
                  icon: Icon(
                    _hidePassword ? Icons.visibility : Icons.visibility_off,
                    color: Colors.white70,
                  ),
                  onPressed: () =>
                      setState(() => _hidePassword = !_hidePassword),
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) return 'Enter a password';
                if (value.length < 8) return 'Use at least 8 characters';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _confirmCon,
              obscureText: _hideConfirm,
              style: const TextStyle(color: Colors.white),
              decoration: appInputDecoration(
                'Confirm password',
                suffixIcon: IconButton(
                  icon: Icon(
                    _hideConfirm ? Icons.visibility : Icons.visibility_off,
                    color: Colors.white70,
                  ),
                  onPressed: () =>
                      setState(() => _hideConfirm = !_hideConfirm),
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Re-enter your password';
                }
                if (value != _passCon.text) return 'Passwords do not match';
                return null;
              },
            ),
            const SizedBox(height: 24),
            AppPrimaryButton(
              label: 'Create account',
              onPressed: _createAccount,
              isLoading: _isLoading,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _isLoading ? null : () => Navigator.pop(context),
              child: const Text(
                'Back',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          ],
        ),
      ),
    );
  }
}