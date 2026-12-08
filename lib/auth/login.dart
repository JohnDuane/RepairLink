import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:repairlink/auth/middleware.dart';
import 'package:repairlink/auth/registration/reg1.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_inputs.dart';
import 'package:repairlink/components/common/app_wordmark.dart';
import 'package:repairlink/components/common/or_divider.dart';
import 'package:repairlink/service/services.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final _emailCon = TextEditingController();
  final _passCon = TextEditingController();
  final _services = Services();

  bool _isObscured = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailCon.dispose();
    _passCon.dispose();
    super.dispose();
  }

  String _errorMessage(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'network-request-failed':
        return 'No connection. Check your internet and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Try again later.';
      default:
        // invalid-credential, user-not-found, wrong-password
        return 'Wrong email or password.';
    }
  }

  Future<void> _signInWithEmail() async {
    final email = _emailCon.text.trim();
    final password = _passCon.text;

    if (email.isEmpty || password.isEmpty) {
      showAppSnack(context, 'Enter your email and password.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      if (cred.user != null) {
        if (!mounted) return;
        await Middleware.redirect(context);
      }
    } on FirebaseAuthException catch (e) {
      showAppSnack(context, _errorMessage(e.code));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);

    try {
      final result = await _services.signInWithGoogle();
      if (result.user != null) {
        if (!mounted) return;
        await Middleware.redirect(context);
      }
    } catch (e) {
      debugPrint('Google sign-in error: $e');
      showAppSnack(context, 'Google sign-in failed. Try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(40),
            child: Column(
              children: [
                Image.asset('assets/rplogo.png', width: 130, height: 130),
                const SizedBox(height: 30),
                const AppWordmark(),
                const SizedBox(height: 40),

                TextFormField(
                  controller: _emailCon,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: Colors.white),
                  decoration: appInputDecoration(
                    'Email',
                    hint: 'Enter your email',
                  ),
                ),
                const SizedBox(height: 20),

                TextFormField(
                  controller: _passCon,
                  obscureText: _isObscured,
                  keyboardType: TextInputType.visiblePassword,
                  autocorrect: false,
                  enableSuggestions: false,
                  style: const TextStyle(color: Colors.white),
                  decoration: appInputDecoration(
                    'Password',
                    hint: 'Enter your password',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _isObscured ? Icons.visibility : Icons.visibility_off,
                        color: Colors.white70,
                      ),
                      onPressed: () =>
                          setState(() => _isObscured = !_isObscured),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                AppPrimaryButton(
                  label: 'Sign in',
                  onPressed: _signInWithEmail,
                  isLoading: _isLoading,
                ),
                const SizedBox(height: 10),

                const OrDivider(),
                const SizedBox(height: 15),

                GoogleAuthButton(
                  label: 'Sign in with Google',
                  onPressed: _isLoading ? null : _signInWithGoogle,
                ),
                const SizedBox(height: 15),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 5),
                      child: Text(
                        "Don't have an account?",
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const Register(),
                          ),
                        );
                      },
                      child: const Text(
                        'Sign up',
                        style: TextStyle(color: Colors.teal),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}