import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/services/connectivity_service.dart';
import '../../data/data_sources/local/tasks_local_data_source.dart';
import '../../data/repositories/tasks_repository.dart';
import '../../models/task.dart';

/// ViewModel for managing tasks presentation logic and UI state.
///
/// Follows MVVM pattern - contains UI state and presentation logic only.
/// All business logic is delegated to TasksRepository.
class TasksViewModel extends ChangeNotifier {
  final TasksRepository _repository;
  final TasksLocalDataSource _localDataSource;
  final ConnectivityService _connectivityService;

  // UI State
  List<Task> _tasks = [];
  bool _isLoading = false;

  // Real-time stream subscription
  StreamSubscription<List<Task>>? _tasksStreamSubscription;
  StreamSubscription<bool>? _connectivitySubscription;

  TasksViewModel({
    required TasksRepository repository,
    required TasksLocalDataSource localDataSource,
    required ConnectivityService connectivityService,
  }) : _repository = repository,
       _localDataSource = localDataSource,
       _connectivityService = connectivityService;

  // Getters - UI State
  List<Task> get tasks => List.unmodifiable(_tasks);
  bool get isLoading => _isLoading;
  bool get isOnline => _connectivityService.isOnline;
  bool get isInitialized => _localDataSource.isInitialized;

  /// Initialize the view model
  Future<void> initialize() async {
    // Initialize local data source
    await _localDataSource.initialize();

    // Monitor connectivity changes
    _connectivitySubscription = _connectivityService.connectivityStream.listen((
      isNowOnline,
    ) {
      final wasOnline = _connectivityService.isOnline;

      if (isNowOnline && !wasOnline) {
        // Just came online, sync with Firestore
        if (kDebugMode) print('Came online, syncing tasks with Firestore...');
        _syncWithFirestore();
        enableRealtimeSync();
      } else if (!isNowOnline && wasOnline) {
        // Went offline, cancel stream
        _tasksStreamSubscription?.cancel();
      }
      notifyListeners();
    });

    // Enable real-time sync if online
    if (isOnline) {
      if (kDebugMode)
        print('🌐 Tasks: Device is online, enabling real-time sync...');
      enableRealtimeSync();
      // On cold start while online, make sure any locally queued offline tasks
      // are uploaded to Firestore (important when the app was closed while offline).
      await _repository.syncUnsyncedTasks();
      // Refresh UI state from cache after potential sync
      _tasks = await _repository.getTasksFromCache();
      notifyListeners();
    } else {
      if (kDebugMode)
        print('📴 Tasks: Device is offline, real-time sync NOT enabled');
    }

    if (kDebugMode)
      print('✅ Tasks: TasksViewModel initialized, isOnline: $isOnline');
  }

  /// Enable real-time sync with Firestore
  void enableRealtimeSync() {
    if (!isOnline || !_localDataSource.isInitialized) return;

    _tasksStreamSubscription?.cancel();

    _tasksStreamSubscription = _repository.watchTasks().listen(
      (remoteTasks) async {
        // Update UI state
        _tasks = remoteTasks;
        notifyListeners();

        if (kDebugMode) {
          print('Real-time sync: ${remoteTasks.length} tasks received');
        }
      },
      onError: (error) {
        if (kDebugMode) print('Real-time sync error: $error');
      },
    );

    if (kDebugMode) print('Real-time sync enabled for tasks');
  }

  @override
  void dispose() {
    _tasksStreamSubscription?.cancel();
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  /// Command: Load tasks from repository
  Future<void> loadTasks({bool refresh = false}) async {
    if (!_localDataSource.isInitialized) {
      if (kDebugMode) print('⚠️ Tasks: Not initialized yet, skipping load');
      _setLoading(false);
      return;
    }

    if (_isLoading) return;

    _setLoading(true);

    try {
      if (isOnline) {
        // Load from remote and cache
        final remoteTasks = await _repository.loadTasksFromRemote();
        _tasks = remoteTasks;
      } else {
        // Load from cache only
        _tasks = await _repository.getTasksFromCache();
      }

      if (kDebugMode) print('✅ Loaded ${_tasks.length} tasks');
    } catch (e) {
      if (kDebugMode) print('⚠️ Error loading tasks: $e');
      // Load from cache on error
      _tasks = await _repository.getTasksFromCache();
    } finally {
      _setLoading(false);
    }
  }

  /// Command: Add a new task
  Future<void> addTask({
    required String description,
    required bool done,
  }) async {
    _setLoading(true);

    try {
      await _repository.addTask(
        description: description,
        done: done,
        isOnline: isOnline,
      );

      // Immediately refresh from local cache to reflect change offline/online
      _tasks = await _repository.getTasksFromCache();
      notifyListeners();
    } catch (e) {
      if (kDebugMode) print('Error adding task: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  /// Command: Update an existing task
  Future<void> updateTask({
    required String id,
    required String description,
    required bool done,
  }) async {
    _setLoading(true);

    try {
      await _repository.updateTask(
        id: id,
        description: description,
        done: done,
        isOnline: isOnline,
      );

      // Refresh from local cache to reflect change immediately
      _tasks = await _repository.getTasksFromCache();
      notifyListeners();
    } catch (e) {
      if (kDebugMode) print('Error updating task: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  /// Command: Toggle task completion status
  Future<void> toggleTaskStatus(String id, bool done) async {
    // Optimistic update
    final taskIndex = _tasks.indexWhere((t) => t.id == id);
    if (taskIndex != -1) {
      _tasks[taskIndex] = _tasks[taskIndex].copyWith(done: done);
      notifyListeners();
    }

    try {
      await _repository.toggleTaskStatus(
        id: id,
        done: done,
        isOnline: isOnline,
      );
    } catch (e) {
      if (kDebugMode) print('Error toggling task: $e');
      // Revert on error
      await loadTasks();
      rethrow;
    }
  }

  /// Command: Delete a task
  Future<void> deleteTask(String id) async {
    _setLoading(true);

    try {
      await _repository.deleteTask(id: id, isOnline: isOnline);

      // Update UI immediately
      _tasks.removeWhere((task) => task.id == id);
      notifyListeners();
    } catch (e) {
      if (kDebugMode) print('Error deleting task: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  /// Command: Clear completed tasks
  Future<void> clearCompletedTasks() async {
    _setLoading(true);

    try {
      await _repository.clearCompletedTasks(isOnline: isOnline);

      // Refresh from local cache to reflect change immediately
      _tasks = await _repository.getTasksFromCache();
      notifyListeners();
    } catch (e) {
      if (kDebugMode) print('Error clearing completed tasks: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  /// Command: Clear all tasks
  Future<void> clearAllTasks() async {
    _setLoading(true);

    try {
      await _repository.clearAllTasks(isOnline: isOnline);

      // Refresh from local cache to reflect change immediately
      _tasks = await _repository.getTasksFromCache();
      notifyListeners();
    } catch (e) {
      if (kDebugMode) print('Error clearing all tasks: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Private helper methods
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<void> _syncWithFirestore() async {
    try {
      await _repository.syncUnsyncedTasks();
      await loadTasks();
    } catch (e) {
      if (kDebugMode) print('Error syncing with Firestore: $e');
    }
  }
}
