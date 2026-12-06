import 'package:flutter/material.dart';
import 'bottom_nav_bar.dart';

class AdminBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AdminBottomNavBar({super.key, required this.currentIndex, required this.onTap});

  static const items = [
    NavItemData(icon: Icons.home_outlined, activeIcon: Icons.home, label: 'Home'),
    NavItemData(
        icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long, label: 'Transactions'),
    NavItemData(icon: Icons.person_outline, activeIcon: Icons.person, label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return AppBottomNavBar(currentIndex: currentIndex, onTap: onTap, items: items);
  }
}
