// lib/models/task.dart
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

part 'task.g.dart';

@HiveType(typeId: 0)
enum Priority {
  @HiveField(0) low,
  @HiveField(1) medium,
  @HiveField(2) high,
}

@HiveType(typeId: 1)
enum TaskCategory {
  @HiveField(0) office,
  @HiveField(1) personal,
  @HiveField(2) email,
  @HiveField(3) meeting,
  @HiveField(4) other,
}

@HiveType(typeId: 2)
class Task extends HiveObject {
  @HiveField(0) String id;
  @HiveField(1) String title;
  @HiveField(2) String? description;
  @HiveField(3) DateTime? dueDate;
  @HiveField(4) Priority priority;
  @HiveField(5) TaskCategory category;
  @HiveField(6) bool isDone;
  @HiveField(7) DateTime createdAt;
  @HiveField(8) DateTime? completedAt;
  @HiveField(9) List<String> tags;
  @HiveField(10) String? emailSender;     // for email-type tasks
  @HiveField(11) String? emailSubject;
  @HiveField(12) bool reminderSet;
  @HiveField(13) int? notificationId;

  Task({
    String? id,
    required this.title,
    this.description,
    this.dueDate,
    this.priority = Priority.medium,
    this.category = TaskCategory.office,
    this.isDone = false,
    DateTime? createdAt,
    this.completedAt,
    List<String>? tags,
    this.emailSender,
    this.emailSubject,
    this.reminderSet = false,
    this.notificationId,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        tags = tags ?? [];

  bool get isOverdue =>
      !isDone && dueDate != null && dueDate!.isBefore(DateTime.now());

  bool get isDueToday {
    if (dueDate == null) return false;
    final now = DateTime.now();
    return dueDate!.year == now.year &&
        dueDate!.month == now.month &&
        dueDate!.day == now.day;
  }

  bool get isDueThisWeek {
    if (dueDate == null) return false;
    final now = DateTime.now();
    final weekEnd = now.add(const Duration(days: 7));
    return dueDate!.isAfter(now) && dueDate!.isBefore(weekEnd);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'dueDate': dueDate?.toIso8601String(),
        'priority': priority.name,
        'category': category.name,
        'isDone': isDone,
        'tags': tags,
        'emailSender': emailSender,
        'emailSubject': emailSubject,
      };
}
