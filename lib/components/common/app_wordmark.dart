import 'package:flutter/material.dart';

/// The "RepairLink" logo text: "Repair" in teal, "Link" in white.
/// Used on splash (50), login (50) and the registration steps (40).
class AppWordmark extends StatelessWidget {
  final double fontSize;

  const AppWordmark({super.key, this.fontSize = 50});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold);

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('Repair', style: style.copyWith(color: Colors.teal)),
        Text('Link', style: style.copyWith(color: Colors.white)),
      ],
    );
  }
}