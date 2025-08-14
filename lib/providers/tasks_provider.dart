import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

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

  List<Task> get tasks => _tasks;
  bool get isLoading => _isLoading;

  Future<void> loadTasks() async {
    _isLoading = true;
    notifyListeners();

    try {
      final QuerySnapshot snapshot = await _firestore
          .collection('tasks')
          .orderBy('timestamp', descending: true)
          .get();

      _tasks = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Task(
          id: doc.id,
          description: data['description'] ?? '',
          done: data['done'] ?? false,
          timestamp: data['timestamp'] ?? Timestamp.now(),
        );
      }).toList();
    } catch (e) {
      debugPrint('Error loading tasks: $e');
      _tasks = [];
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> addTask(String description) async {
    try {
      final docRef = await _firestore.collection('tasks').add({
        'description': description,
        'done': false,
        'timestamp': Timestamp.now(),
      });

      final newTask = Task(
        id: docRef.id,
        description: description,
        done: false,
        timestamp: Timestamp.now(),
      );

      _tasks.insert(0, newTask);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding task: $e');
      rethrow;
    }
  }

  Future<void> updateTaskStatus(String taskId, bool done) async {
    try {
      await _firestore.collection('tasks').doc(taskId).update({'done': done});

      final taskIndex = _tasks.indexWhere((task) => task.id == taskId);
      if (taskIndex != -1) {
        _tasks[taskIndex] = Task(
          id: _tasks[taskIndex].id,
          description: _tasks[taskIndex].description,
          done: done,
          timestamp: _tasks[taskIndex].timestamp,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error updating task: $e');
      rethrow;
    }
  }

  Future<void> deleteTask(String taskId) async {
    try {
      await _firestore.collection('tasks').doc(taskId).delete();
      _tasks.removeWhere((task) => task.id == taskId);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting task: $e');
      rethrow;
    }
  }

  Future<void> clearAllTasks() async {
    try {
      final batch = _firestore.batch();
      for (final task in _tasks) {
        batch.delete(_firestore.collection('tasks').doc(task.id));
      }
      await batch.commit();
      _tasks.clear();
      notifyListeners();
    } catch (e) {
      debugPrint('Error clearing tasks: $e');
      rethrow;
    }
  }
}
