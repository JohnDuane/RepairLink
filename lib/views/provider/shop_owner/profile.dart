import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:repairlink/auth/login.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/components/common/stat_box.dart';
import 'package:repairlink/components/logconmod.dart';
import 'package:repairlink/service/services.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';
import 'package:repairlink/views/provider/shop_owner/profile/mystaff/mystaff.dart';
import 'package:repairlink/views/provider/shop_owner/profile/repairhistory.dart';
import 'package:repairlink/views/provider/shop_owner/profile/custrev.dart';
import 'package:repairlink/views/provider/shop_owner/profile/sar.dart';
import 'package:repairlink/views/provider/shop_owner/profile/servicearea.dart';

import 'package:repairlink/data/dummy_data.dart';

/// Shop owner profile tab.
/// [onBack] is called by the back arrow (e.g. to switch back to the Home tab).
/// If it's null and the page was pushed with Navigator, it pops instead.
class ShopProfile extends StatelessWidget {
  final VoidCallback? onBack;

  const ShopProfile({super.key, this.onBack});

  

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
    final name = displayName.isEmpty ? 'Shop owner' : displayName;
    final email = user?.email ?? '';
    final phone =
        user?.phoneNumber ?? ''; // TODO: read from Firestore if stored there

    final canGoBack = onBack != null || Navigator.canPop(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        // Header
        Row(
          children: [
            SizedBox(
              width: 48,
              child: canGoBack
                  ? IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: onBack ?? () => Navigator.pop(context),
                    )
                  : null,
            ),
            const Expanded(
              child: Text(
                'Profile',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 48),
          ],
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
        if (email.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            email,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
        ],
        if (phone.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            phone,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
        ],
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
            for (var i = 0; i < shopProfileStats.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: StatBox(label: shopProfileStats[i].$1, count: shopProfileStats[i].$2),
              ),
            ],
          ],
        ),
        const SizedBox(height: 24),

        // Activity
        const SectionLabel('MY ACTIVITY'),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _ActivityTile(
                icon: Icons.groups_outlined,
                title: 'My staffs',
                // TODO: open the staff list page.
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const MyStaff())),
              ),
              const Divider(height: 1, color: Colors.white12),
              _ActivityTile(
                icon: Icons.history,
                title: 'Repair history',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ShopRepairHistory()),
                ),
              ),          
              const Divider(height: 1, color: Colors.white12),
              _ActivityTile(
                icon: Icons.star_border,
                title: 'Customer reviews',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CustomerReviews()),
                ),
              ),
              const Divider(height: 1, color: Colors.white12),
              _ActivityTile(
                icon: Icons.sell_outlined,
                title: 'Services and rates',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ShopSar()),
                ),
              ),
              const Divider(height: 1, color: Colors.white12),
              _ActivityTile(
                icon: Icons.location_on_outlined,
                title: 'Services areas',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ShopServiceArea()),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Log out
        SizedBox(
          height: 50,
          child: OutlinedButton.icon(
            onPressed: () => _logout(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.logout, size: 20),
            label: const Text('Log out', style: TextStyle(fontSize: 16)),
          ),
        ),
      ],
    );
  }
}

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

class _ActivityTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _ActivityTile({
    required this.icon,
    required this.title,
    required this.onTap,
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
            const Icon(Icons.chevron_right, color: Colors.white38),
          ],
        ),
      ),
    );
  }
}