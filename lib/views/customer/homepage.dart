import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/stat_box.dart';
import 'package:repairlink/components/custbotnav.dart';
import 'package:repairlink/models/repair.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/views/customer/notification.dart';
import 'package:repairlink/views/customer/profile.dart';
import 'package:repairlink/views/customer/repair_history.dart';
import 'package:repairlink/views/customer/searchpage.dart';

import 'package:repairlink/data/dummy_data.dart';

/// Customer homepage: bottom nav + the four tabs.
class CustomerHome extends StatefulWidget {
  const CustomerHome({super.key});

  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  int _index = 0;
  int _unread = 3;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: [
            const _Dashboard(),
            CustomerSearch(onBack: () => setState(() => _index = 0)),
            CustomerNotifications(
              onUnreadChanged: (n) {
                if (n != _unread) setState(() => _unread = n);
              },
            ),
            CustomerProfile(onBack: () => setState(() => _index = 0)),
          ],
        ),
      ),
      bottomNavigationBar: CustBotNav(
        currentIndex: _index,
        notificationCount: _unread,
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard();

  String _firstName() {
    final name = FirebaseAuth.instance.currentUser?.displayName?.trim() ?? '';
    if (name.isEmpty) return 'there';
    return name.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      children: [
        Text(
          'Hi, ${_firstName()}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 36,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          "Here's your repair overview",
          style: TextStyle(color: Colors.white60, fontSize: 18),
        ),
        const SizedBox(height: 24),

        // Status tiles
        Row(
          children: [
            for (var i = 0; i < customerStatusCounts.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: StatBox(
                  label: customerStatusCounts[i].$1,
                  count: customerStatusCounts[i].$2,
                  accentTop: true,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 24),

        // Active repairs
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Active repairs',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const RepairHistoryPage(),
                ),
              ),
              child: const Text(
                'See all',
                style: TextStyle(color: Colors.white70),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (final repair in dashboardRepairsCollection) ...[
          repair.status == RepairStatus.issue
              ? _IssueCard(repair: repair)
              : _RepairingCard(repair: repair),
          const SizedBox(height: 12),
        ],

        // Chart
        _MonthlyChart(data: customerRepairsPerMonth),
      ],
    );
  }
}

class _RepairingCard extends StatelessWidget {
  final Repair repair;

  const _RepairingCard({required this.repair});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      repair.device,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      repair.provider,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.tealDark,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Repairing',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: repair.progress,
              minHeight: 6,
              backgroundColor: Colors.white12,
              color: Colors.teal,
            ),
          ),
          const SizedBox(height: 8),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Pending',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              Text(
                'Repairing',
                style: TextStyle(
                  color: Colors.teal,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Complete',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IssueCard extends StatelessWidget {
  final Repair repair;

  const _IssueCard({required this.repair});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      repair.device,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      repair.provider,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white54),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Issue',
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            repair.note ?? '',
            style: const TextStyle(color: Colors.white70, height: 1.4),
          ),
          const SizedBox(height: 12),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'View note',
                style: TextStyle(
                  color: Colors.white,
                  decoration: TextDecoration.underline,
                  decorationColor: Colors.white,
                ),
              ),
              Text(
                'Message',
                style: TextStyle(
                  color: Colors.white,
                  decoration: TextDecoration.underline,
                  decorationColor: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MonthlyChart extends StatelessWidget {
  final List<(String, int)> data;

  const _MonthlyChart({required this.data});

  @override
  Widget build(BuildContext context) {
    final maxValue = data.map((e) => e.$2).reduce((a, b) => a > b ? a : b);
    const maxBarHeight = 90.0;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Repairs per month',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: maxBarHeight + 24,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < data.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          height: maxBarHeight * data[i].$2 / maxValue,
                          decoration: BoxDecoration(
                            color: Colors.teal.withValues(
                              alpha: i == data.length - 1 ? 0.85 : 0.5,
                            ),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          data[i].$1,
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}