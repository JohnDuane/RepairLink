import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_chips.dart';
import 'package:repairlink/components/common/app_dashed_button.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/data/dummy_data.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// "9:00 AM"
String _formatTime(TimeOfDay time) {
  final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
  final minute = time.minute.toString().padLeft(2, '0');
  final period = time.period == DayPeriod.am ? 'AM' : 'PM';
  return '$hour:$minute $period';
}

/// Technician "Services and rates" page: shop photo, specialties,
/// description, default warranty and availability.
class TechnicianServicesRates extends StatefulWidget {
  const TechnicianServicesRates({super.key});

  @override
  State<TechnicianServicesRates> createState() =>
      _TechnicianServicesRatesState();
}

class _TechnicianServicesRatesState extends State<TechnicianServicesRates> {
  // TODO: load these from the technician's Firestore profile.
  final _descriptionCon = TextEditingController(text: techDescription);
  final Set<String> _specialties = {...techSelectedSpecialties};
  final Set<String> _days = {...techAvailableDays};
  String _warranty = techDefaultWarranty;
  TimeOfDay _opens = const TimeOfDay(hour: techOpeningHour, minute: 0);
  TimeOfDay _closes = const TimeOfDay(hour: techClosingHour, minute: 0);

  @override
  void dispose() {
    _descriptionCon.dispose();
    super.dispose();
  }

  /// Adds the value if it's missing, removes it if it's there.
  void _toggle(Set<String> selected, String value) {
    setState(() {
      if (!selected.remove(value)) selected.add(value);
    });
  }

  Future<void> _pickTime({required bool isOpening}) async {
    FocusScope.of(context).unfocus();

    final picked = await showTimePicker(
      context: context,
      initialTime: isOpening ? _opens : _closes,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Colors.teal,
            surface: AppColors.card,
          ),
        ),
        child: child!,
      ),
    );

    if (picked == null || !mounted) return;

    setState(() {
      if (isOpening) {
        _opens = picked;
      } else {
        _closes = picked;
      }
    });
  }

  void _save() {
    FocusScope.of(context).unfocus();

    if (_specialties.isEmpty) {
      showAppSnack(context, 'Select at least one specialty.');
      return;
    }
    if (_days.isEmpty) {
      showAppSnack(context, 'Select at least one available day.');
      return;
    }

    final opensAt = _opens.hour * 60 + _opens.minute;
    final closesAt = _closes.hour * 60 + _closes.minute;
    if (closesAt <= opensAt) {
      showAppSnack(context, 'Closing time must be after opening time.');
      return;
    }

    // TODO: save everything to the technician's Firestore profile.
    showAppSnack(context, 'Changes saved.');
  }

  @override
  Widget build(BuildContext context) {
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
                  const SizedBox(width: 4),
                  const Text(
                    'Services and rates',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                children: [
                  // Shop photo
                  const SectionLabel('SHOP PHOTO'),
                  _PhotoPicker(
                    // TODO: connect to image_picker + upload.
                    onTap: () => showComingSoon(context, 'Photo upload'),
                  ),
                  const SizedBox(height: 14),

                  // Specialties
                  const SectionLabel('SPECIALTIES'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in techSpecialtyOptions)
                        // Without this the chip stretches across the row.
                        IntrinsicWidth(
                          child: SizedBox(
                            height: 36,
                            child: AppFilterChip(
                              label: s,
                              selected: _specialties.contains(s),
                              onTap: () => _toggle(_specialties, s),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Description
                  const SectionLabel('DESCRIPTION'),
                  _FieldBox(
                    borderColor: Colors.teal.withValues(alpha: 0.5),
                    child: TextField(
                      controller: _descriptionCon,
                      minLines: 2,
                      maxLines: 4,
                      maxLength: 500,
                      textCapitalization: TextCapitalization.sentences,
                      cursorColor: Colors.teal,
                      style: const TextStyle(color: Colors.white, fontSize: 15),
                      buildCounter: (
                        context, {
                        required currentLength,
                        required isFocused,
                        required maxLength,
                      }) =>
                          Text(
                        '$currentLength / $maxLength',
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Add a description of the services you '
                            'offer and your experience',
                        hintMaxLines: 2,
                        hintStyle: TextStyle(color: Colors.white38),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Default warranty
                  const SectionLabel('DEFAULT WARRANTY'),
                  _FieldBox(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _warranty,
                        isExpanded: true,
                        dropdownColor: AppColors.card,
                        iconEnabledColor: Colors.white54,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                        ),
                        items: [
                          for (final w in techWarrantyOptions)
                            DropdownMenuItem(value: w, child: Text(w)),
                        ],
                        onChanged: (value) {
                          if (value != null) setState(() => _warranty = value);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Availability
                  const SectionLabel('AVAILABILITY'),
                  Row(
                    children: [
                      for (var i = 0; i < _weekdays.length; i++) ...[
                        if (i > 0) const SizedBox(width: 6),
                        Expanded(
                          child: _DayBox(
                            label: _weekdays[i],
                            selected: _days.contains(_weekdays[i]),
                            onTap: () => _toggle(_days, _weekdays[i]),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _TimeField(
                          label: 'Opens',
                          time: _opens,
                          onTap: () => _pickTime(isOpening: true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _TimeField(
                          label: 'Closes',
                          time: _closes,
                          onTap: () => _pickTime(isOpening: false),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Actions
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                children: [
                  AppOutlinedButton(
                    label: 'Want to change the business location?',
                    onPressed: () =>
                        showComingSoon(context, 'Business location'),
                  ),
                  const SizedBox(height: 10),
                  AppPrimaryButton(label: 'Save changes', onPressed: _save),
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

/// Dashed "Add a photo of your pubmat" box.
class _PhotoPicker extends StatelessWidget {
  final VoidCallback onTap;

  const _PhotoPicker({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface.withValues(alpha: 0.4),
      borderRadius: BorderRadius.circular(10),
      child: AppDashedButton(
        height: 90,
        onTap: onTap,
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.photo_camera_outlined, color: Colors.teal, size: 22),
            SizedBox(height: 6),
            Text(
              'Add a photo of your pubmat',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Shown at the top of your profile in search',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dark teal rounded box around a form field.
class _FieldBox extends StatelessWidget {
  final Widget child;
  final Color borderColor;

  const _FieldBox({required this.child, this.borderColor = Colors.white12});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: child,
    );
  }
}

/// One square day toggle in the availability row.
class _DayBox extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DayBox({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.tealDark : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: selected ? Colors.teal : Colors.white24),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          height: 40,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : Colors.white54,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Opens" / "Closes" label with a tappable time box.
class _TimeField extends StatelessWidget {
  final String label;
  final TimeOfDay time;
  final VoidCallback onTap;

  const _TimeField({
    required this.label,
    required this.time,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: Colors.white12),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  const Icon(Icons.schedule, color: Colors.white54, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    _formatTime(time),
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}