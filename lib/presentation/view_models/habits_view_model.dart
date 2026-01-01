import 'package:flutter/foundation.dart';

import '../../models/habit.dart';
import '../../providers/habits_provider.dart';

/// ViewModel for managing habits presentation logic and UI state.
class HabitsViewModel extends ChangeNotifier {
  final HabitsProvider _provider;

  // UI State
  List<Habit> _habits = [];
  bool _isLoading = false;

  HabitsViewModel({required HabitsProvider provider}) : _provider = provider {
    // Listen to provider changes
    _provider.addListener(_onProviderChanged);
    // Initialize state from provider immediately
    _habits = _provider.habits;
    _isLoading = _provider.isLoading;
  }

  // Getters - UI State
  List<Habit> get habits => _habits;
  bool get isLoading => _isLoading;
  bool get isOnline => _provider.isOnline;

  void _onProviderChanged() {
    _habits = _provider.habits;
    _isLoading = _provider.isLoading;
    notifyListeners();
  }

  /// Initialize the view model
  Future<void> initialize() async {
    await _provider.initializeLocal();
    // Update state after initialization/reload
    _habits = _provider.habits;
    _isLoading = _provider.isLoading;
    notifyListeners();
  }

  /// Add a new habit
  Future<void> addHabit(
    String title, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (title.trim().isEmpty) return;
    await _provider.addHabit(
      title.trim(),
      startDate: startDate,
      endDate: endDate,
    );
  }

  /// Delete a habit
  Future<void> deleteHabit(String id) async {
    await _provider.deleteHabit(id);
  }

  /// Load habits (for pull-to-refresh)
  Future<void> loadHabits() async {
    await _provider.loadHabits();
  }

  /// Get completed dates for a habit
  Set<String> getCompletedDates(String habitId) {
    return _provider.getCompletedDates(habitId);
  }

  /// Toggle completion for a specific date
  Future<void> toggleCompletion(String habitId, String date) async {
    await _provider.toggleCompletion(habitId, date);
  }

  /// Sync completions for a habit
  Future<void> syncCompletions(String habitId) async {
    await _provider.syncCompletions(habitId);
  }

  @override
  void dispose() {
    _provider.removeListener(_onProviderChanged);
    super.dispose();
  }
}
