// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'habit_local.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class HabitLocalAdapter extends TypeAdapter<HabitLocal> {
  @override
  final int typeId = 2;

  @override
  HabitLocal read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return HabitLocal(
      id: fields[0] as String,
      title: fields[1] as String,
      timestamp: fields[2] as int,
      startDate: fields[3] as int?,
      endDate: fields[4] as int?,
    );
  }

  @override
  void write(BinaryWriter writer, HabitLocal obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.timestamp)
      ..writeByte(3)
      ..write(obj.startDate)
      ..writeByte(4)
      ..write(obj.endDate);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HabitLocalAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
