import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/app_chips.dart';
import 'package:repairlink/components/common/app_dashed_button.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/data/dummy_data.dart'
    show categoriesCollection, techTravelDistances, techWarrantyOptions;
import 'package:repairlink/models/business_profile.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';

InputDecoration _decoration(String hint) {
  OutlineInputBorder border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: color),
      );

  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Colors.white38),
    filled: true,
    fillColor: AppColors.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    counterStyle: const TextStyle(color: Colors.white54),
    enabledBorder: border(Colors.white12),
    focusedBorder: border(Colors.teal),
    errorBorder: border(Colors.redAccent),
    focusedErrorBorder: border(Colors.redAccent),
  );
}

const _inputStyle = TextStyle(color: Colors.white, fontSize: 15);

String? Function(String?) _required(String message) =>
    (value) => (value == null || value.trim().isEmpty) ? message : null;

// ---------------------------------------------------------------------------
// Services and rates
// ---------------------------------------------------------------------------

/// Photo, name, specialties, description, warranty and availability.
/// Must be placed inside a [Form].
class BusinessDetailsFields extends StatefulWidget {
  final BusinessProfile profile;

  const BusinessDetailsFields({super.key, required this.profile});

  @override
  State<BusinessDetailsFields> createState() => _BusinessDetailsFieldsState();
}

class _BusinessDetailsFieldsState extends State<BusinessDetailsFields> {
  Uint8List? _preview;

  BusinessProfile get p => widget.profile;

  Future<void> _pickPhoto() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        p.newPhoto = file;
        _preview = bytes;
      });
    } catch (e) {
      debugPrint('Pick photo error: $e');
      if (mounted) showAppSnack(context, 'Could not open your photos.');
    }
  }

  void _toggle(Set<String> selected, String value) {
    setState(() {
      if (!selected.remove(value)) selected.add(value);
    });
  }

  Future<void> _pickTime({required bool isOpening}) async {
    FocusScope.of(context).unfocus();
    final current = isOpening ? p.openMinutes : p.closeMinutes;

    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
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

    final minutes = picked.hour * 60 + picked.minute;
    setState(() {
      if (isOpening) {
        p.openMinutes = minutes;
      } else {
        p.closeMinutes = minutes;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('SHOP PHOTO'),
        _PhotoBox(preview: _preview, url: p.imageUrl, onTap: _pickPhoto),
        const SizedBox(height: 16),

        const SectionLabel('BUSINESS NAME'),
        TextFormField(
          initialValue: p.businessName,
          style: _inputStyle,
          textCapitalization: TextCapitalization.words,
          decoration: _decoration('Name customers will see'),
          validator: _required('Enter a business name'),
          onChanged: (v) => p.businessName = v,
        ),
        const SizedBox(height: 16),

        const SectionLabel('SPECIALTIES'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in categoriesCollection)
              // Without this the chip stretches across the row.
              IntrinsicWidth(
                child: SizedBox(
                  height: 36,
                  child: AppFilterChip(
                    label: c,
                    selected: p.categories.contains(c),
                    onTap: () => _toggle(p.categories, c),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),

        const SectionLabel('DESCRIPTION'),
        TextFormField(
          initialValue: p.description,
          style: _inputStyle,
          minLines: 3,
          maxLines: 5,
          maxLength: 500,
          textCapitalization: TextCapitalization.sentences,
          decoration: _decoration('Your services and experience'),
          validator: _required('Describe your services'),
          onChanged: (v) => p.description = v,
        ),
        const SizedBox(height: 8),

        const SectionLabel('DEFAULT WARRANTY'),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white12),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: p.warranty,
              isExpanded: true,
              dropdownColor: AppColors.card,
              iconEnabledColor: Colors.white54,
              style: _inputStyle,
              items: [
                for (final w in techWarrantyOptions)
                  DropdownMenuItem(value: w, child: Text(w)),
              ],
              onChanged: (v) {
                if (v != null) setState(() => p.warranty = v);
              },
            ),
          ),
        ),
        const SizedBox(height: 16),

        const SectionLabel('AVAILABILITY'),
        Row(
          children: [
            for (var i = 0; i < weekdays.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: _DayBox(
                  label: weekdays[i],
                  selected: p.days.contains(weekdays[i]),
                  onTap: () => _toggle(p.days, weekdays[i]),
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
                minutes: p.openMinutes,
                onTap: () => _pickTime(isOpening: true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _TimeField(
                label: 'Closes',
                minutes: p.closeMinutes,
                onTap: () => _pickTime(isOpening: false),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Service area
// ---------------------------------------------------------------------------

/// Map, address, travel distance and home service.
/// Must be placed inside a [Form].
class ServiceAreaFields extends StatefulWidget {
  final BusinessProfile profile;

  const ServiceAreaFields({super.key, required this.profile});

  @override
  State<ServiceAreaFields> createState() => _ServiceAreaFieldsState();
}

class _ServiceAreaFieldsState extends State<ServiceAreaFields> {
  BusinessProfile get p => widget.profile;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // TODO: replace with a real map.
        const _MapPlaceholder(),
        const SizedBox(height: 16),

        const SectionLabel('ADDRESS'),
        TextFormField(
          initialValue: p.address,
          style: _inputStyle,
          textCapitalization: TextCapitalization.words,
          decoration: _decoration('Street, barangay'),
          validator: _required('Enter your address'),
          onChanged: (v) => p.address = v,
        ),
        const SizedBox(height: 10),
        TextFormField(
          initialValue: p.city,
          style: _inputStyle,
          textCapitalization: TextCapitalization.words,
          decoration: _decoration('City'),
          validator: _required('Enter your city'),
          onChanged: (v) => p.city = v,
        ),
        const SizedBox(height: 20),

        const SectionLabel('HOW FAR WILL YOU TRAVEL?'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final d in techTravelDistances)
              IntrinsicWidth(
                child: SizedBox(
                  height: 36,
                  child: AppFilterChip(
                    label: d,
                    selected: p.travelDistance == d,
                    onTap: () => setState(() => p.travelDistance = d),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 20),

        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Home service',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Customers can request a visit',
                      style: TextStyle(color: Colors.white60, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Switch(
                value: p.homeService,
                onChanged: (v) => setState(() => p.homeService = v),
                thumbColor: WidgetStateProperty.all(Colors.white),
                trackColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.selected)
                      ? Colors.teal
                      : Colors.white24,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Small widgets
// ---------------------------------------------------------------------------

/// Shows the picked photo, the saved photo, or the dashed "add" box.
class _PhotoBox extends StatelessWidget {
  final Uint8List? preview;
  final String? url;
  final VoidCallback onTap;

  const _PhotoBox({
    required this.preview,
    required this.url,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Widget? image = preview != null
        ? Image.memory(preview!, fit: BoxFit.cover)
        : (url != null && url!.isNotEmpty)
            ? Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const ColoredBox(
                  color: AppColors.imageBg,
                  child: Icon(Icons.broken_image_outlined, color: Colors.teal),
                ),
              )
            : null;

    if (image == null) {
      return AppDashedButton(
        height: 110,
        onTap: onTap,
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.photo_camera_outlined, color: Colors.teal, size: 24),
            SizedBox(height: 6),
            Text(
              'Add a photo of your pubmat',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Shown at the top of your profile',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],
        ),
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: AspectRatio(
          aspectRatio: 16 / 8,
          child: Stack(
            fit: StackFit.expand,
            children: [
              image,
              Positioned(
                right: 8,
                bottom: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Change photo',
                    style: TextStyle(color: Colors.white, fontSize: 12),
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

class _TimeField extends StatelessWidget {
  final String label;
  final int minutes;
  final VoidCallback onTap;

  const _TimeField({
    required this.label,
    required this.minutes,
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
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.schedule, color: Colors.white54, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    formatMinutes(minutes),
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

class _MapPlaceholder extends StatelessWidget {
  const _MapPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 140,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.mapBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.teal.withValues(alpha: 0.5),
              width: 1.5,
            ),
          ),
          child: const Icon(
            Icons.location_on_outlined,
            color: Colors.teal,
            size: 32,
          ),
        ),
      ),
    );
  }
}