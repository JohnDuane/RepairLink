import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/app_chips.dart';
import 'package:repairlink/components/common/app_inputs.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/models/available_technician.dart';
import 'package:repairlink/models/staff_request.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';

import 'package:repairlink/data/dummy_data.dart';

/// The two filters from the Filters sheet.
typedef _Filters = ({String verification, String? specialty});

/// Shop owner "Add technician" page: search, filters, pick one technician,
/// write an optional message and send the invite.
///
/// Pops with the new [StaffRequest] (direction 'sent') when the invite is
/// sent, or with null when the owner goes back.
class AddStaff extends StatefulWidget {
  const AddStaff({super.key});

  @override
  State<AddStaff> createState() => _AddStaffState();
}

class _AddStaffState extends State<AddStaff> {
  static const _defaultMessage =
      "We'd like you to join our shop as a technician.";

  final _searchCon = TextEditingController();
  final _messageCon = TextEditingController(text: _defaultMessage);

  String? _selectedId;
  _Filters _filters = (verification: 'All', specialty: null);

  @override
  void dispose() {
    _searchCon.dispose();
    _messageCon.dispose();
    super.dispose();
  }

  // TODO: load these from Firestore. Leave out technicians who are already
  // on the team or already have a pending invite.
  List<AvailableTechnician> get _all => availableTechniciansCollection;

  AvailableTechnician? get _selected {
    for (final t in _all) {
      if (t.id == _selectedId) return t;
    }
    return null;
  }

  List<String> get _specialties {
    final names = {for (final t in _all) t.specialty};
    return names.toList()..sort();
  }

  int get _activeFilters =>
      (_filters.verification != 'All' ? 1 : 0) +
      (_filters.specialty != null ? 1 : 0);

  List<AvailableTechnician> get _results {
    final query = _searchCon.text.trim().toLowerCase();

    return _all.where((t) {
      if (_filters.verification == 'Verified' && !t.verified) return false;
      if (_filters.verification == 'Not verified' && t.verified) return false;
      if (_filters.specialty != null && t.specialty != _filters.specialty) {
        return false;
      }
      if (query.isEmpty) return true;
      return t.name.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _openFilters() async {
    final picked = await showModalBottomSheet<_Filters>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => _FiltersSheet(
        initial: _filters,
        specialties: _specialties,
      ),
    );

    if (picked == null) return;
    setState(() => _filters = picked);
  }

  void _send() {
    final technician = _selected;
    if (technician == null) {
      showAppSnack(context, 'Select a technician first.');
      return;
    }

    FocusScope.of(context).unfocus();
    final message = _messageCon.text.trim();

    // TODO: save the invite to Firestore (and let it create the id).
    Navigator.pop(
      context,
      StaffRequest(
        id: 'p${DateTime.now().millisecondsSinceEpoch}',
        name: technician.name,
        direction: 'sent',
        specialty: technician.specialty,
        message: message.isEmpty ? null : message,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    final selected = _selected;

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: Colors.white12),
    );

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => Column(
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
                    'Add technician',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            // Search + filters
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: AppSearchField(
                        controller: _searchCon,
                        hint: 'Search by name',
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _FiltersButton(
                      activeCount: _activeFilters,
                      onTap: _openFilters,
                    ),
                  ],
                ),
              ),
            ),

            // Count
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Text(
                '${results.length} '
                '${results.length == 1 ? 'technician' : 'technicians'}',
                style: const TextStyle(color: Colors.white54, fontSize: 13),
              ),
            ),

            // List
            Expanded(
              child: results.isEmpty
                  ? const EmptyState(
                      icon: Icons.person_search_outlined,
                      title: 'No technicians found',
                      subtitle: 'Try a different search or filter.',
                    )
                  : ListView.separated(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      itemCount: results.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final t = results[i];
                        final isSelected = t.id == _selectedId;

                        return _TechnicianCard(
                          technician: t,
                          selected: isSelected,
                          onTap: () => setState(
                            () => _selectedId = isSelected ? null : t.id,
                          ),
                        );
                      },
                    ),
            ),

            // Invite panel (stays at the bottom). It scrolls when the keyboard
            // leaves little room, so nothing overflows.
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: box.maxHeight * 0.5),
              child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (selected != null) ...[
                    Chip(
                      label: Text(selected.name),
                      labelStyle: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                      ),
                      backgroundColor: AppColors.tealDark,
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                      visualDensity: VisualDensity.compact,
                      deleteIcon: const Icon(
                        Icons.close,
                        size: 16,
                        color: Colors.white,
                      ),
                      onDeleted: () => setState(() => _selectedId = null),
                    ),
                    const SizedBox(height: 12),
                  ],
                  const Text(
                    'Message (optional)',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _messageCon,
                    minLines: 2,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    cursorColor: Colors.teal,
                    style: const TextStyle(color: Colors.white, fontSize: 15),
                    decoration: InputDecoration(
                      hintText: 'Add a message for the technician',
                      hintStyle: const TextStyle(color: Colors.white38),
                      filled: true,
                      fillColor: AppColors.card,
                      contentPadding: const EdgeInsets.all(14),
                      enabledBorder: border,
                      border: border,
                      focusedBorder: border.copyWith(
                        borderSide: const BorderSide(color: Colors.teal),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppPrimaryButton(label: 'Send invite', onPressed: _send),
                ],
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

// ---------------------------------------------------------------------------
// Widgets
// ---------------------------------------------------------------------------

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

/// Outlined "Filters" button next to the search bar. Shows how many filters
/// are on, e.g. "Filters (2)".
class _FiltersButton extends StatelessWidget {
  final int activeCount;
  final VoidCallback onTap;

  const _FiltersButton({required this.activeCount, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final active = activeCount > 0;

    return OutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: AppColors.card,
        side: BorderSide(color: active ? Colors.teal : Colors.white12),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: const Icon(Icons.tune, size: 18),
      label: Text(active ? 'Filters ($activeCount)' : 'Filters'),
    );
  }
}

/// One technician: initials avatar, name, "Specialty · Verified" and a
/// Select / Selected label. The selected card gets a teal border.
class _TechnicianCard extends StatelessWidget {
  final AvailableTechnician technician;
  final bool selected;
  final VoidCallback onTap;

  const _TechnicianCard({
    required this.technician,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = technician;

    return AppCard(
      padding: const EdgeInsets.all(14),
      color: selected ? Colors.teal.withValues(alpha: 0.10) : null,
      borderColor: selected ? Colors.teal : Colors.white12,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.tealDark,
            ),
            child: Text(
              _initials(t.name),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${t.specialty} · ${t.verified ? 'Verified' : 'Not verified'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            selected ? 'Selected' : 'Select',
            style: const TextStyle(
              color: Colors.tealAccent,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet with the two filters. Pops with the chosen [_Filters].
class _FiltersSheet extends StatefulWidget {
  final _Filters initial;
  final List<String> specialties;

  const _FiltersSheet({required this.initial, required this.specialties});

  @override
  State<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<_FiltersSheet> {
  static const _verifications = ['All', 'Verified', 'Not verified'];

  late String _verification = widget.initial.verification;
  late String? _specialty = widget.initial.specialty;

  void _reset() {
    setState(() {
      _verification = 'All';
      _specialty = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Filters',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _reset,
                  child: const Text(
                    'Reset',
                    style: TextStyle(
                      color: Colors.teal,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            const SectionLabel('VERIFICATION'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final v in _verifications)
                  _SheetChip(
                    label: v,
                    selected: _verification == v,
                    onTap: () => setState(() => _verification = v),
                  ),
              ],
            ),
            const SizedBox(height: 24),

            const SectionLabel('SPECIALTY'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _SheetChip(
                  label: 'Any',
                  selected: _specialty == null,
                  onTap: () => setState(() => _specialty = null),
                ),
                for (final s in widget.specialties)
                  _SheetChip(
                    label: s,
                    selected: _specialty == s,
                    onTap: () => setState(() => _specialty = s),
                  ),
              ],
            ),
            const SizedBox(height: 24),

            AppPrimaryButton(
              label: 'Apply filters',
              onPressed: () => Navigator.pop(
                context,
                (verification: _verification, specialty: _specialty),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// AppFilterChip inside a Wrap. The chip centers its content, which would
/// stretch it across the whole row, so it is sized to its content here.
class _SheetChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SheetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicWidth(
      child: SizedBox(
        height: 34,
        child: AppFilterChip(label: label, selected: selected, onTap: onTap),
      ),
    );
  }
}