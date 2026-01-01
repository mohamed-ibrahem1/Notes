import 'package:flutter/material.dart';

import 'notes_category_page.dart';
import 'tasks_page.dart';
import 'tracker_page.dart';

class MainScaffold extends StatefulWidget {
  final int initialIndex;

  const MainScaffold({super.key, this.initialIndex = 0});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  // Build the current page widget based on selection
  Widget _getCurrentPage() {
    switch (_currentIndex) {
      case 0:
        return const TasksPage();
      case 1:
        return const NotesCategoryPage();
      case 2:
        return const TrackerPage();
      default:
        return const TasksPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: _getCurrentPage(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.secondaryContainer,
        elevation: 3,
        height: 80,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          NavigationDestination(
            icon: Icon(
              Icons.check_circle_outline,
              color: colorScheme.onSurfaceVariant,
            ),
            selectedIcon: Icon(
              Icons.check_circle,
              color: colorScheme.onSecondaryContainer,
            ),
            label: 'Tasks',
          ),
          NavigationDestination(
            icon: Icon(
              Icons.note_outlined,
              color: colorScheme.onSurfaceVariant,
            ),
            selectedIcon: Icon(
              Icons.note,
              color: colorScheme.onSecondaryContainer,
            ),
            label: 'Notes',
          ),
          NavigationDestination(
            icon: Icon(
              Icons.track_changes_outlined,
              color: colorScheme.onSurfaceVariant,
            ),
            selectedIcon: Icon(
              Icons.track_changes,
              color: colorScheme.onSecondaryContainer,
            ),
            label: 'Tracker',
          ),
        ],
      ),
    );
  }
}
