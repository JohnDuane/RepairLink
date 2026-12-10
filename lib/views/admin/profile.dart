import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/components/logconmod.dart';
import 'package:repairlink/theme/app_colors.dart';

import 'package:repairlink/views/admin/profile/pa.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:repairlink/auth/login.dart';
import 'package:repairlink/service/services.dart';

class AdminProfile extends StatefulWidget {
  const AdminProfile({super.key});

  @override
  State<AdminProfile> createState() => _AdminProfileState();
}

class _AdminProfileState extends State<AdminProfile> {
  
  String get _adminName {
    final n = FirebaseAuth.instance.currentUser?.displayName?.trim() ?? '';
    return n.isEmpty ? 'Admin' : n;
  }

  String get _adminEmail => FirebaseAuth.instance.currentUser?.email ?? '';

  String get _initials {
    final parts = _adminName.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  Future<void> _handleLogout(BuildContext context) async {
    final confirmed = await showLogoutConfirm(context);
    if (!confirmed || !context.mounted) return;

    await Services().signOut();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const Login()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Header Title
              const Text(
                'Profile',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),

              // Avatar with camera/edit badge
              Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.teal.withValues(alpha: 0.6),
                        width: 1.5,
                      ),
                      color: Colors.teal.withValues(alpha: 0.12),
                    ),
                    child: Center(                      // was: const Center(
                      child: Text(
                        _initials,                      // was: 'JR'
                        style: const TextStyle(
                          color: Colors.tealAccent,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 2,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.teal.withValues(alpha: 0.8),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.bg,
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.camera_alt,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Admin Name & Email
              Text(
                _adminName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _adminEmail,
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),

              // Edit Profile Button
              SizedBox(
                height: 38,
                child: OutlinedButton(
                  onPressed: () {
                    // TODO: Handle Edit Profile action
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white24, width: 1.2),
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    shape: StadiumBorder(),
                  ),
                  child: const Text(
                    'Edit profile',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Section Label: MY WORK
              const Align(
                alignment: Alignment.centerLeft,
                child: SectionLabel('MY WORK'),
              ),

              // Menu Card
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _MenuListItem(
                      icon: Icons.history,
                      title: 'Verification Request',
                      onTap: () {
                        // TODO: Navigate to verification requests list
                      },
                    ),
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: Colors.white10,
                    ),
                    _MenuListItem(
                      icon: Icons.campaign_outlined,
                      title: 'Platform Announcement',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const PlatformAnnouncementsPage(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Log out Button
              AppOutlinedButton(
                label: 'Log out',
                icon: Icons.logout,
                onPressed: () => _handleLogout(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuListItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _MenuListItem({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.teal.withValues(alpha: 0.12),
              ),
              child: Icon(
                icon,
                color: Colors.tealAccent,
                size: 18,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: Colors.white38,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}