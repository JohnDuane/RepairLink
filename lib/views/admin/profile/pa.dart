import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/data/dummy_data.dart';
import 'package:repairlink/models/admin_announcement.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';

class PlatformAnnouncementsPage extends StatefulWidget {
  const PlatformAnnouncementsPage({super.key});

  @override
  State<PlatformAnnouncementsPage> createState() =>
      _PlatformAnnouncementsPageState();
}

class _PlatformAnnouncementsPageState extends State<PlatformAnnouncementsPage> {
  static const List<String> _filters = [
    'All',
    'Published',
    'Scheduled',
    'Drafts',
  ];

  String _selectedFilter = 'All';

  // Initialized inline: no `late`, no initState needed.
  final List<AdminAnnouncement> _announcements =
      List<AdminAnnouncement>.from(adminAnnouncementsCollection);

  List<AdminAnnouncement> get _filteredAnnouncements {
    switch (_selectedFilter) {
      case 'Published':
        return _announcements
            .where((a) => a.status == AnnouncementStatus.published)
            .toList();
      case 'Scheduled':
        return _announcements
            .where((a) => a.status == AnnouncementStatus.scheduled)
            .toList();
      case 'Drafts':
        return _announcements
            .where((a) => a.status == AnnouncementStatus.draft)
            .toList();
      default:
        return _announcements;
    }
  }

  Future<void> _openCreateModal() async {
    final created = await showModalBottomSheet<AdminAnnouncement>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _CreateAnnouncementModal(),
    );

    if (created != null && mounted) {
      setState(() => _announcements.insert(0, created));
      final feedback = switch (created.status) {
        AnnouncementStatus.published => 'Announcement published.',
        AnnouncementStatus.scheduled => 'Announcement scheduled.',
        AnnouncementStatus.draft => 'Saved to drafts.',
      };
      showAppSnack(context, feedback);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredAnnouncements;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top bar: Back arrow, "Announcements" title, "+" action
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 4),
                  const Expanded(
                    child: Text(
                      'Announcements',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add, color: Colors.white, size: 26),
                    onPressed: _openCreateModal,
                  ),
                ],
              ),
            ),

            // Subtitle centered under header
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 2, 16, 14),
              child: Center(
                child: Text(
                  'Messages sent to everyone on RepairLink',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ),

            // Filter Pills: All | Published | Scheduled | Drafts
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final label = _filters[index];
                  final selected = _selectedFilter == label;
                  return Material(
                    color: selected ? AppColors.tealDark : Colors.transparent,
                    shape: StadiumBorder(
                      side: BorderSide(
                        color: selected ? Colors.teal : Colors.white24,
                      ),
                    ),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => setState(() => _selectedFilter = label),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Center(
                          child: Text(
                            label,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // Announcement Cards
            Expanded(
              child: items.isEmpty
                  ? const Center(
                      child: EmptyState(
                        icon: Icons.campaign_outlined,
                        title: 'No announcements',
                        subtitle: 'No announcements match this filter.',
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return _AnnouncementCard(
                          announcement: item,
                          onActionTap: () {
                            showAppSnack(
                              context,
                              '${item.actionLabel}: ${item.title}',
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Create Announcement Bottom Sheet Modal
// ---------------------------------------------------------------------------

class _CreateAnnouncementModal extends StatefulWidget {
  const _CreateAnnouncementModal();

  @override
  State<_CreateAnnouncementModal> createState() =>
      _CreateAnnouncementModalState();
}

class _CreateAnnouncementModalState extends State<_CreateAnnouncementModal> {
  static const List<String> _audiences = [
    'All users',
    'Customers',
    'Providers',
  ];

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  final _titleCon = TextEditingController();
  final _messageCon = TextEditingController();

  String _selectedAudience = 'All users';
  AnnouncementStatus _selectedStatus = AnnouncementStatus.published;
  DateTime _scheduledAt = DateTime.now().add(const Duration(hours: 2));
  String? _errorText;

  @override
  void dispose() {
    _titleCon.dispose();
    _messageCon.dispose();
    super.dispose();
  }

  String _formatDate(DateTime dt) => '${_months[dt.month - 1]} ${dt.day}';

  String _formatSchedule(DateTime dt) {
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${_formatDate(dt)} · $hour12:$minute $period';
  }

  Future<void> _pickScheduleDateTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _scheduledAt,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Colors.teal,
            surface: AppColors.surface,
          ),
        ),
        child: child!,
      ),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_scheduledAt),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Colors.teal,
            surface: AppColors.surface,
          ),
        ),
        child: child!,
      ),
    );
    if (time == null || !mounted) return;

    setState(() {
      _scheduledAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  void _submit() {
    final title = _titleCon.text.trim();
    final message = _messageCon.text.trim();

    if (title.isEmpty) {
      setState(() => _errorText = 'Please enter a title.');
      return;
    }
    if (message.isEmpty) {
      setState(() => _errorText = 'Please enter a message.');
      return;
    }

    final now = DateTime.now();
    final (footerLabel, actionLabel) = switch (_selectedStatus) {
      AnnouncementStatus.published => (
          'Sent ${_formatDate(now)} · Just now',
          'View',
        ),
      AnnouncementStatus.scheduled => (
          'Goes out ${_formatSchedule(_scheduledAt)}',
          'Edit',
        ),
      AnnouncementStatus.draft => (
          'Edited Just now',
          'Continue editing',
        ),
    };

    Navigator.pop(
      context,
      AdminAnnouncement(
        id: 'ann_${now.millisecondsSinceEpoch}',
        audience: _selectedAudience,
        status: _selectedStatus,
        title: title,
        message: message,
        footerLabel: footerLabel,
        actionLabel: actionLabel,
      ),
    );
  }

  InputDecoration _fieldDecoration(String hint) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Colors.white12),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white38, fontSize: 15),
      filled: true,
      fillColor: AppColors.bg,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: border,
      border: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: Colors.teal),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final primaryButtonLabel = switch (_selectedStatus) {
      AnnouncementStatus.published => 'Publish announcement',
      AnnouncementStatus.scheduled => 'Schedule announcement',
      AnnouncementStatus.draft => 'Save draft',
    };

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, bottomInset + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Modal header
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'New announcement',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white70),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Audience selector
            const SectionLabel('AUDIENCE'),
            Row(
              children: [
                for (int i = 0; i < _audiences.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _ModalPill(
                      label: _audiences[i],
                      selected: _selectedAudience == _audiences[i],
                      onTap: () =>
                          setState(() => _selectedAudience = _audiences[i]),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),

            // Title input
            const Text(
              'Title',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _titleCon,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              cursorColor: Colors.teal,
              style: const TextStyle(color: Colors.white, fontSize: 15),
              decoration:
                  _fieldDecoration('e.g. Scheduled maintenance on Dec 12'),
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
            ),
            const SizedBox(height: 14),

            // Message input
            const Text(
              'Message',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _messageCon,
              minLines: 3,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              cursorColor: Colors.teal,
              style: const TextStyle(color: Colors.white, fontSize: 15),
              decoration: _fieldDecoration('Write what users should know'),
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
            ),
            const SizedBox(height: 16),

            // Delivery option
            const SectionLabel('DELIVERY'),
            Row(
              children: [
                Expanded(
                  child: _ModalPill(
                    label: 'Publish now',
                    selected: _selectedStatus == AnnouncementStatus.published,
                    onTap: () => setState(
                      () => _selectedStatus = AnnouncementStatus.published,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ModalPill(
                    label: 'Schedule',
                    selected: _selectedStatus == AnnouncementStatus.scheduled,
                    onTap: () => setState(
                      () => _selectedStatus = AnnouncementStatus.scheduled,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ModalPill(
                    label: 'Draft',
                    selected: _selectedStatus == AnnouncementStatus.draft,
                    onTap: () => setState(
                      () => _selectedStatus = AnnouncementStatus.draft,
                    ),
                  ),
                ),
              ],
            ),

            // Date & time picker row when "Schedule" is selected
            if (_selectedStatus == AnnouncementStatus.scheduled) ...[
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: _pickScheduleDateTime,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.schedule,
                        color: Colors.tealAccent,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _formatSchedule(_scheduledAt),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const Text(
                        'Change',
                        style: TextStyle(
                          color: Colors.tealAccent,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            if (_errorText != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorText!,
                style: const TextStyle(color: Colors.redAccent, fontSize: 13),
              ),
            ],
            const SizedBox(height: 18),

            // Submit CTA
            AppPrimaryButton(
              label: primaryButtonLabel,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _ModalPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModalPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.tealDark : Colors.transparent,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? Colors.teal : Colors.white24),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 36,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// List Card & Status Badge
// ---------------------------------------------------------------------------

class _AnnouncementCard extends StatelessWidget {
  final AdminAnnouncement announcement;
  final VoidCallback onActionTap;

  const _AnnouncementCard({
    required this.announcement,
    required this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.teal.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.teal.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.people_outline,
                      size: 13,
                      color: Colors.tealAccent,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      announcement.audience,
                      style: const TextStyle(
                        color: Colors.tealAccent,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              _StatusBadge(status: announcement.status),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            announcement.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            announcement.message,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  announcement.footerLabel,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onActionTap,
                child: Text(
                  announcement.actionLabel,
                  style: const TextStyle(
                    color: Colors.tealAccent,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final AnnouncementStatus status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      AnnouncementStatus.scheduled => ('Scheduled', Colors.amber),
      AnnouncementStatus.published => ('Published', Colors.tealAccent),
      AnnouncementStatus.draft => ('Draft', Colors.white60),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: status == AnnouncementStatus.draft
            ? Colors.white.withValues(alpha: 0.05)
            : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: status == AnnouncementStatus.draft
              ? Colors.white24
              : color.withValues(alpha: 0.65),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}