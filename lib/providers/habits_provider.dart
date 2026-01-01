import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/habit_local.dart';
import '../models/habit.dart';
import '../models/habit_completion_local.dart';

class HabitsProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<Habit> _habits = [];
  bool _isLoading = false;
  bool _isOnline = true;
  late Box<HabitLocal> _habitsBox;
  late Box<HabitCompletionLocal> _completionsBox;
  bool _isInitialized = false;

  // Real-time stream subscription
  StreamSubscription<QuerySnapshot>? _habitsStreamSubscription;
  final Map<String, StreamSubscription<QuerySnapshot>?>
  _completionsStreamSubscriptions = {};

  List<Habit> get habits => _habits;
  bool get isLoading => _isLoading;
  bool get isOnline => _isOnline;

  // Initialize Hive and connectivity monitoring
  Future<void> initializeLocal() async {
    // Prevent re-initialization
    if (_isInitialized) {
      debugPrint('HabitsProvider already initialized, reloading from local...');
      await _loadFromLocal();
      return;
    }

    try {
      // Open Hive boxes
      _habitsBox = await Hive.openBox<HabitLocal>('habits');
      _completionsBox = await Hive.openBox<HabitCompletionLocal>(
        'habit_completions',
      );

      // Check initial connectivity
      final connectivityResult = await Connectivity().checkConnectivity();
      _isOnline = !connectivityResult.contains(ConnectivityResult.none);

      // Monitor connectivity changes
      Connectivity().onConnectivityChanged.listen((results) {
        final wasOnline = _isOnline;
        _isOnline = !results.contains(ConnectivityResult.none);

        if (!wasOnline && _isOnline) {
          syncWithFirestore();
        }

        notifyListeners();
      });

      // Load from local storage
      await _loadFromLocal();

      // Sync with Firestore if online
      if (_isOnline) {
        syncWithFirestore();
      }

      _isInitialized = true;
    } catch (e) {
      debugPrint('Error initializing habits local storage: $e');
    }
  }

  // Load habits from local storage
  Future<void> _loadFromLocal() async {
    try {
      final localHabits = _habitsBox.values.toList();
      _habits = localHabits.map((habitLocal) {
        return Habit(
          id: habitLocal.id,
          title: habitLocal.title,
          timestamp: Timestamp.fromMillisecondsSinceEpoch(
            habitLocal.timestamp * 1000,
          ),
          startDate: habitLocal.startDate != null
              ? Timestamp.fromMillisecondsSinceEpoch(
                  habitLocal.startDate! * 1000,
                )
              : null,
          endDate: habitLocal.endDate != null
              ? Timestamp.fromMillisecondsSinceEpoch(
                  habitLocal.endDate! * 1000,
                )
              : null,
        );
      }).toList();

      // Sort by timestamp (newest first)
      _habits.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading habits from local storage: $e');
    }
  }

  // Sync with Firestore
  Future<void> syncWithFirestore() async {
    if (!_isOnline) return;

    try {
      // Set up real-time listener if not already set up
      if (_habitsStreamSubscription == null) {
        _habitsStreamSubscription = _firestore
            .collection('habits')
            .orderBy('timestamp', descending: true)
            .snapshots()
            .listen((snapshot) {
              _habits = snapshot.docs
                  .map((doc) => Habit.fromFirestore(doc))
                  .toList();

              // Update local storage
              _updateLocalStorage();
              notifyListeners();
            });
      }
    } catch (e) {
      debugPrint('Error syncing habits with Firestore: $e');
    }
  }

  // Update local storage with current habits
  Future<void> _updateLocalStorage() async {
    try {
      await _habitsBox.clear();
      for (final habit in _habits) {
        final habitLocal = HabitLocal(
          id: habit.id,
          title: habit.title,
          timestamp: habit.timestamp.seconds,
          startDate: habit.startDate?.seconds,
          endDate: habit.endDate?.seconds,
        );
        await _habitsBox.put(habit.id, habitLocal);
      }
    } catch (e) {
      debugPrint('Error updating local storage: $e');
    }
  }

  // Add a new habit
  Future<void> addHabit(
    String title, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final timestamp = Timestamp.now();
      final startTimestamp =
          startDate != null ? Timestamp.fromDate(startDate) : null;
      final endTimestamp =
          endDate != null ? Timestamp.fromDate(endDate) : null;

      if (_isOnline) {
        // Add to Firestore only - the stream listener will update the local list
        final data = {
          'title': title,
          'timestamp': timestamp,
        };
        if (startTimestamp != null) data['startDate'] = startTimestamp;
        if (endTimestamp != null) data['endDate'] = endTimestamp;

        await _firestore.collection('habits').add(data);
      } else {
        // Offline mode: create temporary ID
        final tempId = DateTime.now().millisecondsSinceEpoch.toString();
        final newHabit = Habit(
          id: tempId,
          title: title,
          timestamp: timestamp,
          startDate: startTimestamp,
          endDate: endTimestamp,
        );
        _habits.insert(0, newHabit);

        // Save to local storage
        final habitLocal = HabitLocal(
          id: tempId,
          title: title,
          timestamp: timestamp.seconds,
          startDate: startTimestamp?.seconds,
          endDate: endTimestamp?.seconds,
        );
        await _habitsBox.put(tempId, habitLocal);
      }
    } catch (e) {
      debugPrint('Error adding habit: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Delete a habit
  Future<void> deleteHabit(String id) async {
    try {
      if (_isOnline) {
        await _firestore.collection('habits').doc(id).delete();
      }

      _habits.removeWhere((habit) => habit.id == id);
      await _habitsBox.delete(id);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting habit: $e');
    }
  }

  // Load habits (for pull-to-refresh)
  Future<void> loadHabits() async {
    if (_isOnline) {
      await syncWithFirestore();
    } else {
      await _loadFromLocal();
    }
  }

  @override
  void dispose() {
    _habitsStreamSubscription?.cancel();
    _completionsStreamSubscriptions.values.forEach((sub) => sub?.cancel());
    super.dispose();
  }

  // ===== Habit Completions =====

  /// Get completed dates for a specific habit
  Set<String> getCompletedDates(String habitId) {
    try {
      return _completionsBox.values
          .where((completion) => completion.habitId == habitId)
          .map((completion) => completion.date)
          .toSet();
    } catch (e) {
      debugPrint('Error loading completed dates: $e');
      return {};
    }
  }

  /// Toggle completion for a specific date
  Future<void> toggleCompletion(String habitId, String date) async {
    try {
      final key = '${habitId}_$date';

      if (_completionsBox.containsKey(key)) {
        // Remove completion
        await _completionsBox.delete(key);

        if (_isOnline) {
          await _firestore.collection('habit_completions').doc(key).delete();
        }
      } else {
        // Add completion
        final completion = HabitCompletionLocal(
          habitId: habitId,
          date: date,
          timestamp: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        );
        await _completionsBox.put(key, completion);

        if (_isOnline) {
          await _firestore.collection('habit_completions').doc(key).set({
            'habitId': habitId,
            'date': date,
            'timestamp': Timestamp.now(),
          });
        }
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Error toggling completion: $e');
    }
  }

  /// Sync completions for a specific habit
  Future<void> syncCompletions(String habitId) async {
    if (!_isOnline) return;

    try {
      // Cancel existing subscription for this habit
      _completionsStreamSubscriptions[habitId]?.cancel();

      // Set up real-time listener for completions
      _completionsStreamSubscriptions[habitId] = _firestore
          .collection('habit_completions')
          .where('habitId', isEqualTo: habitId)
          .snapshots()
          .listen((snapshot) async {
            // Update local storage
            for (final doc in snapshot.docs) {
              final data = doc.data();
              final completion = HabitCompletionLocal(
                habitId: data['habitId'] ?? '',
                date: data['date'] ?? '',
                timestamp: (data['timestamp'] as Timestamp).seconds,
              );
              await _completionsBox.put(doc.id, completion);
            }
            notifyListeners();
          });
    } catch (e) {
      debugPrint('Error syncing completions: $e');
    }
  }
}
