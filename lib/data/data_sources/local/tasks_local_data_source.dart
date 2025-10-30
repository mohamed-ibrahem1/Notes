import 'package:hive_flutter/hive_flutter.dart';

import '../../../models/task_local.dart';

/// Local data source for tasks using Hive database.
///
/// Responsible for all local database operations.
class TasksLocalDataSource {
  Box<TaskLocal>? _tasksBox;

  bool get isInitialized => _tasksBox != null;

  /// Initialize the local database
  Future<void> initialize() async {
    _tasksBox = await Hive.openBox<TaskLocal>('tasks');
  }

  /// Get all tasks from local storage
  Future<List<TaskLocal>> getAllTasks() async {
    if (_tasksBox == null) return [];
    return _tasksBox!.values.toList();
  }

  /// Get a task by ID
  Future<TaskLocal?> getTaskById(String id) async {
    if (_tasksBox == null) return null;
    return _tasksBox!.get(id);
  }

  /// Get unsynced tasks
  Future<List<TaskLocal>> getUnsyncedTasks() async {
    if (_tasksBox == null) return [];
    return _tasksBox!.values.where((task) => !task.isSynced).toList();
  }

  /// Save a single task
  Future<void> saveTask(TaskLocal task) async {
    if (_tasksBox == null) return;
    await _tasksBox!.put(task.id, task);
  }

  /// Save multiple tasks
  Future<void> saveTasks(List<TaskLocal> tasks) async {
    if (_tasksBox == null) return;
    final Map<String, TaskLocal> tasksMap = {
      for (var task in tasks) task.id: task,
    };
    await _tasksBox!.putAll(tasksMap);
  }

  /// Update a task
  Future<void> updateTask(TaskLocal task) async {
    if (_tasksBox == null) return;
    // Use put to handle both inserted and existing objects safely.
    // Calling HiveObject.save() throws if the object is not currently in a box.
    await _tasksBox!.put(task.id, task);
  }

  /// Delete a task by ID
  Future<void> deleteTask(String id) async {
    if (_tasksBox == null) return;
    await _tasksBox!.delete(id);
  }

  /// Delete multiple tasks by IDs
  Future<void> deleteTasks(List<String> ids) async {
    if (_tasksBox == null) return;
    await _tasksBox!.deleteAll(ids);
  }

  /// Clear all tasks
  Future<void> clearAll() async {
    if (_tasksBox == null) return;
    await _tasksBox!.clear();
  }

  /// Get the number of tasks in storage
  int get tasksCount => _tasksBox?.length ?? 0;
}
