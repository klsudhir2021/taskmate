// lib/models/task.g.dart
// Hand-written Hive adapters (equivalent to what build_runner generates).
// If you change the Task model, regenerate with: dart run build_runner build

part of 'task.dart';

class PriorityAdapter extends TypeAdapter<Priority> {
  @override
  final int typeId = 0;

  @override
  Priority read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return Priority.low;
      case 1:
        return Priority.medium;
      case 2:
        return Priority.high;
      default:
        return Priority.medium;
    }
  }

  @override
  void write(BinaryWriter writer, Priority obj) {
    switch (obj) {
      case Priority.low:
        writer.writeByte(0);
        break;
      case Priority.medium:
        writer.writeByte(1);
        break;
      case Priority.high:
        writer.writeByte(2);
        break;
    }
  }
}

class TaskCategoryAdapter extends TypeAdapter<TaskCategory> {
  @override
  final int typeId = 1;

  @override
  TaskCategory read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return TaskCategory.office;
      case 1:
        return TaskCategory.personal;
      case 2:
        return TaskCategory.email;
      case 3:
        return TaskCategory.meeting;
      case 4:
        return TaskCategory.other;
      default:
        return TaskCategory.office;
    }
  }

  @override
  void write(BinaryWriter writer, TaskCategory obj) {
    switch (obj) {
      case TaskCategory.office:
        writer.writeByte(0);
        break;
      case TaskCategory.personal:
        writer.writeByte(1);
        break;
      case TaskCategory.email:
        writer.writeByte(2);
        break;
      case TaskCategory.meeting:
        writer.writeByte(3);
        break;
      case TaskCategory.other:
        writer.writeByte(4);
        break;
    }
  }
}

class TaskAdapter extends TypeAdapter<Task> {
  @override
  final int typeId = 2;

  @override
  Task read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Task(
      id: fields[0] as String,
      title: fields[1] as String,
      description: fields[2] as String?,
      dueDate: fields[3] as DateTime?,
      priority: fields[4] as Priority,
      category: fields[5] as TaskCategory,
      isDone: fields[6] as bool,
      createdAt: fields[7] as DateTime,
      completedAt: fields[8] as DateTime?,
      tags: (fields[9] as List).cast<String>(),
      emailSender: fields[10] as String?,
      emailSubject: fields[11] as String?,
      reminderSet: fields[12] as bool,
      notificationId: fields[13] as int?,
    );
  }

  @override
  void write(BinaryWriter writer, Task obj) {
    writer
      ..writeByte(14)
      ..writeByte(0)..write(obj.id)
      ..writeByte(1)..write(obj.title)
      ..writeByte(2)..write(obj.description)
      ..writeByte(3)..write(obj.dueDate)
      ..writeByte(4)..write(obj.priority)
      ..writeByte(5)..write(obj.category)
      ..writeByte(6)..write(obj.isDone)
      ..writeByte(7)..write(obj.createdAt)
      ..writeByte(8)..write(obj.completedAt)
      ..writeByte(9)..write(obj.tags)
      ..writeByte(10)..write(obj.emailSender)
      ..writeByte(11)..write(obj.emailSubject)
      ..writeByte(12)..write(obj.reminderSet)
      ..writeByte(13)..write(obj.notificationId);
  }
}
