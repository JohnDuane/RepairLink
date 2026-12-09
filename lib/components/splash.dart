import 'dart:async';

import 'package:flutter/material.dart';
import 'package:repairlink/auth/login.dart';
import 'package:repairlink/components/common/app_wordmark.dart';
import 'package:repairlink/theme/app_colors.dart';

//Temporary Skipping login page and going to HomePage
import 'package:repairlink/views/provider/shop_owner/homepage.dart';
import 'package:repairlink/views/provider/technician/homepage.dart';
import 'package:repairlink/views/customer/homepage.dart';
import 'package:repairlink/views/admin/homepage.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();

    _timer = Timer(const Duration(seconds: 5), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const Login()),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('assets/rplogo.png', width: 130, height: 130),
            const SizedBox(height: 40),
            const AppWordmark(),
          ],
        ),
      ),
    );
  }
}