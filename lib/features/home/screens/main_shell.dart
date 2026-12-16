import 'package:flutter/material.dart';
import '../../archive/screens/archive_screen.dart';
import '../../security_backup/screens/settings_screen.dart';
import '../../sessions/screens/session_form_screen.dart';
import '../../students/screens/students_screen.dart';
import 'dashboard_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(onNavigateTab: (idx) => setState(() => _currentIndex = idx)),
      const SessionFormScreen(),
      const ArchiveScreen(),
      const StudentsScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: pages),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SessionFormScreen()),
              ),
              icon: const Icon(Icons.add),
              label: const Text('حصة جديدة'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.edit_calendar_outlined), label: 'الدفتر'),
          NavigationDestination(icon: Icon(Icons.archive_outlined), label: 'الأرشيف'),
          NavigationDestination(icon: Icon(Icons.people_outline), label: 'التلاميذ'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'الإعدادات'),
        ],
      ),
    );
  }
}
