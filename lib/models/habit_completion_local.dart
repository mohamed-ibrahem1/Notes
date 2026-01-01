import 'package:hive/hive.dart';

part 'habit_completion_local.g.dart';

@HiveType(typeId: 3)
class HabitCompletionLocal extends HiveObject {
  @HiveField(0)
  String habitId;

  @HiveField(1)
  String date; // Format: yyyy-MM-dd

  @HiveField(2)
  int timestamp; // Seconds since epoch

  HabitCompletionLocal({
    required this.habitId,
    required this.date,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return {'habitId': habitId, 'date': date, 'timestamp': timestamp};
  }

  factory HabitCompletionLocal.fromJson(Map<String, dynamic> json) {
    return HabitCompletionLocal(
      habitId: json['habitId'] as String,
      date: json['date'] as String,
      timestamp: json['timestamp'] as int,
    );
  }
}
