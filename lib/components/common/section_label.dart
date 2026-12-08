import 'package:flutter/material.dart';

/// Small spaced-out uppercase label above a group ("TODAY", "MY ACTIVITY").
class SectionLabel extends StatelessWidget {
  final String text;

  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white54,
          fontSize: 12,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}