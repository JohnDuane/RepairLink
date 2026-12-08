import 'package:flutter/material.dart';
import 'package:repairlink/theme/app_colors.dart';

class AdminHome extends StatefulWidget {
  const AdminHome({super.key});

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Center(
          child: Text('WELCOME ADMIN', style: TextStyle(color: Colors.red)),
        ),
      ),
    );
  }
}