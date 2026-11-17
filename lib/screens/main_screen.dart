// lib/screens/main_screen.dart
import 'package:flutter/material.dart';

import '../auth/auth_repository.dart';

import 'home_screen.dart';
import 'rides_screen.dart';
import 'repairs_screen.dart';
import 'profile_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({
    super.key,
    required this.repository,
    required this.account,
    this.onScreen,
    this.sendTestError,
  });

  final AuthRepository repository;
  final Account account;
  final ValueChanged<String>? onScreen;
  final Future<void> Function()? sendTestError;

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  static const _screenNames = ['home', 'rides', 'repairs', 'profile'];

  @override
  void initState() {
    super.initState();
    widget.onScreen?.call(_screenNames[_selectedIndex]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: switch (_selectedIndex) {
        0 => const HomeScreen(),
        1 => const RidesScreen(),
        2 => const RepairsScreen(),
        _ => ProfileScreen(
          repository: widget.repository,
          account: widget.account,
          sendTestError: widget.sendTestError,
        ),
      },

      // Єдине нижнє меню на весь застосунок
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFFFF6B00),
        unselectedItemColor: const Color(0xFF757575),
        showUnselectedLabels: true,
        onTap: (index) {
          if (index == _selectedIndex) return;
          widget.onScreen?.call(_screenNames[index]);
          setState(() {
            _selectedIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.format_list_bulleted),
            label: 'Rides',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.build_outlined),
            activeIcon: Icon(Icons.build),
            label: 'Repairs',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
