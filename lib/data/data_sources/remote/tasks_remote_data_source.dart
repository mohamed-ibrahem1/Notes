import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../models/task.dart';

/// Remote data source for tasks using Firebase Firestore.
///
/// Responsible for all remote database operations.
class TasksRemoteDataSource {
  final FirebaseFirestore _firestore;

  TasksRemoteDataSource({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Get all tasks (no pagination for tasks)
  Future<List<Task>> getAllTasks() async {
    final snapshot = await _firestore
        .collection('tasks')
        .orderBy('timestamp', descending: true)
        .get()
        .timeout(
          const Duration(seconds: 10),
          onTimeout: () => throw Exception('Loading tasks timed out'),
        );

    return snapshot.docs.map((doc) {
      final data = doc.data();
      return Task(
        id: doc.id,
        description: data['description'] ?? '',
        done: data['done'] ?? false,
        timestamp: data['timestamp'] as Timestamp,
      );
    }).toList();
  }

  /// Add a new task
  Future<void> addTask({
    required String id,
    required String description,
    required bool done,
    required DateTime timestamp,
  }) async {
    await _firestore.collection('tasks').doc(id).set({
      'description': description,
      'done': done,
      'timestamp': Timestamp.fromDate(timestamp),
    });
  }

  /// Update an existing task
  Future<void> updateTask({
    required String id,
    required String description,
    required bool done,
    required DateTime timestamp,
  }) async {
    await _firestore.collection('tasks').doc(id).update({
      'description': description,
      'done': done,
      'timestamp': Timestamp.fromDate(timestamp),
    });
  }

  /// Toggle task completion status
  Future<void> toggleTaskStatus({
    required String id,
    required bool done,
  }) async {
    await _firestore.collection('tasks').doc(id).update({'done': done});
  }

  /// Delete a task
  Future<void> deleteTask(String id) async {
    await _firestore.collection('tasks').doc(id).delete();
  }

  /// Delete multiple tasks (batch operation)
  Future<void> deleteTasks(List<String> ids) async {
    final batch = _firestore.batch();

    for (final id in ids) {
      batch.delete(_firestore.collection('tasks').doc(id));
    }

    await batch.commit();
  }

  /// Clear all tasks from Firestore, independent of local cache state.
  ///
  /// Uses batched deletes with chunking to respect Firestore limits.
  Future<void> clearAllTasksRemote() async {
    const int pageSize = 500; // Firestore batch write limit

    while (true) {
      final snapshot = await _firestore
          .collection('tasks')
          .limit(pageSize)
          .get();

      if (snapshot.docs.isEmpty) break;

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      if (snapshot.docs.length < pageSize) break; // No more pages
    }
  }

  /// Watch tasks in real-time
  Stream<List<Task>> watchTasks() {
    return _firestore
        .collection('tasks')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            final data = doc.data();
            return Task(
              id: doc.id,
              description: data['description'] ?? '',
              done: data['done'] ?? false,
              timestamp: data['timestamp'] as Timestamp,
            );
          }).toList();
        });
  }
}
