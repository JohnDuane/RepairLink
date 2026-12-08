import 'package:flutter/material.dart';
import 'package:repairlink/theme/app_colors.dart';

/// Pill-shaped filter chip used by customer search, notifications and
/// repair history. Pass [trailingIcon] for dropdown-style chips
/// (e.g. "Categories" with a chevron).
class AppFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? trailingIcon;

  const AppFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.trailingIcon,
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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 2),
                  Icon(trailingIcon, size: 16, color: Colors.white70),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}