// lib/providers/task_provider.dart
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

import '../models/task.dart';
import '../services/notification_service.dart';

class TaskProvider extends ChangeNotifier {
  static const String _boxName = 'tasks';
  late Box<Task> _box;

  bool _ready = false;
  bool get ready => _ready;

  Future<void> init() async {
    _box = await Hive.openBox<Task>(_boxName);
    _ready = true;
    notifyListeners();
  }

  // ---------------- Read ----------------
  List<Task> get all => _box.values.toList()
    ..sort((a, b) {
      // Open before done; then by due date asc; then created desc.
      if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
      if (a.dueDate != null && b.dueDate != null) {
        return a.dueDate!.compareTo(b.dueDate!);
      }
      if (a.dueDate != null) return -1;
      if (b.dueDate != null) return 1;
      return b.createdAt.compareTo(a.createdAt);
    });

  List<Task> get open => all.where((t) => !t.isDone).toList();
  List<Task> get done => all.where((t) => t.isDone).toList();
  List<Task> get overdue => open.where((t) => t.isOverdue).toList();
  List<Task> get today => open.where((t) => t.isDueToday).toList();
  List<Task> get thisWeek => open.where((t) => t.isDueThisWeek).toList();

  List<Task> byCategory(TaskCategory c) =>
      all.where((t) => t.category == c).toList();

  List<Task> get officeToday =>
      open.where((t) => t.category == TaskCategory.office && t.isDueToday).toList();

  List<Task> get pendingEmails =>
      open.where((t) => t.category == TaskCategory.email).toList();

  // ---------------- Write ----------------
  Future<void> add(Task task) async {
    if (task.dueDate != null) {
      task.notificationId =
          await NotificationService.instance.scheduleReminder(task);
      task.reminderSet = task.notificationId != null;
    }
    await _box.put(task.id, task);
    notifyListeners();
  }

  Future<void> update(Task task) async {
    if (task.notificationId != null) {
      await NotificationService.instance.cancel(task.notificationId!);
    }
    if (!task.isDone && task.dueDate != null) {
      task.notificationId =
          await NotificationService.instance.scheduleReminder(task);
      task.reminderSet = task.notificationId != null;
    }
    await _box.put(task.id, task);
    notifyListeners();
  }

  Future<void> toggleDone(Task task) async {
    task.isDone = !task.isDone;
    task.completedAt = task.isDone ? DateTime.now() : null;
    if (task.isDone && task.notificationId != null) {
      await NotificationService.instance.cancel(task.notificationId!);
    }
    await task.save();
    notifyListeners();
  }

  Future<void> delete(Task task) async {
    if (task.notificationId != null) {
      await NotificationService.instance.cancel(task.notificationId!);
    }
    await _box.delete(task.id);
    notifyListeners();
  }

  Future<void> clearCompleted() async {
    final completedKeys = _box.values.where((t) => t.isDone).map((t) => t.id);
    await _box.deleteAll(completedKeys);
    notifyListeners();
  }

  // ---------------- Stats ----------------
  Map<String, int> get stats => {
        'total': all.length,
        'open': open.length,
        'overdue': overdue.length,
        'today': today.length,
        'done': done.length,
      };

  /// Used by the AI assistant to answer questions like
  /// "What are my office tasks today?".
  String contextSnapshot() {
    final buf = StringBuffer();
    buf.writeln('Open tasks: ${open.length}');
    buf.writeln('Overdue: ${overdue.length}');
    buf.writeln('Due today: ${today.length}');
    buf.writeln();
    for (final t in open.take(30)) {
      final due = t.dueDate?.toIso8601String() ?? 'no deadline';
      buf.writeln(
          '- [${t.category.name}/${t.priority.name}] ${t.title} (due: $due)${t.isDone ? " [DONE]" : ""}');
    }
    return buf.toString();
  }
}
