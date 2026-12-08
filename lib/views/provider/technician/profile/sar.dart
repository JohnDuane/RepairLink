
import 'package:flutter/material.dart';

import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_chips.dart';
import 'package:repairlink/components/common/app_dashed_button.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/data/dummy_data.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';

class TechnicianServicesRates extends StatefulWidget {
  const TechnicianServicesRates({super.key});

  @override
  State<TechnicianServicesRates> createState() =>
      _TechnicianServicesRatesState();
}

class _TechnicianServicesRatesState
    extends State<TechnicianServicesRates> {
  final TextEditingController _descriptionController =
      TextEditingController();

  // Available specialties.
  final List<String> _specialties = [
    'Phone repair',
    'Tablets',
    'Laptops',
    'Aircon',
    'Appliances',
  ];

  // Selected specialties.
  late List<String> _selectedSpecialties;

  // Available days.
  final List<String> _weekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  // Default availability: Monday to Friday.
  final List<String> _selectedDays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
  ];

  // Warranty options.
  final List<String> _warrantyOptions = [
    'No warranty',
    '7 days',
    '14 days',
    '30 days',
    '60 days',
    '90 days',
    '180 days',
    '1 year',
  ];

  String _selectedWarranty = '30 days';

  TimeOfDay _openingTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _closingTime = const TimeOfDay(hour: 18, minute: 0);

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    // Reuse the existing technician dummy specialty.
    _selectedSpecialties = [techSpecialty];
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------
  // HELPERS
  // ------------------------------------------------------------

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0
        ? 12
        : time.hourOfPeriod;

    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';

    return '$hour:$minute $period';
  }

  Future<void> _pickTime({required bool isOpening}) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: isOpening ? _openingTime : _closingTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Colors.teal,
              surface: AppColors.card,
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (selected == null || !mounted) return;

    setState(() {
      if (isOpening) {
        _openingTime = selected;
      } else {
        _closingTime = selected;
      }
    });
  }

  void _toggleSpecialty(String specialty) {
    setState(() {
      if (_selectedSpecialties.contains(specialty)) {
        _selectedSpecialties.remove(specialty);
      } else {
        _selectedSpecialties.add(specialty);
      }
    });
  }

  void _toggleDay(String day) {
    setState(() {
      if (_selectedDays.contains(day)) {
        _selectedDays.remove(day);
      } else {
        _selectedDays.add(day);
      }
    });
  }

  Future<void> _saveChanges() async {
    if (_selectedSpecialties.isEmpty) {
      showAppSnack(
        context,
        'Please select at least one specialty.',
      );
      return;
    }

    if (_selectedDays.isEmpty) {
      showAppSnack(
        context,
        'Please select at least one available day.',
      );
      return;
    }

    final openingMinutes =
        _openingTime.hour * 60 + _openingTime.minute;
    final closingMinutes =
        _closingTime.hour * 60 + _closingTime.minute;

    if (openingMinutes >= closingMinutes) {
      showAppSnack(
        context,
        'Closing time must be later than opening time.',
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      // TODO: Save the following data to the technician's
      // Firestore profile:
      //
      // shopPhotoUrl
      // specialties: _selectedSpecialties
      // description: _descriptionController.text.trim()
      // warranty: _selectedWarranty
      // availability: _selectedDays
      // openingTime: _formatTime(_openingTime)
      // closingTime: _formatTime(_closingTime)

      await Future.delayed(const Duration(milliseconds: 400));

      if (!mounted) return;

      showAppSnack(context, 'Services and rates updated.');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  // ------------------------------------------------------------
  // REUSABLE WIDGETS
  // ------------------------------------------------------------

  Widget _fieldContainer({required Widget child}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: child,
    );
  }

  Widget _timeField({
    required String label,
    required TimeOfDay time,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 5),
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(9),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(9),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.access_time,
                      size: 16,
                      color: Colors.white54,
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        _formatTime(time),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // BUILD
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            // HEADER
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'Services and rates',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            // CONTENT
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(11, 10, 11, 20),
                children: [
                  // ------------------------------------------------
                  // SHOP PHOTO
                  // ------------------------------------------------

                  const SectionLabel('SHOP PHOTO'),

                  AppDashedButton(
                    height: 72,
                    onTap: () {
                      showAppSnack(
                        context,
                        'Photo upload will be available soon.',
                      );
                    },
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.camera_alt_outlined,
                          color: Colors.teal,
                          size: 19,
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Add a photo of your pubmat',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Shown at the top of your profile in search',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 9),

                  // ------------------------------------------------
                  // SPECIALTIES
                  // ------------------------------------------------

                  const SectionLabel('SPECIALTIES'),

                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: _specialties.map((specialty) {
                      return AppFilterChip(
                        label: specialty,
                        selected:
                            _selectedSpecialties.contains(specialty),
                        onTap: () => _toggleSpecialty(specialty),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 12),

                  // ------------------------------------------------
                  // DESCRIPTION
                  // ------------------------------------------------

                  const SectionLabel('DESCRIPTION'),

                  _fieldContainer(
                    child: TextField(
                      controller: _descriptionController,
                      maxLength: 500,
                      maxLines: 3,
                      minLines: 3,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                      cursorColor: Colors.teal,
                      decoration: const InputDecoration(
                        hintText:
                            'Add a description of the services you offer and your experience',
                        hintStyle: TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                        ),
                        contentPadding: EdgeInsets.fromLTRB(
                          12,
                          10,
                          12,
                          0,
                        ),
                        counterStyle: TextStyle(
                          color: Colors.white54,
                          fontSize: 9,
                        ),
                        border: InputBorder.none,
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // ------------------------------------------------
                  // DEFAULT WARRANTY
                  // ------------------------------------------------

                  const SectionLabel('DEFAULT WARRANTY'),

                  _fieldContainer(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedWarranty,
                        isExpanded: true,
                        dropdownColor: AppColors.card,
                        icon: const Icon(
                          Icons.keyboard_arrow_down,
                          color: Colors.white54,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        items: _warrantyOptions.map((warranty) {
                          return DropdownMenuItem(
                            value: warranty,
                            child: Text(warranty),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() => _selectedWarranty = value);
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // ------------------------------------------------
                  // AVAILABILITY
                  // ------------------------------------------------

                  const SectionLabel('AVAILABILITY'),

                  Wrap(
                    spacing: 5,
                    runSpacing: 6,
                    children: _weekdays.map((day) {
                      return AppFilterChip(
                        label: day,
                        selected: _selectedDays.contains(day),
                        onTap: () => _toggleDay(day),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 7),

                  // Opens / Closes
                  Row(
                    children: [
                      _timeField(
                        label: 'Opens',
                        time: _openingTime,
                        onTap: () => _pickTime(isOpening: true),
                      ),
                      const SizedBox(width: 8),
                      _timeField(
                        label: 'Closes',
                        time: _closingTime,
                        onTap: () => _pickTime(isOpening: false),
                      ),
                    ],
                  ),

                  const SizedBox(height: 42),

                  // ------------------------------------------------
                  // CHANGE BUSINESS LOCATION
                  // ------------------------------------------------

                  AppOutlinedButton(
                    label: 'Want to change the business location?',
                    onPressed: () {
                      showAppSnack(
                        context,
                        'Business location settings will be available soon.',
                      );
                    },
                  ),

                  const SizedBox(height: 7),

                  // ------------------------------------------------
                  // SAVE CHANGES
                  // ------------------------------------------------

                  AppPrimaryButton(
                    label: 'Save changes',
                    onPressed: _saveChanges,
                    isLoading: _isSaving,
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
