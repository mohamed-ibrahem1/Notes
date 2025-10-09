import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/task_local.dart';

class Task {
  final String id;
  final String description;
  final bool done;
  final Timestamp timestamp;

  Task({
    required this.id,
    required this.description,
    required this.done,
    required this.timestamp,
  });
}

class TasksProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<Task> _tasks = [];
  bool _isLoading = false;
  bool _isOnline = true;
  late Box<TaskLocal> _tasksBox;

  // Pagination
  static const int _pageSize = 20;
  DocumentSnapshot? _lastDocument;
  bool _hasMoreTasks = true;

  // Debounce timer for updates
  Timer? _debounceTimer;
  final Map<String, bool> _pendingUpdates = {};

  // Real-time stream subscription
  StreamSubscription<QuerySnapshot>? _tasksStreamSubscription;

  List<Task> get tasks => _tasks;
  bool get isLoading => _isLoading;
  bool get isOnline => _isOnline;
  bool get hasMoreTasks => _hasMoreTasks;

  // Initialize Hive and connectivity monitoring
  Future<void> initializeLocal() async {
    try {
      // Open Hive box
      _tasksBox = await Hive.openBox<TaskLocal>('tasks');

      // Check initial connectivity
      final connectivityResult = await Connectivity().checkConnectivity();
      _isOnline = !connectivityResult.contains(ConnectivityResult.none);

      // Monitor connectivity changes
      Connectivity().onConnectivityChanged.listen((
        List<ConnectivityResult> results,
      ) {
        final wasOnline = _isOnline;
        _isOnline = !results.contains(ConnectivityResult.none);

        if (_isOnline && !wasOnline) {
          // Just came online, sync with Firestore
          if (kDebugMode) print('Came online, syncing tasks with Firestore...');
          _syncWithFirestore();
        }
        notifyListeners();
      });

      if (kDebugMode) print('Hive initialized for tasks, isOnline: $_isOnline');
    } catch (e) {
      if (kDebugMode) print('Error initializing Hive for tasks: $e');
    }
  }

  Future<void> loadTasks({bool refresh = false}) async {
    // Prevent concurrent loads
    if (_isLoading) return;

    // If refreshing, reset pagination
    if (refresh) {
      _lastDocument = null;
      _hasMoreTasks = true;
      await _tasksBox.clear();
    }

    _isLoading = true;
    notifyListeners();

    try {
      if (_isOnline) {
        // Try to load from Firestore with pagination
        try {
          Query query = _firestore
              .collection('tasks')
              .orderBy('timestamp', descending: true)
              .limit(_pageSize);

          // If not first page, start after last document
          if (_lastDocument != null && !refresh) {
            query = query.startAfterDocument(_lastDocument!);
          }

          final QuerySnapshot snapshot = await query.get().timeout(
            const Duration(seconds: 10),
            onTimeout: () => throw Exception('Loading tasks timed out'),
          );

          // Check if we have more tasks
          _hasMoreTasks = snapshot.docs.length == _pageSize;

          // Update last document for next page
          if (snapshot.docs.isNotEmpty) {
            _lastDocument = snapshot.docs.last;
          }

          // Update local cache with Firestore data (batch operation)
          final batch = <String, TaskLocal>{};
          for (var doc in snapshot.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final timestamp = (data['timestamp'] as Timestamp).toDate();

            batch[doc.id] = TaskLocal(
              id: doc.id,
              description: data['description'] ?? '',
              done: data['done'] ?? false,
              timestamp: timestamp,
              isSynced: true,
            );
          }

          // Write all at once for better performance
          await _tasksBox.putAll(batch);

          if (kDebugMode)
            print('Loaded ${snapshot.docs.length} tasks from Firestore');
        } catch (e) {
          if (kDebugMode)
            print('Error loading from Firestore: $e, using local cache');
        }
      }

      // Load from local cache (optimized with lazy iteration)
      _tasks =
          _tasksBox.values
              .map(
                (local) => Task(
                  id: local.id,
                  description: local.description,
                  done: local.done,
                  timestamp: Timestamp.fromDate(local.timestamp),
                ),
              )
              .toList()
            ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

      if (kDebugMode) print('Loaded ${_tasks.length} tasks from local cache');
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading tasks: $e');
      _tasks = [];
      _isLoading = false;
      notifyListeners();
    }
  }

  // Load more tasks (pagination)
  Future<void> loadMoreTasks() async {
    if (!_hasMoreTasks || _isLoading) return;
    await loadTasks();
  }

  Future<void> addTask(String description) async {
    try {
      final timestamp = DateTime.now();
      final id = DateTime.now().millisecondsSinceEpoch.toString();

      // Save locally immediately
      final localTask = TaskLocal(
        id: id,
        description: description,
        done: false,
        timestamp: timestamp,
        isSynced: false,
      );
      await _tasksBox.put(id, localTask);

      // Try to sync to Firestore if online
      if (_isOnline) {
        try {
          await _firestore.collection('tasks').doc(id).set({
            'description': description,
            'done': false,
            'timestamp': Timestamp.fromDate(timestamp),
          });

          // Mark as synced
          localTask.isSynced = true;
          await localTask.save();

          if (kDebugMode) print('Task added and synced to Firestore');
        } catch (e) {
          if (kDebugMode) print('Task added locally, will sync later: $e');
        }
      } else {
        if (kDebugMode) print('Task added locally (offline)');
      }

      // Reload tasks from local cache
      await loadTasks();
    } catch (e) {
      debugPrint('Error adding task: $e');
      rethrow;
    }
  }

  Future<void> updateTaskStatus(String taskId, bool done) async {
    try {
      // Update locally first (immediate UI feedback)
      final localTask = _tasksBox.get(taskId);
      if (localTask != null) {
        localTask.done = done;
        localTask.isSynced = false;
        await localTask.save();

        // Update in-memory list for immediate UI update
        final index = _tasks.indexWhere((t) => t.id == taskId);
        if (index != -1) {
          _tasks[index] = Task(
            id: taskId,
            description: _tasks[index].description,
            done: done,
            timestamp: _tasks[index].timestamp,
          );
          notifyListeners();
        }

        // Store pending update
        _pendingUpdates[taskId] = done;

        // Debounce Firestore update
        _debounceTimer?.cancel();
        _debounceTimer = Timer(const Duration(milliseconds: 300), () {
          _flushPendingUpdates();
        });
      }
    } catch (e) {
      debugPrint('Error updating task: $e');
      rethrow;
    }
  }

  // Flush all pending updates to Firestore (batch operation)
  Future<void> _flushPendingUpdates() async {
    if (_pendingUpdates.isEmpty || !_isOnline) return;

    try {
      final batch = _firestore.batch();
      final updates = Map<String, bool>.from(_pendingUpdates);
      _pendingUpdates.clear();

      for (final entry in updates.entries) {
        batch.update(_firestore.collection('tasks').doc(entry.key), {
          'done': entry.value,
        });
      }

      await batch.commit();

      // Mark all as synced
      for (final taskId in updates.keys) {
        final localTask = _tasksBox.get(taskId);
        if (localTask != null) {
          localTask.isSynced = true;
          await localTask.save();
        }
      }

      if (kDebugMode)
        print('Batch updated ${updates.length} tasks to Firestore');
    } catch (e) {
      if (kDebugMode) print('Error flushing pending updates: $e');
      // Updates will be synced later via _syncWithFirestore
    }
  }

  Future<void> deleteTask(String taskId) async {
    try {
      // Delete locally first
      await _tasksBox.delete(taskId);

      // Try to delete from Firestore if online
      if (_isOnline) {
        try {
          await _firestore.collection('tasks').doc(taskId).delete();
          if (kDebugMode) print('Task deleted from Firestore');
        } catch (e) {
          if (kDebugMode)
            print('Task deleted locally, will sync deletion later: $e');
        }
      } else {
        if (kDebugMode) print('Task deleted locally (offline)');
      }

      // Reload tasks from local cache
      await loadTasks();
    } catch (e) {
      debugPrint('Error deleting task: $e');
      rethrow;
    }
  }

  Future<void> clearAllTasks() async {
    try {
      // Clear local cache first
      await _tasksBox.clear();

      // Try to clear from Firestore if online
      if (_isOnline) {
        try {
          final batch = _firestore.batch();
          for (final task in _tasks) {
            batch.delete(_firestore.collection('tasks').doc(task.id));
          }
          await batch.commit();
          if (kDebugMode) print('All tasks cleared from Firestore');
        } catch (e) {
          if (kDebugMode)
            print('Tasks cleared locally, will sync deletion later: $e');
        }
      } else {
        if (kDebugMode) print('All tasks cleared locally (offline)');
      }

      // Reload tasks (will be empty) from local cache
      await loadTasks();
    } catch (e) {
      debugPrint('Error clearing tasks: $e');
      rethrow;
    }
  }

  // Sync unsynced local changes to Firestore (batch operation)
  Future<void> _syncWithFirestore() async {
    if (!_isOnline) return;

    try {
      final unsyncedTasks = _tasksBox.values
          .where((task) => !task.isSynced)
          .toList();

      if (unsyncedTasks.isEmpty) return;

      // Use batch write for better performance
      final batch = _firestore.batch();

      for (final localTask in unsyncedTasks) {
        batch.set(_firestore.collection('tasks').doc(localTask.id), {
          'description': localTask.description,
          'done': localTask.done,
          'timestamp': Timestamp.fromDate(localTask.timestamp),
        });
      }

      await batch.commit();

      // Mark all as synced
      for (final localTask in unsyncedTasks) {
        localTask.isSynced = true;
        await localTask.save();
      }

      if (kDebugMode)
        print('Batch synced ${unsyncedTasks.length} tasks to Firestore');

      await loadTasks(refresh: true);
    } catch (e) {
      if (kDebugMode) print('Error during Firestore sync: $e');
    }
  }

  // Enable real-time Firestore listener
  void enableRealtimeSync() {
    if (_tasksStreamSubscription != null) return;

    _tasksStreamSubscription = _firestore
        .collection('tasks')
        .orderBy('timestamp', descending: true)
        .limit(_pageSize)
        .snapshots()
        .listen((snapshot) async {
          try {
            // Update local cache with real-time data
            final batch = <String, TaskLocal>{};
            for (var doc in snapshot.docs) {
              final data = doc.data();
              final timestamp = (data['timestamp'] as Timestamp).toDate();

              batch[doc.id] = TaskLocal(
                id: doc.id,
                description: data['description'] ?? '',
                done: data['done'] ?? false,
                timestamp: timestamp,
                isSynced: true,
              );
            }

            await _tasksBox.putAll(batch);

            // Update in-memory list
            _tasks =
                _tasksBox.values
                    .map(
                      (local) => Task(
                        id: local.id,
                        description: local.description,
                        done: local.done,
                        timestamp: Timestamp.fromDate(local.timestamp),
                      ),
                    )
                    .toList()
                  ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

            notifyListeners();
            if (kDebugMode)
              print('Real-time sync: Updated ${snapshot.docs.length} tasks');
          } catch (e) {
            if (kDebugMode) print('Error in real-time sync: $e');
          }
        });
  }

  // Disable real-time Firestore listener
  void disableRealtimeSync() {
    _tasksStreamSubscription?.cancel();
    _tasksStreamSubscription = null;
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _tasksStreamSubscription?.cancel();
    super.dispose();
  }
}
