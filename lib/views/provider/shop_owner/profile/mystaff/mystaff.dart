import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/components/common/stat_box.dart';
import 'package:repairlink/models/staff_member.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';
import 'package:repairlink/views/provider/shop_owner/profile/mystaff/pendingreq.dart';
import 'package:repairlink/views/provider/shop_owner/profile/mystaff/addstaff.dart';
import 'package:repairlink/models/staff_request.dart';

import 'package:repairlink/data/dummy_data.dart';

/// Shop owner "My staffs" page: counts, manage actions and the team list.
class MyStaff extends StatefulWidget {
  const MyStaff({super.key});

  @override
  State<MyStaff> createState() => _MyStaffState();
}

class _MyStaffState extends State<MyStaff> {
  // TODO: load these from Firestore instead of the sample data.
  final List<StaffMember> _staff = staffCollection;
  int _pending = staffRequestsCollection.length;

  int get _free => _staff.where((s) => !s.busy).length;

  @override
  Widget build(BuildContext context) {
    final stats = [
      ('Staffs', _staff.length),
      ('Free', _free),
      ('Pending', _pending),
    ];

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Expanded(
                    child: Text(
                      'My staffs',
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
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  // Stats
                  Row(
                    children: [
                      for (var i = 0; i < stats.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(
                          child: StatBox(
                            label: stats[i].$1,
                            count: stats[i].$2,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Manage
                  const SectionLabel('MANAGE'),
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _ManageTile(
                          icon: Icons.schedule,
                          title: 'Pending requests',
                          badge: _pending,
                          // TODO: push PendingRequests (pendingreq.dart).
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => PendingRequests(
                                onChanged: (n) => setState(() => _pending = n),
                              ),
                            ),
                          ),
                        ),
                        const Divider(height: 1, color: Colors.white12),
                        _ManageTile(
                          icon: Icons.person_add_alt_outlined,
                          title: 'Add technician',
                          // TODO: push AddStaff (addstaff.dart).
                          onTap: () async {
                          final sent = await Navigator.push<StaffRequest>(
                            context,
                            MaterialPageRoute(builder: (context) => const AddStaff()),
                          );
                          if (sent != null && context.mounted) {
                            showAppSnack(context, 'Invite sent to ${sent.name}.');
                          }
                        },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Team
                  const SectionLabel('YOUR TEAM'),
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < _staff.length; i++) ...[
                          if (i > 0)
                            const Divider(height: 1, color: Colors.white12),
                          _StaffRow(
                            member: _staff[i],
                            onTap: () =>
                                showComingSoon(context, _staff[i].name),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Widgets
// ---------------------------------------------------------------------------

/// Row inside the MANAGE card: teal icon, title, optional count badge, chevron.
class _ManageTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final int badge;
  final VoidCallback onTap;

  const _ManageTile({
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Row(
          children: [
            Icon(icon, color: Colors.teal, size: 22),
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                  border:
                      Border.all(color: Colors.amber.withValues(alpha: 0.4)),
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

/// One technician in the team list: name, specialty and a Busy / Free label.
class _StaffRow extends StatelessWidget {
  final StaffMember member;
  final VoidCallback onTap;

  const _StaffRow({required this.member, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    member.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    member.specialty,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            Text(
              member.busy ? 'Busy' : 'Free',
              style: TextStyle(
                color: member.busy ? Colors.amber : Colors.tealAccent,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}