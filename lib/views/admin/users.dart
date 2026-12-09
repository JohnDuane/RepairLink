import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/app_chips.dart';
import 'package:repairlink/components/common/app_inputs.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/data/dummy_data.dart';
import 'package:repairlink/models/admin_user_entry.dart';
import 'package:repairlink/theme/app_colors.dart';

class AdminUsers extends StatefulWidget {
  const AdminUsers({super.key});

  @override
  State<AdminUsers> createState() => _AdminUsersState();
}

class _AdminUsersState extends State<AdminUsers> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'All';

  static const List<String> _filters = [
    'All',
    'Customers',
    'Technicians',
    'Shops',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<AdminUserEntry> get _filteredUsers {
    final query = _searchController.text.trim().toLowerCase();

    return adminUsersCollection.where((user) {
      final matchesRole = switch (_selectedFilter) {
        'Customers' => user.role == 'Customer',
        'Technicians' => user.role == 'Technician',
        'Shops' => user.role == 'Shop',
        _ => true,
      };

      if (!matchesRole) return false;
      if (query.isEmpty) return true;

      return user.name.toLowerCase().contains(query) ||
          user.email.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final users = _filteredUsers;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              const Text(
                'Users',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Customers, technicians and shops',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),

              // Search Field (preset)
              AppSearchField(
                controller: _searchController,
                hint: 'Search name or email',
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 14),

              // Role Filter Chips (preset)
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _filters.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final filter = _filters[index];
                    return AppFilterChip(
                      label: filter,
                      selected: _selectedFilter == filter,
                      onTap: () => setState(() => _selectedFilter = filter),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Users Directory List inside a unified AppCard container
              Expanded(
                child: users.isEmpty
                    ? const EmptyState(
                        icon: Icons.people_outline,
                        title: 'No users found',
                        subtitle: 'Try a different name, email, or role filter.',
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: AppCard(
                          padding: EdgeInsets.zero,
                          child: ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: users.length,
                            separatorBuilder: (_, __) => const Divider(
                              height: 1,
                              thickness: 1,
                              color: Colors.white12,
                            ),
                            itemBuilder: (context, index) {
                              final user = users[index];
                              return _AdminUserRow(
                                user: user,
                                onTap: () {
                                  // TODO: Navigate to user details / verification modal
                                },
                              );
                            },
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminUserRow extends StatelessWidget {
  final AdminUserEntry user;
  final VoidCallback onTap;

  const _AdminUserRow({
    required this.user,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // Initials Avatar
            CircleAvatar(
              radius: 21,
              backgroundColor: Colors.teal.withValues(alpha: 0.25),
              child: Text(
                user.initials,
                style: const TextStyle(
                  color: Colors.tealAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 14),

            // Name & Role · Date
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${user.role} · ${user.joinedLabel}',
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),

            // Status Pill
            _UserStatusBadge(status: user.status),
          ],
        ),
      ),
    );
  }
}

class _UserStatusBadge extends StatelessWidget {
  final String status;

  const _UserStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (Color textColor, Color borderColor, Color bgColor) =
        switch (status) {
      'Active' || 'Verified' => (
          Colors.tealAccent,
          Colors.teal.withValues(alpha: 0.55),
          Colors.teal.withValues(alpha: 0.14),
        ),
      'Unverified' => (
          Colors.amber,
          Colors.amber.withValues(alpha: 0.55),
          Colors.amber.withValues(alpha: 0.12),
        ),
      'Suspended' => (
          Colors.redAccent,
          Colors.redAccent.withValues(alpha: 0.55),
          Colors.redAccent.withValues(alpha: 0.12),
        ),
      _ => (
          Colors.white70,
          Colors.white24,
          Colors.white10,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}