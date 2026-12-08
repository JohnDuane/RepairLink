import 'package:flutter/material.dart';
import 'package:repairlink/theme/app_colors.dart';

/// Shop owner bottom navigation: Home, Repairs, Quotes, Profile.
/// The parent owns the selected index and handles taps.
class ShopBotNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final int quoteCount;

  const ShopBotNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.quoteCount = 0,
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
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.build_outlined),
            activeIcon: Icon(Icons.build),
            label: 'Job',
          ),
          BottomNavigationBarItem(
            icon: Badge(
              isLabelVisible: quoteCount > 0,
              label: Text('$quoteCount'),
              backgroundColor: Colors.teal,
              child: const Icon(Icons.description_outlined),
            ),
            activeIcon: Badge(
              isLabelVisible: quoteCount > 0,
              label: Text('$quoteCount'),
              backgroundColor: Colors.teal,
              child: const Icon(Icons.description),
            ),
            label: 'Quotes',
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