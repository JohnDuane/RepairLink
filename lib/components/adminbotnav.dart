import 'package:flutter/material.dart';
import 'package:repairlink/theme/app_colors.dart';

/// Admin bottom navigation: Home, Users, Reports, Profile.
/// The parent owns the selected index and handles taps.
class AdminBotNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final int reportCount;

  const AdminBotNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.reportCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bg,
        border: Border(top: BorderSide(color: Colors.white12)),
      ),
      child: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: onTap,
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.bg,
        elevation: 0,
        selectedItemColor: Colors.teal,
        unselectedItemColor: Colors.white70,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.people_outline),
            activeIcon: Icon(Icons.people),
            label: 'Users',
          ),
          BottomNavigationBarItem(
            icon: Badge(
              isLabelVisible: reportCount > 0,
              label: Text('$reportCount'),
              backgroundColor: Colors.teal,
              child: const Icon(Icons.flag_outlined),
            ),
            activeIcon: Badge(
              isLabelVisible: reportCount > 0,
              label: Text('$reportCount'),
              backgroundColor: Colors.teal,
              child: const Icon(Icons.flag),
            ),
            label: 'Reports',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}