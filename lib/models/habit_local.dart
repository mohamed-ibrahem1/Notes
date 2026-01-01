import 'package:hive/hive.dart';

part 'habit_local.g.dart';

@HiveType(
  typeId: 2,
) // Using typeId 2 since 0 and 1 are likely used for notes and tasks
class HabitLocal extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String title;

  @HiveField(2)
  int timestamp; // Store as seconds since epoch

  @HiveField(3)
  int? startDate; // Challenge start date (seconds since epoch)

  @HiveField(4)
  int? endDate; // Challenge end date (seconds since epoch)

  HabitLocal({
    required this.id,
    required this.title,
    required this.timestamp,
    this.startDate,
    this.endDate,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'timestamp': timestamp,
      if (startDate != null) 'startDate': startDate,
      if (endDate != null) 'endDate': endDate,
    };
  }

  factory HabitLocal.fromJson(Map<String, dynamic> json) {
    return HabitLocal(
      id: json['id'] as String,
      title: json['title'] as String,
      timestamp: json['timestamp'] as int,
      startDate: json['startDate'] as int?,
      endDate: json['endDate'] as int?,
    );
  }
}
