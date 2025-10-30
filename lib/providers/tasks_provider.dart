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

  // Debounce timer for updates
  Timer? _debounceTimer;
  final Map<String, bool> _pendingUpdates = {};

  // Real-time stream subscription
  StreamSubscription<QuerySnapshot>? _tasksStreamSubscription;

  List<Task> get tasks => _tasks;
  bool get isLoading => _isLoading;
  bool get isOnline => _isOnline;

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
          // Enable real-time sync
          enableRealtimeSync();
        } else if (!_isOnline && wasOnline) {
          // Went offline, cancel stream
          _tasksStreamSubscription?.cancel();
        }
        notifyListeners();
      });

      // Enable real-time sync if online
      if (_isOnline) {
        if (kDebugMode)
          print('🌐 Tasks: Device is online, enabling real-time sync...');
        enableRealtimeSync();
        // Also flush any locally queued offline tasks on cold start while online
        await _syncWithFirestore();
      } else {
        if (kDebugMode)
          print('📴 Tasks: Device is offline, real-time sync NOT enabled');
      }

      if (kDebugMode) print('✅ Tasks: Hive initialized, isOnline: $_isOnline');
    } catch (e) {
      if (kDebugMode) print('Error initializing Hive for tasks: $e');
    }
  }

  Future<void> loadTasks({bool refresh = false}) async {
    // Prevent concurrent loads
    if (_isLoading) return;

    // If refreshing, clear local cache
    if (refresh) {
      await _tasksBox.clear();
    }

    _isLoading = true;
    notifyListeners();

    try {
      if (_isOnline) {
        // Load ALL tasks from Firestore on initial load (no pagination for tasks)
        // Real-time sync will handle updates after this
        try {
          final QuerySnapshot snapshot = await _firestore
              .collection('tasks')
              .orderBy('timestamp', descending: true)
              .get()
              .timeout(
                const Duration(seconds: 10),
                onTimeout: () => throw Exception('Loading tasks timed out'),
              );

          // Update local cache with ALL Firestore data (batch operation)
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
            print(
              'Loaded ${snapshot.docs.length} tasks from Firestore (all tasks)',
            );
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

  // Tasks don't use pagination - all tasks are loaded via real-time sync
  // This method is kept for compatibility but does nothing
  Future<void> loadMoreTasks() async {
    // No-op: Real-time sync handles all tasks automatically
  }

  Future<void> addTask(String description) async {
    try {
      final timestamp = DateTime.now();
      final id = DateTime.now().millisecondsSinceEpoch.toString();

      if (kDebugMode) {
        print('➕ Tasks: Adding new task with ID: $id');
        print('➕ Tasks: Description: "$description"');
        print('➕ Tasks: isOnline: $_isOnline');
      }

      // Save locally immediately
      final localTask = TaskLocal(
        id: id,
        description: description,
        done: false,
        timestamp: timestamp,
        isSynced: false,
      );
      await _tasksBox.put(id, localTask);

      if (kDebugMode) print('✅ Tasks: Saved to local cache');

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

          if (kDebugMode) print('✅ Tasks: Synced to Firestore successfully');
        } catch (e) {
          if (kDebugMode) print('⚠️ Tasks: Added locally, will sync later: $e');
        }
      } else {
        if (kDebugMode) print('📴 Tasks: Added locally (offline)');
      }

      // Reload tasks from local cache
      await loadTasks();

      if (kDebugMode)
        print('✅ Tasks: Task list reloaded, total tasks: ${_tasks.length}');
    } catch (e) {
      if (kDebugMode) print('❌ Tasks: Error adding task: $e');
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
    if (kDebugMode) {
      print('🔄 Tasks: enableRealtimeSync() called');
      print(
        '🔄 Tasks: Existing subscription = ${_tasksStreamSubscription != null}',
      );
    }

    if (_tasksStreamSubscription != null) {
      if (kDebugMode) print('⚠️ Tasks: Subscription already exists, skipping');
      return;
    }

    if (kDebugMode) print('🔄 Tasks: Setting up Firestore listener...');

    _tasksStreamSubscription = _firestore
        .collection('tasks')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .listen(
          (snapshot) async {
            if (kDebugMode) {
              print(
                '📥 Tasks: Snapshot received - ${snapshot.docs.length} total docs, ${snapshot.docChanges.length} changes',
              );
            }

            try {
              // Process only document changes (more efficient)
              for (var change in snapshot.docChanges) {
                final data = change.doc.data();
                if (data == null) continue;

                final timestamp = (data['timestamp'] as Timestamp).toDate();

                switch (change.type) {
                  case DocumentChangeType.added:
                  case DocumentChangeType.modified:
                    // Update or add to local cache
                    await _tasksBox.put(
                      change.doc.id,
                      TaskLocal(
                        id: change.doc.id,
                        description: data['description'] ?? '',
                        done: data['done'] ?? false,
                        timestamp: timestamp,
                        isSynced: true,
                      ),
                    );
                    if (kDebugMode) {
                      print(
                        '✅ Tasks Real-time: ${change.type.name} task ${change.doc.id} - "${data['description']}"',
                      );
                    }
                    break;
                  case DocumentChangeType.removed:
                    // Remove from local cache
                    await _tasksBox.delete(change.doc.id);
                    if (kDebugMode) {
                      print(
                        '🗑️ Tasks Real-time: removed task ${change.doc.id}',
                      );
                    }
                    break;
                }
              }

              // Update in-memory list from local cache
              final previousCount = _tasks.length;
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

              if (kDebugMode) {
                print(
                  '🔄 Tasks: Updated in-memory list from $previousCount to ${_tasks.length} tasks',
                );
              }

              notifyListeners();

              if (kDebugMode && snapshot.docChanges.isNotEmpty) {
                print(
                  '✅ Tasks Real-time sync: ${snapshot.docChanges.length} changes processed',
                );
              }
            } catch (e) {
              if (kDebugMode) print('❌ Tasks: Error in real-time sync: $e');
            }
          },
          onError: (error) {
            if (kDebugMode) print('❌ Tasks: Real-time sync error: $error');
          },
        );

    if (kDebugMode)
      print('✅ Tasks: Real-time sync enabled and listener active');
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
