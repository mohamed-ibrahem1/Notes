import 'package:cloud_firestore/cloud_firestore.dart';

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

  factory Task.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Task(
      id: doc.id,
      description: data['description'] ?? '',
      done: data['done'] ?? false,
      timestamp: data['timestamp'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {'description': description, 'done': done, 'timestamp': timestamp};
  }

  Task copyWith({
    String? id,
    String? description,
    bool? done,
    Timestamp? timestamp,
  }) {
    return Task(
      id: id ?? this.id,
      description: description ?? this.description,
      done: done ?? this.done,
      timestamp: timestamp ?? this.timestamp,
    );
  }
}
