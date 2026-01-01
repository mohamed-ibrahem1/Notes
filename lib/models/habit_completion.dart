import 'package:cloud_firestore/cloud_firestore.dart';

class HabitCompletion {
  final String habitId;
  final String date; // Format: yyyy-MM-dd
  final Timestamp timestamp;

  HabitCompletion({
    required this.habitId,
    required this.date,
    required this.timestamp,
  });

  factory HabitCompletion.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return HabitCompletion(
      habitId: data['habitId'] ?? '',
      date: data['date'] ?? '',
      timestamp: data['timestamp'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {'habitId': habitId, 'date': date, 'timestamp': timestamp};
  }
}
