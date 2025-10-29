import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/task.dart';
import '../../models/task_local.dart';
import '../data_sources/local/tasks_local_data_source.dart';
import '../data_sources/remote/tasks_remote_data_source.dart';

/// Repository that manages tasks data from both local and remote sources.
///
/// This is the single source of truth for tasks data.
/// Follows the repository pattern for clean architecture.
class TasksRepository {
  final TasksLocalDataSource _localDataSource;
  final TasksRemoteDataSource _remoteDataSource;

  TasksRepository({
    required TasksLocalDataSource localDataSource,
    required TasksRemoteDataSource remoteDataSource,
  }) : _localDataSource = localDataSource,
       _remoteDataSource = remoteDataSource;

  /// Get all tasks from local cache
  Future<List<Task>> getTasksFromCache() async {
    final localTasks = await _localDataSource.getAllTasks();
    return localTasks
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
  }

  /// Load all tasks from remote source
  Future<List<Task>> loadTasksFromRemote() async {
    final remoteTasks = await _remoteDataSource.getAllTasks();

    // Save to local cache (mark as synced)
    final localTasks = remoteTasks.map((task) {
      return TaskLocal(
        id: task.id,
        description: task.description,
        done: task.done,
        timestamp: (task.timestamp).toDate(),
        isSynced: true,
      );
    }).toList();

    await _localDataSource.saveTasks(localTasks);

    // IMPORTANT: Return merged data from cache (includes both remote + unsynced local)
    return await getTasksFromCache();
  }

  /// Add a new task
  Future<void> addTask({
    required String description,
    required bool done,
    required bool isOnline,
  }) async {
    final timestamp = DateTime.now();
    final id = timestamp.millisecondsSinceEpoch.toString();

    final localTask = TaskLocal(
      id: id,
      description: description,
      done: done,
      timestamp: timestamp,
      isSynced: false,
    );

    // Always save locally first
    await _localDataSource.saveTask(localTask);

    // Try to sync to remote if online
    if (isOnline) {
      try {
        await _remoteDataSource.addTask(
          id: id,
          description: description,
          done: done,
          timestamp: timestamp,
        );

        // Mark as synced
        localTask.isSynced = true;
        await _localDataSource.updateTask(localTask);
      } catch (e) {
        // Will be synced later
        rethrow;
      }
    }
  }

  /// Update an existing task
  Future<void> updateTask({
    required String id,
    required String description,
    required bool done,
    required bool isOnline,
  }) async {
    final timestamp = DateTime.now();

    final localTask = await _localDataSource.getTaskById(id);
    if (localTask == null) return;

    localTask.description = description;
    localTask.done = done;
    localTask.timestamp = timestamp;
    localTask.isSynced = false;

    await _localDataSource.updateTask(localTask);

    if (isOnline) {
      try {
        await _remoteDataSource.updateTask(
          id: id,
          description: description,
          done: done,
          timestamp: timestamp,
        );

        localTask.isSynced = true;
        await _localDataSource.updateTask(localTask);
      } catch (e) {
        // Will be synced later
        rethrow;
      }
    }
  }

  /// Toggle task completion status
  Future<void> toggleTaskStatus({
    required String id,
    required bool done,
    required bool isOnline,
  }) async {
    final localTask = await _localDataSource.getTaskById(id);
    if (localTask == null) return;

    localTask.done = done;
    localTask.isSynced = false;

    await _localDataSource.updateTask(localTask);

    if (isOnline) {
      try {
        await _remoteDataSource.toggleTaskStatus(id: id, done: done);

        localTask.isSynced = true;
        await _localDataSource.updateTask(localTask);
      } catch (e) {
        // Will be synced later
        rethrow;
      }
    }
  }

  /// Delete a task
  Future<void> deleteTask({required String id, required bool isOnline}) async {
    await _localDataSource.deleteTask(id);

    if (isOnline) {
      try {
        await _remoteDataSource.deleteTask(id);
      } catch (e) {
        // Already deleted locally
        rethrow;
      }
    }
  }

  /// Clear completed tasks
  Future<void> clearCompletedTasks({required bool isOnline}) async {
    final allTasks = await _localDataSource.getAllTasks();
    final completedTasks = allTasks.where((task) => task.done).toList();

    // Delete from local
    await _localDataSource.deleteTasks(
      completedTasks.map((t) => t.id).toList(),
    );

    if (isOnline) {
      try {
        await _remoteDataSource.deleteTasks(
          completedTasks.map((t) => t.id).toList(),
        );
      } catch (e) {
        // Already deleted locally
        rethrow;
      }
    }
  }

  /// Sync unsynced local tasks to remote
  Future<void> syncUnsyncedTasks() async {
    final unsyncedTasks = await _localDataSource.getUnsyncedTasks();

    if (unsyncedTasks.isEmpty) return;

    for (final task in unsyncedTasks) {
      try {
        await _remoteDataSource.addTask(
          id: task.id,
          description: task.description,
          done: task.done,
          timestamp: task.timestamp,
        );

        task.isSynced = true;
        await _localDataSource.updateTask(task);
      } catch (e) {
        // Continue with next task
        continue;
      }
    }
  }

  /// Listen to real-time updates from remote
  Stream<List<Task>> watchTasks() {
    return _remoteDataSource.watchTasks();
  }

  /// Clear all tasks
  Future<void> clearAllTasks({required bool isOnline}) async {
    final allTasks = await _localDataSource.getAllTasks();

    // Clear local cache first
    await _localDataSource.clearAll();

    if (isOnline) {
      try {
        // Delete all remote tasks by IDs
        await _remoteDataSource.deleteTasks(allTasks.map((t) => t.id).toList());
      } catch (e) {
        // Already cleared locally; propagate to caller if needed
        rethrow;
      }
    }
  }
}
