import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:repairlink/auth/login.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/components/common/stat_box.dart';
import 'package:repairlink/components/logconmod.dart';
import 'package:repairlink/data/dummy_data.dart';
import 'package:repairlink/service/services.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';

import 'package:repairlink/views/provider/technician/profile/custrev.dart';
import 'package:repairlink/views/provider/technician/profile/repairhist.dart';
import 'package:repairlink/views/provider/technician/profile/shopinv.dart';
import 'package:repairlink/views/provider/technician/profile/sar.dart';

/// Technician profile tab: avatar, contact, stats, "My work" and log out.
class TechProfile extends StatelessWidget {
  const TechProfile({super.key});

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  Future<void> _logout(BuildContext context) async {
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
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName?.trim() ?? '';

    // The sample name and email only show when nobody is signed in or the
    // account has none (login is skipped while testing).
    // TODO: remove the fallbacks once login is back.
    final name = displayName.isEmpty ? techSampleName : displayName;
    final email = user?.email ?? techSampleEmail;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        // Header
        const Text(
          'Profile',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 20),

        // Avatar
        Center(
          child: _Avatar(
            initials: _initials(name),
            onCameraTap: () => showComingSoon(context, 'Change photo'),
          ),
        ),
        const SizedBox(height: 16),

        // Name & contact
        Text(
          name,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          email,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70),
        ),
        const SizedBox(height: 8),

        // Specialty + verification
        // TODO: read both from the technician's Firestore profile.
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              techSpecialty,
              style: TextStyle(color: Colors.tealAccent, fontSize: 13),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Text('·', style: TextStyle(color: Colors.white54)),
            ),
            _VerifiedBadge(verified: techVerified),
          ],
        ),
        const SizedBox(height: 14),

        // Edit profile
        Center(
          child: OutlinedButton(
            onPressed: () => showComingSoon(context, 'Edit profile'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white38),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: const Text('Edit profile'),
          ),
        ),
        const SizedBox(height: 20),

        // Stats
        Row(
          children: [
            for (var i = 0; i < techProfileStats.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: StatBox(
                  label: techProfileStats[i].$1,
                  count: techProfileStats[i].$2,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 24),

        // My work
        const SectionLabel('MY WORK'),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _WorkTile(
                icon: Icons.history,
                title: 'Repair history',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const TechRepairHistory(),
                  ),
                ),
              ),
              const Divider(height: 1, color: Colors.white12),
              _WorkTile(
                icon: Icons.star_border,
                title: 'Customer reviews',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const TechCustomerReviews(),
                  ),
                ),
              ),
              const Divider(height: 1, color: Colors.white12),
              _WorkTile(
                icon: Icons.storefront_outlined,
                title: 'Shop invitations',
                badge: techShopInvitationCount,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const TechShopInvitations(),
                  ),
                ),
              ),
              const Divider(height: 1, color: Colors.white12),
              _WorkTile(
                icon: Icons.sell_outlined,
                title: 'Services and rates',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const TechnicianServicesRates(),
                  ),
                ),
              ),
              const Divider(height: 1, color: Colors.white12),
              _WorkTile(
                icon: Icons.location_on_outlined,
                title: 'Service area',
                onTap: () => showComingSoon(context, 'Service area'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Log out
        AppOutlinedButton(
          label: 'Log out',
          icon: Icons.logout,
          onPressed: () => _logout(context),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Widgets
// ---------------------------------------------------------------------------

class _Avatar extends StatelessWidget {
  final String initials;
  final VoidCallback onCameraTap;

  const _Avatar({required this.initials, required this.onCameraTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 104,
      height: 104,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.teal.withValues(alpha: 0.15),
              border: Border.all(color: Colors.teal, width: 2),
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: const TextStyle(
                color: Colors.teal,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 4,
            child: GestureDetector(
              onTap: onCameraTap,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.tealDark,
                  border: Border.all(color: AppColors.bg, width: 2),
                ),
                child: const Icon(
                  Icons.camera_alt,
                  size: 15,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small pill: teal "Verified" or grey "Not verified".
class _VerifiedBadge extends StatelessWidget {
  final bool verified;

  const _VerifiedBadge({required this.verified});

  @override
  Widget build(BuildContext context) {
    final color = verified ? Colors.tealAccent : Colors.white54;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: verified ? Colors.teal.withValues(alpha: 0.15) : null,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: verified
              ? Colors.teal.withValues(alpha: 0.4)
              : Colors.white24,
        ),
      ),
      child: Text(
        verified ? 'Verified' : 'Not verified',
        style: TextStyle(color: color, fontSize: 12),
      ),
    );
  }
}

/// Row inside the MY WORK card: icon, title, optional count badge, chevron.
class _WorkTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final int badge;
  final VoidCallback onTap;

  const _WorkTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.teal.withValues(alpha: 0.15),
              ),
              child: Icon(icon, size: 18, color: Colors.teal),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (badge > 0) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.amber.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  '$badge',
                  style: const TextStyle(
                    color: Colors.amber,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            const Icon(Icons.chevron_right, color: Colors.white38),
          ],
        ),
      ),
    );
  }
}