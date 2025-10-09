// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_local.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class TaskLocalAdapter extends TypeAdapter<TaskLocal> {
  @override
  final int typeId = 1;

  @override
  TaskLocal read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return TaskLocal(
      id: fields[0] as String,
      description: fields[1] as String,
      done: fields[2] as bool,
      timestamp: fields[3] as DateTime,
      isSynced: fields[4] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, TaskLocal obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.description)
      ..writeByte(2)
      ..write(obj.done)
      ..writeByte(3)
      ..write(obj.timestamp)
      ..writeByte(4)
      ..write(obj.isSynced);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaskLocalAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
