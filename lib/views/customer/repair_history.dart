import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/app_chips.dart';
import 'package:repairlink/components/common/app_inputs.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/models/repair_record.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';

import 'package:repairlink/data/dummy_data.dart';


/// Repair History: search, status filter chips, then repairs grouped by
/// status (Needs attention, Repairing, Pending, Completed).
class RepairHistoryPage extends StatefulWidget {
  const RepairHistoryPage({super.key});

  @override
  State<RepairHistoryPage> createState() => _RepairHistoryPageState();
}

class _RepairHistoryPageState extends State<RepairHistoryPage> {
  final _searchCon = TextEditingController();
  String _filter = 'All';

  // TODO: replace with Services().getRepairs() once Firestore is wired.
  final List<RepairRecord> _repairs = repairsCollection;

  static const _filters = ['All', 'Issue', 'Repairing', 'Pending', 'Complete'];

  // Section order and titles. Issues go first so they're never buried.
  static const _sections = [
    ('Issue', 'Needs attention'),
    ('Repairing', 'Repairing'),
    ('Pending', 'Pending'),
    ('Complete', 'Completed'),
  ];

  @override
  void dispose() {
    _searchCon.dispose();
    super.dispose();
  }

  List<RepairRecord> get _results {
    final query = _searchCon.text.trim().toLowerCase();
    return _repairs.where((r) {
      if (_filter != 'All' && r.status != _filter) return false;
      if (query.isEmpty) return true;
      return r.device.toLowerCase().contains(query) ||
          r.provider.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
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
                  const SizedBox(width: 4),
                  const Text(
                    'Repair History',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: AppSearchField(
                controller: _searchCon,
                hint: 'Search device or shop',
                onChanged: (_) => setState(() {}),
              ),
            ),

            // Filter chips
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final f = _filters[i];
                  final count = f == 'All'
                      ? _repairs.length
                      : _repairs.where((r) => r.status == f).length;
                  return AppFilterChip(
                    label: '$f ($count)',
                    selected: _filter == f,
                    onTap: () => setState(() => _filter = f),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),

            // Grouped list
            Expanded(
              child: results.isEmpty
                  ? const EmptyState(
                      icon: Icons.history,
                      title: 'No repairs found',
                      subtitle: 'Try a different search or filter.',
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      children: [
                        for (final (status, title) in _sections)
                          ..._buildSection(
                            title,
                            results.where((r) => r.status == status).toList(),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSection(String title, List<RepairRecord> items) {
    if (items.isEmpty) return const [];

    return [
      Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 10),
        child: Text(
          '$title (${items.length})',
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ),
      for (final r in items) ...[
        _RepairCard(
          repair: r,
          onTap: () => showComingSoon(context, r.device),
          onViewNote: () => showComingSoon(context, 'View note'),
          onMessage: () => showComingSoon(context, 'Message'),
        ),
        const SizedBox(height: 12),
      ],
    ];
  }
}

// ---------------------------------------------------------------------------
// Widgets (these move to components/ in step 2)
// ---------------------------------------------------------------------------

/// One card for every status, styled like the dashboard cards.
class _RepairCard extends StatelessWidget {
  final RepairRecord repair;
  final VoidCallback onTap;
  final VoidCallback onViewNote;
  final VoidCallback onMessage;

  const _RepairCard({
    required this.repair,
    required this.onTap,
    required this.onViewNote,
    required this.onMessage,
  });

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  String _dateLabel() {
    final d = repair.updatedAt;
    if (d == null) return '';
    final prefix = repair.status == 'Complete' ? 'Finished' : 'Updated';
    return '$prefix ${_months[d.month - 1]} ${d.day}';
  }

  @override
  Widget build(BuildContext context) {
    final isIssue = repair.status == 'Issue';
    final date = _dateLabel();

    return AppCard(
      onTap: onTap,
      borderColor: isIssue ? Colors.white38 : Colors.white12,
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
              const SizedBox(width: 8),
              _StatusBadge(status: repair.status),
            ],
          ),

          // Repairing: progress bar
          if (repair.status == 'Repairing') ...[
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
            const SizedBox(height: 6),
            Text(
              '${(repair.progress * 100).round()}% done',
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],

          // Issue: note + actions
          if (isIssue) ...[
            const SizedBox(height: 12),
            Text(
              repair.note ?? '',
              style: const TextStyle(color: Colors.white70, height: 1.4),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _LinkText(label: 'View note', onTap: onViewNote),
                _LinkText(label: 'Message', onTap: onMessage),
              ],
            ),
          ],

          if (date.isNotEmpty && !isIssue) ...[
            const SizedBox(height: 8),
            Text(
              date,
              style: const TextStyle(color: Colors.white38, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (Color? fill, Color border, Color text, IconData? icon) =
        switch (status) {
      'Repairing' => (AppColors.tealDark, AppColors.tealDark, Colors.white, null),
      'Issue' => (null, Colors.yellow, Colors.yellow, Icons.warning_amber_rounded),
      'Complete' => (
          Colors.teal.withValues(alpha: 0.15),
          Colors.teal.withValues(alpha: 0.4),
          Colors.tealAccent,
          Icons.check,
        ),
      _ => (null, Colors.teal, Colors.tealAccent, null), // Pending
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: text),
            const SizedBox(width: 4),
          ],
          Text(status, style: TextStyle(color: text, fontSize: 13)),
        ],
      ),
    );
  }
}

class _LinkText extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _LinkText({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          decoration: TextDecoration.underline,
          decorationColor: Colors.white,
        ),
      ),
    );
  }
}