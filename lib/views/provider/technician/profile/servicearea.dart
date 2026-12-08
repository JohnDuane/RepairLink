import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/app_card.dart';
import 'package:repairlink/components/common/section_label.dart';
import 'package:repairlink/data/dummy_data.dart'; // Will add vars here
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';

class ServiceAreaPage extends StatefulWidget {
  const ServiceAreaPage({super.key});

  @override
  State<ServiceAreaPage> createState() => _ServiceAreaPageState();
}

class _ServiceAreaPageState extends State<ServiceAreaPage> {
  // State variables
  String _selectedDistance = techSelectedDistance;
  bool _homeServiceEnabled = true;

  void _changeAddress() {
    showAppSnack(context, 'Address change coming soon');
  }

  void _saveArea() {
    showAppSnack(context, 'Service area saved!');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Service area',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
        titleSpacing: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                children: [
                  // Map Placeholder
                  _MapPlaceholder(),
                  const SizedBox(height: 16),

                  // Address Row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              techServiceAddress,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              techServiceCity,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton(
                        onPressed: _changeAddress,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          minimumSize: Size.zero,
                        ),
                        child: const Text('Change', style: TextStyle(fontSize: 13)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Distance
                  const SectionLabel('HOW FAR WILL YOU TRAVEL?'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: techTravelDistances.map((dist) {
                      return _DistanceChip(
                        label: dist,
                        selected: _selectedDistance == dist,
                        onTap: () => setState(() => _selectedDistance = dist),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  // Home service toggle
                  AppCard(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Home service',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Customers can request a visit',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.6),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _homeServiceEnabled,
                          onChanged: (val) => setState(() => _homeServiceEnabled = val),
                          activeColor: Colors.teal,
                          activeTrackColor: AppColors.tealDark,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Open hours
                  const SectionLabel('OPEN'),
                  Row(
                    children: [
                      _InfoChip(label: techOpenDays),
                      const SizedBox(width: 8),
                      _InfoChip(label: techOpenHours),
                    ],
                  ),
                ],
              ),
            ),
            
            // Bottom Save Button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: AppPrimaryButton(
                label: 'Save area',
                onPressed: _saveArea,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 160,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.mapBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Abstract road lines
          CustomPaint(
            size: const Size(double.infinity, 160),
            painter: _MapLinesPainter(),
          ),
          // Dashed Circle
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.teal.withValues(alpha: 0.5),
                width: 1.5,
              ),
            ),
          ),
          // Pin Icon
          const Icon(Icons.location_on_outlined, color: Colors.teal, size: 32),
        ],
      ),
    );
  }
}

class _MapLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.teal.withValues(alpha: 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final path = Path();
    // Draw a couple of intersecting lines to simulate roads
    path.moveTo(0, size.height * 0.3);
    path.lineTo(size.width, size.height * 0.6);
    
    path.moveTo(size.width * 0.3, 0);
    path.lineTo(size.width * 0.6, size.height);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DistanceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DistanceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.tealDark : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? Colors.teal : Colors.white24,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;

  const _InfoChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}