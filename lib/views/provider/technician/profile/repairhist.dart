import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/app_chips.dart';
import 'package:repairlink/components/common/app_inputs.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/data/dummy_data.dart';
import 'package:repairlink/models/shop_job.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _date(DateTime d) => '${_months[d.month - 1]} ${d.day}';

/// Technician "Repair history" page: search, status chips, then every job
/// grouped by status (Needs attention, Repairing, Pending, Completed).
class TechRepairHistory extends StatefulWidget {
  const TechRepairHistory({super.key});

  @override
  State<TechRepairHistory> createState() => _TechRepairHistoryState();
}

class _TechRepairHistoryState extends State<TechRepairHistory> {
  static const _filters = ['All', 'Issue', 'Repairing', 'Pending', 'Complete'];

  // Section order and titles. Issues go first so they're never buried.
  static const _sections = [
    ('Issue', 'Needs attention'),
    ('Repairing', 'Repairing'),
    ('Pending', 'Pending'),
    ('Complete', 'Completed'),
  ];

  final _searchCon = TextEditingController();
  String _filter = 'All';

  // TODO: replace with the technician's jobs from Firestore.
  final List<ShopJob> _jobs = [...techJobsCollection];

  @override
  void dispose() {
    _searchCon.dispose();
    super.dispose();
  }

  int _count(String filter) => filter == 'All'
      ? _jobs.length
      : _jobs.where((j) => j.status == filter).length;

  List<ShopJob> get _results {
    final query = _searchCon.text.trim().toLowerCase();

    return _jobs.where((j) {
      if (_filter != 'All' && j.status != _filter) return false;
      if (query.isEmpty) return true;
      return j.device.toLowerCase().contains(query) ||
          j.customer.toLowerCase().contains(query);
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
                    'Repair history',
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
                hint: 'Search device or customer',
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
                  return AppFilterChip(
                    label: '$f ${_count(f)}',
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
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      children: [
                        for (final (status, title) in _sections)
                          ..._buildSection(
                            title,
                            results.where((j) => j.status == status).toList(),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSection(String title, List<ShopJob> items) {
    if (items.isEmpty) return const [];

    return [
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: SectionLabel('${title.toUpperCase()} (${items.length})'),
      ),
      for (final j in items) ...[
        _JobCard(
          job: j,
          // TODO: open the job details page.
          onTap: () => showComingSoon(context, j.device),
          // TODO: open the note sheet (same as the Jobs tab).
          onEditNote: () => showComingSoon(context, 'Edit note'),
          // TODO: set the job back to Repairing in Firestore.
          onResume: () => showComingSoon(context, 'Resume repair'),
        ),
        const SizedBox(height: 12),
      ],
    ];
  }
}

// ---------------------------------------------------------------------------
// Widgets
// ---------------------------------------------------------------------------

/// One card for every status. Repairing shows the progress bar, Issue shows
/// the note with its actions, and the others show their date.
class _JobCard extends StatelessWidget {
  final ShopJob job;
  final VoidCallback onTap;
  final VoidCallback onEditNote;
  final VoidCallback onResume;

  const _JobCard({
    required this.job,
    required this.onTap,
    required this.onEditNote,
    required this.onResume,
  });

  /// "Updated Nov 24" (or "Finished Oct 30" for completed jobs).
  String _dateLabel() {
    final d = job.updatedAt;
    if (d == null) return '';
    final prefix = job.status == 'Complete' ? 'Finished' : 'Updated';
    return '$prefix ${_date(d)}';
  }

  @override
  Widget build(BuildContext context) {
    final j = job;
    final isIssue = j.status == 'Issue';
    final hasNote = (j.note ?? '').isNotEmpty;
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
                      j.device,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      j.customer,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _StatusBadge(status: j.status),
            ],
          ),

          // Technician note
          if (hasNote) ...[
            const SizedBox(height: 10),
            Text(
              j.note!,
              style: const TextStyle(color: Colors.white70, height: 1.4),
            ),
          ],

          // Repairing: progress bar + percent
          if (j.status == 'Repairing') ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: j.progress,
                minHeight: 6,
                backgroundColor: Colors.white12,
                color: Colors.teal,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              [
                '${(j.progress * 100).round()}% done',
                if (date.isNotEmpty) date,
              ].join(' · '),
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ] else if (date.isNotEmpty && !isIssue) ...[
            const SizedBox(height: 8),
            Text(
              date,
              style: const TextStyle(color: Colors.white38, fontSize: 12),
            ),
          ],

          // Issue: actions
          if (isIssue) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _LinkText(
                  label: hasNote ? 'Edit note' : 'Add note',
                  onTap: onEditNote,
                ),
                _LinkText(label: 'Resume repair', onTap: onResume),
              ],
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
      'Repairing' => (
          AppColors.tealDark,
          AppColors.tealDark,
          Colors.white,
          null,
        ),
      'Issue' => (
          null,
          Colors.yellow,
          Colors.yellow,
          Icons.warning_amber_rounded,
        ),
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
          color: Colors.teal,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}