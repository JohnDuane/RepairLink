import 'package:flutter/material.dart';
import 'package:repairlink/components/adminbotnav.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/data/dummy_data.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/views/admin/profile.dart';
import 'package:repairlink/views/admin/reports.dart';
import 'package:repairlink/views/admin/users.dart';
import 'package:repairlink/views/admin/reports.dart';

class AdminHome extends StatefulWidget {
  const AdminHome({super.key});

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int _currentIndex = 0;

  void _onNavTap(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _AdminDashboardTab(
        onTapVerifications: () => _onNavTap(1), // Navigate to Users tab
        onTapReports: () => _onNavTap(2), // Navigate to Reports tab
        onTapIssues: () => _onNavTap(2), // Navigate to Reports/Issues
      ),
      const AdminUsers(),
      const AdminReports(),
      const AdminProfile(),
    ];

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(child: pages[_currentIndex]),
      bottomNavigationBar: AdminBotNav(
        currentIndex: _currentIndex,
        onTap: _onNavTap,
        reportCount: adminOpenReportsCount,
      ),
    );
  }
}

class _AdminDashboardTab extends StatelessWidget {
  final VoidCallback onTapVerifications;
  final VoidCallback onTapReports;
  final VoidCallback onTapIssues;

  const _AdminDashboardTab({
    required this.onTapVerifications,
    required this.onTapReports,
    required this.onTapIssues,
  });

  String _formatNumber(int number) {
    final str = number.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(str[i]);
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hi, Admin',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    "Here's the platform overview",
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              CircleAvatar(
                radius: 22,
                backgroundColor: Colors.teal.withValues(alpha: 0.25),
                child: const Text(
                  'AD',
                  style: TextStyle(
                    color: Colors.tealAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 2x2 Overview Grid
          Row(
            children: [
              Expanded(
                child: _AdminStatTile(
                  value: _formatNumber(adminTotalUsers),
                  label: 'Total users',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _AdminStatTile(
                  value: _formatNumber(adminProvidersCount),
                  label: 'Providers',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _AdminStatTile(
                  value: _formatNumber(adminActiveRepairs),
                  label: 'Active repairs',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _AdminStatTile(
                  value: _formatNumber(adminAwaitingVerification),
                  label: 'Awaiting verification',
                  topAccentColor: Colors.amber,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Needs Attention Section
          const SectionLabel('NEEDS ATTENTION'),
          _AttentionTile(
            icon: Icons.verified_user_outlined,
            title: '$adminPendingVerificationsCount verifications pending',
            subtitle: adminOldestVerificationWait,
            onTap: onTapVerifications,
          ),
          const SizedBox(height: 10),
          _AttentionTile(
            icon: Icons.flag_outlined,
            title: '$adminOpenReportsCount open reports',
            subtitle: adminOpenReportsNote,
            onTap: onTapReports,
          ),
          const SizedBox(height: 10),
          _AttentionTile(
            icon: Icons.warning_amber_rounded,
            title: '$adminRepairsWithIssuesCount repairs with issues',
            subtitle: adminRepairsWithIssuesNote,
            onTap: onTapIssues,
          ),
          const SizedBox(height: 24),

          // New Sign-ups Bar Chart Card
          AppCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'New sign-ups per month',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                _SignUpsBarChart(data: adminSignUpsPerMonth),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Stat card tailored to the left-aligned Admin overview grid with optional
/// top accent border (e.g., amber for "Awaiting verification").
class _AdminStatTile extends StatelessWidget {
  final String value;
  final String label;
  final Color topAccentColor;

  const _AdminStatTile({
    required this.value,
    required this.label,
    this.topAccentColor = Colors.teal,
  });

  @override
  Widget build(BuildContext context) {
    final sideBorder = BorderSide(color: Colors.teal.withValues(alpha: 0.35));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.teal.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border(
          top: BorderSide(color: topAccentColor, width: 2),
          left: sideBorder,
          right: sideBorder,
          bottom: sideBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

/// Actionable alert row inside the "NEEDS ATTENTION" list.
class _AttentionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AttentionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.amber.withValues(alpha: 0.12),
              border: Border.all(
                color: Colors.amber.withValues(alpha: 0.45),
              ),
            ),
            child: Icon(icon, color: Colors.amber, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right,
            color: Colors.white54,
            size: 22,
          ),
        ],
      ),
    );
  }
}

/// Simple bar chart displaying monthly sign-ups, highlighting the latest month.
class _SignUpsBarChart extends StatelessWidget {
  final List<(String, int)> data;

  const _SignUpsBarChart({required this.data});

  @override
  Widget build(BuildContext context) {
    final maxValue = data.fold<int>(
      1,
      (prev, item) => item.$2 > prev ? item.$2 : prev,
    );
    const double maxBarHeight = 110;

    return SizedBox(
      height: maxBarHeight + 28,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (int i = 0; i < data.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    height: (data[i].$2 / maxValue) * maxBarHeight,
                    decoration: BoxDecoration(
                      color: i == data.length - 1
                          ? Colors.teal
                          : Colors.teal.withValues(alpha: 0.55),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    data[i].$1,
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Temporary placeholder until users.dart, reports.dart, and profile.dart are implemented.
class _PlaceholderTab extends StatelessWidget {
  final String title;
  const _PlaceholderTab({required this.title});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        title,
        style: const TextStyle(color: Colors.white70, fontSize: 18),
      ),
    );
  }
}