import 'package:hive/hive.dart';

part 'note_local.g.dart';

@HiveType(typeId: 0)
class NoteLocal extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String title;

  @HiveField(2)
  String content;

  @HiveField(3)
  String? category;

  @HiveField(4)
  DateTime timestamp;

  @HiveField(5)
  bool isSynced;

  NoteLocal({
    required this.id,
    required this.title,
    required this.content,
    this.category,
    required this.timestamp,
    this.isSynced = false,
  });
}
