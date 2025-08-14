import 'package:flutter/material.dart';

import 'notes_category_page.dart';
import 'tasks_page.dart';

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _currentIndex = 0;

  final List<Widget> _pages = [TasksPage(), NotesCategoryPage()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        height: 65,
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.task_alt_outlined, size: 30),
            selectedIcon: Icon(Icons.task_alt, size: 30),
            label: 'Tasks',
          ),
          NavigationDestination(
            icon: Icon(Icons.edit_note_outlined, size: 30),
            selectedIcon: Icon(Icons.edit_note, size: 30),
            label: 'Notes',
          ),
        ],
      ),
    );
  }
}
