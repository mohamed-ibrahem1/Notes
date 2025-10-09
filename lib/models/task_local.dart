import 'package:hive/hive.dart';

part 'task_local.g.dart';

@HiveType(typeId: 1)
class TaskLocal extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String description;

  @HiveField(2)
  bool done;

  @HiveField(3)
  DateTime timestamp;

  @HiveField(4)
  bool isSynced;

  TaskLocal({
    required this.id,
    required this.description,
    required this.done,
    required this.timestamp,
    this.isSynced = false,
  });
}
