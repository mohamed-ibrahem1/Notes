import 'package:cloud_firestore/cloud_firestore.dart';

class Habit {
  final String id;
  final String title;
  final Timestamp timestamp;
  final Timestamp? startDate; // Challenge start date
  final Timestamp? endDate; // Challenge end date

  Habit({
    required this.id,
    required this.title,
    required this.timestamp,
    this.startDate,
    this.endDate,
  });

  factory Habit.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Habit(
      id: doc.id,
      title: data['title'] ?? '',
      timestamp: data['timestamp'] ?? Timestamp.now(),
      startDate: data['startDate'],
      endDate: data['endDate'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'timestamp': timestamp,
      if (startDate != null) 'startDate': startDate,
      if (endDate != null) 'endDate': endDate,
    };
  }

  Habit copyWith({
    String? id,
    String? title,
    Timestamp? timestamp,
    Timestamp? startDate,
    Timestamp? endDate,
  }) {
    return Habit(
      id: id ?? this.id,
      title: title ?? this.title,
      timestamp: timestamp ?? this.timestamp,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
    );
  }
}
