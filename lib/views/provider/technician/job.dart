import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/app_chips.dart';
import 'package:repairlink/components/common/app_inputs.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/data/dummy_data.dart';
import 'package:repairlink/models/shop_job.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';

/// Technician jobs tab: search, status chips, then jobs grouped by status.
class TechJobs extends StatefulWidget {
  const TechJobs({super.key});

  @override
  State<TechJobs> createState() => _TechJobsState();
}

class _TechJobsState extends State<TechJobs> {
  static const _filters = ['All', 'Pending', 'Repairing', 'Complete', 'Issue'];

  // Section order and titles.
  static const _sections = [
    ('Repairing', 'Repairing'),
    ('Issue', 'Needs attention'),
    ('Pending', 'Pending'),
    ('Complete', 'Completed'),
  ];

  final _searchCon = TextEditingController();

  String _filter = 'All';
  bool _showSearch = false;

  // TODO: replace with the technician's jobs from Firestore.
  List<ShopJob> _jobs = [...techJobsCollection];

  @override
  void dispose() {
    _searchCon.dispose();
    super.dispose();
  }

  int _count(String status) => _jobs.where((j) => j.status == status).length;

  List<ShopJob> get _results {
    final query = _searchCon.text.trim().toLowerCase();

    return _jobs.where((j) {
      if (_filter != 'All' && j.status != _filter) return false;
      if (query.isEmpty) return true;
      return j.device.toLowerCase().contains(query) ||
          j.customer.toLowerCase().contains(query);
    }).toList();
  }

  void _replace(ShopJob updated) {
    // TODO: save the change to Firestore.
    setState(() {
      _jobs = [for (final j in _jobs) j.id == updated.id ? updated : j];
    });
  }

  void _toggleSearch() {
    setState(() {
      _showSearch = !_showSearch;
      if (!_showSearch) _searchCon.clear();
    });
  }

  Future<void> _addNote(ShopJob job) async {
    final text = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => _NoteSheet(job: job),
    );

    if (text == null || !mounted) return;

    _replace(job.copyWith(note: text, updatedAt: DateTime.now()));
    showAppSnack(context, 'Note saved.');
  }

  /// Starts a pending job, or resumes one that had an issue.
  void _start(ShopJob job) {
    final resuming = job.status == 'Issue';

    _replace(
      job.copyWith(
        status: 'Repairing',
        // Keep the progress already made when resuming.
        progress: job.progress > 0 ? job.progress : 0.1,
        updatedAt: DateTime.now(),
      ),
    );
    showAppSnack(context, resuming ? 'Repair resumed.' : 'Repair started.');
  }

  void _markComplete(ShopJob job) {
    _replace(
      job.copyWith(status: 'Complete', progress: 1, updatedAt: DateTime.now()),
    );
    showAppSnack(context, '${job.device} marked as complete.');
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Jobs',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(
                  _showSearch ? Icons.close : Icons.search,
                  color: Colors.white,
                ),
                onPressed: _toggleSearch,
              ),
            ],
          ),
        ),

        // Search bar
        if (_showSearch)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: AppSearchField(
              controller: _searchCon,
              hint: 'Search device or customer',
              onChanged: (_) => setState(() {}),
            ),
          ),
        const SizedBox(height: 8),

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
                label: f == 'All' ? 'All' : '$f ${_count(f)}',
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
                  icon: Icons.build_outlined,
                  title: 'No jobs found',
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
          onAddNote: () => _addNote(j),
          onStart: () => _start(j),
          onMarkComplete: () => _markComplete(j),
        ),
        const SizedBox(height: 12),
      ],
    ];
  }
}

// ---------------------------------------------------------------------------
// Widgets
// ---------------------------------------------------------------------------

/// Device, customer and status badge, then the note, progress bar and actions
/// that fit the status.
class _JobCard extends StatelessWidget {
  final ShopJob job;
  final VoidCallback onAddNote;
  final VoidCallback onStart;
  final VoidCallback onMarkComplete;

  const _JobCard({
    required this.job,
    required this.onAddNote,
    required this.onStart,
    required this.onMarkComplete,
  });

  @override
  Widget build(BuildContext context) {
    final j = job;
    final isIssue = j.status == 'Issue';
    final hasNote = (j.note ?? '').isNotEmpty;

    return AppCard(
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

          if (hasNote) ...[
            const SizedBox(height: 10),
            Text(
              j.note!,
              style: const TextStyle(color: Colors.white70, height: 1.4),
            ),
          ],

          // Repairing: progress bar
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
          ],

          // Actions
          if (j.status != 'Complete') ...[
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _LinkText(
                  label: hasNote ? 'Edit note' : 'Add note',
                  onTap: onAddNote,
                ),
                if (j.status == 'Repairing')
                  _LinkText(label: 'Mark complete', onTap: onMarkComplete),
                if (j.status == 'Pending')
                  _LinkText(label: 'Start repair', onTap: onStart),
                if (isIssue) _LinkText(label: 'Resume repair', onTap: onStart),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Bottom sheet for adding or editing a job note. Pops with the note text.
class _NoteSheet extends StatefulWidget {
  final ShopJob job;

  const _NoteSheet({required this.job});

  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  late final TextEditingController _textCon;
  String? _error;

  @override
  void initState() {
    super.initState();
    _textCon = TextEditingController(text: widget.job.note ?? '');
  }

  @override
  void dispose() {
    _textCon.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _textCon.text.trim();

    // Shown under the field, since a snackbar would be hidden by the sheet.
    if (text.isEmpty) {
      setState(() => _error = 'Write a note first');
      return;
    }
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Colors.white12),
    );
    final errorBorder = border.copyWith(
      borderSide: const BorderSide(color: Colors.redAccent),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.job.device,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            widget.job.customer,
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _textCon,
            minLines: 3,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            cursorColor: Colors.teal,
            style: const TextStyle(color: Colors.white, fontSize: 15),
            decoration: InputDecoration(
              hintText: 'Write an update the customer will see',
              hintStyle: const TextStyle(color: Colors.white38),
              errorText: _error,
              filled: true,
              fillColor: AppColors.surface,
              enabledBorder: border,
              border: border,
              focusedBorder: border.copyWith(
                borderSide: const BorderSide(color: Colors.teal),
              ),
              errorBorder: errorBorder,
              focusedErrorBorder: errorBorder,
            ),
          ),
          const SizedBox(height: 16),
          AppPrimaryButton(label: 'Save note', onPressed: _submit),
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