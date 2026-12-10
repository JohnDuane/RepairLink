import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/models/admin_announcement.dart';
import 'package:repairlink/service/admin_service.dart';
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
  final AdminService _service = AdminService();

  List<AdminAnnouncement> _applyFilter(List<AdminAnnouncement> all) {
    switch (_selectedFilter) {
      case 'Published':
        return all.where((a) => a.status == AnnouncementStatus.published).toList();
      case 'Scheduled':
        return all.where((a) => a.status == AnnouncementStatus.scheduled).toList();
      case 'Drafts':
        return all.where((a) => a.status == AnnouncementStatus.draft).toList();
      default:
        return all;
    }
  }

  Future<void> _openCreateModal() async {
    final created = await showModalBottomSheet<AdminAnnouncement>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _CreateAnnouncementModal(),
    );

    if (created == null || !mounted) return;

    try {
      await _service.createAnnouncement(created);
      if (!mounted) return;
      final feedback = switch (created.status) {
        AnnouncementStatus.published => 'Announcement published.',
        AnnouncementStatus.scheduled => 'Announcement scheduled.',
        AnnouncementStatus.draft => 'Saved to drafts.',
      };
      showAppSnack(context, feedback);
    } catch (e) {
      if (!mounted) return;
      showAppSnack(context, 'Failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 2, 16, 14),
              child: Center(
                child: Text(
                  'Messages sent to everyone on RepairLink',
                  style: TextStyle(color: Colors.white70, fontSize: 13.5),
                ),
              ),
            ),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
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
            Expanded(
              child: StreamBuilder<List<AdminAnnouncement>>(
                stream: _service.announcementsStream(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return Center(
                      child: Text(
                        'Error: ${snap.error}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    );
                  }
                  final items = _applyFilter(snap.data ?? []);
                  if (items.isEmpty) {
                    return const Center(
                      child: EmptyState(
                        icon: Icons.campaign_outlined,
                        title: 'No announcements',
                        subtitle: 'No announcements match this filter.',
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return _AnnouncementCard(
                        announcement: item,
                        onActionTap: () => showAppSnack(
                          context,
                          '${item.actionLabel}: ${item.title}',
                        ),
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
      padding: const EdgeInsets.all(14),
      onTap: onActionTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  announcement.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.teal.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  announcement.actionLabel,
                  style: const TextStyle(color: Colors.tealAccent, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            announcement.message,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Text(
            'Audience: ${announcement.audience}',
            style: const TextStyle(color: Colors.white38, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------
// Create Announcement Bottom Sheet Modal
// ------------------------------------------------------------------
class _CreateAnnouncementModal extends StatefulWidget {
  const _CreateAnnouncementModal();

  @override
  State<_CreateAnnouncementModal> createState() =>
      _CreateAnnouncementModalState();
}

class _CreateAnnouncementModalState extends State<_CreateAnnouncementModal> {
  static const List<String> _audiences = ['All users', 'Customers', 'Providers'];
  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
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
    return '${_formatDate(dt)} \u00b7 $hour12:$minute $period';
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
            surface: AppColors.bg,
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
            surface: AppColors.bg,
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
    if (_titleCon.text.trim().isEmpty) {
      setState(() => _errorText = 'Title is required');
      return;
    }
    final audienceKey = switch (_selectedAudience) {
      'Customers' => 'customers',
      'Providers' => 'providers',
      _ => 'all',
    };
    Navigator.pop(
      context,
      AdminAnnouncement(
        title: _titleCon.text.trim(),
        message: _messageCon.text.trim(),
        audience: audienceKey,
        status: _selectedStatus,
        scheduledAt: _selectedStatus == AnnouncementStatus.scheduled
            ? _scheduledAt
            : null,
        createdBy: FirebaseAuth.instance.currentUser?.uid,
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
      fillColor: AppColors.surface,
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
            const SizedBox(height: 16),
            const Text(
              'New announcement',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleCon,
              style: const TextStyle(color: Colors.white),
              decoration: _fieldDecoration('Title'),
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 6),
              Text(
                _errorText!,
                style: const TextStyle(color: Colors.redAccent, fontSize: 12),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _messageCon,
              style: const TextStyle(color: Colors.white),
              maxLines: 4,
              decoration: _fieldDecoration('Message'),
            ),
            const SizedBox(height: 16),
            const Text(
              'Audience',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _audiences.map((a) {
                final selected = _selectedAudience == a;
                return ChoiceChip(
                  label: Text(a),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedAudience = a),
                  selectedColor: AppColors.tealDark,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : Colors.white70,
                    fontSize: 12,
                  ),
                  backgroundColor: Colors.transparent,
                  side: BorderSide(
                    color: selected ? Colors.teal : Colors.white24,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            const Text(
              'Status',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: AnnouncementStatus.values.map((s) {
                final selected = _selectedStatus == s;
                final label = switch (s) {
                  AnnouncementStatus.published => 'Publish now',
                  AnnouncementStatus.scheduled => 'Schedule',
                  AnnouncementStatus.draft => 'Draft',
                };
                return ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedStatus = s),
                  selectedColor: AppColors.tealDark,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : Colors.white70,
                    fontSize: 12,
                  ),
                  backgroundColor: Colors.transparent,
                  side: BorderSide(
                    color: selected ? Colors.teal : Colors.white24,
                  ),
                );
              }).toList(),
            ),
            if (_selectedStatus == AnnouncementStatus.scheduled) ...[
              const SizedBox(height: 16),
              InkWell(
                onTap: _pickScheduleDateTime,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        color: Colors.white54,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _formatSchedule(_scheduledAt),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: AppPrimaryButton(
                label: primaryButtonLabel,
                onPressed: _submit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}