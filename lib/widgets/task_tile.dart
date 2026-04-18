// lib/widgets/task_tile.dart
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../screens/add_task_screen.dart';

class TaskTile extends StatelessWidget {
  final Task task;
  const TaskTile({super.key, required this.task});

  @override
  Widget build(BuildContext context) {
    final tp = context.read<TaskProvider>();
    final overdue = task.isOverdue;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Slidable(
        key: ValueKey(task.id),
        endActionPane: ActionPane(
          motion: const DrawerMotion(),
          extentRatio: 0.5,
          children: [
            SlidableAction(
              onPressed: (_) => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AddTaskScreen(existing: task),
                ),
              ),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: Icons.edit_outlined,
              label: 'Edit',
              borderRadius:
                  const BorderRadius.horizontal(left: Radius.circular(12)),
            ),
            SlidableAction(
              onPressed: (_) async {
                await tp.delete(task);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Deleted "${task.title}"')),
                  );
                }
              },
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
              icon: Icons.delete_outline,
              label: 'Delete',
              borderRadius:
                  const BorderRadius.horizontal(right: Radius.circular(12)),
            ),
          ],
        ),
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: overdue
                  ? AppColors.danger.withOpacity(0.4)
                  : Colors.black.withOpacity(0.05),
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AddTaskScreen(existing: task),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Priority strip
                    Container(
                      width: 4,
                      height: 44,
                      margin: const EdgeInsets.only(right: 12, top: 2),
                      decoration: BoxDecoration(
                        color: _priorityColor(task.priority),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),

                    // Checkbox
                    GestureDetector(
                      onTap: () => tp.toggleDone(task),
                      child: Container(
                        width: 22,
                        height: 22,
                        margin: const EdgeInsets.only(top: 2, right: 12),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: task.isDone
                              ? AppColors.success
                              : Colors.transparent,
                          border: Border.all(
                            color: task.isDone
                                ? AppColors.success
                                : AppColors.subtleLight,
                            width: 2,
                          ),
                        ),
                        child: task.isDone
                            ? const Icon(Icons.check,
                                color: Colors.white, size: 14)
                            : null,
                      ),
                    ),

                    // Body
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task.title,
                            style: GoogleFonts.inter(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              decoration: task.isDone
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: task.isDone
                                  ? AppColors.subtleLight
                                  : null,
                            ),
                          ),
                          if (task.description != null &&
                              task.description!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              task.description!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.subtleLight,
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _chip(_categoryLabel(task.category),
                                  AppColors.subtleLight.withOpacity(0.15)),
                              if (task.dueDate != null)
                                _chip(
                                  _formatDue(task.dueDate!),
                                  overdue
                                      ? AppColors.danger.withOpacity(0.15)
                                      : AppColors.primary.withOpacity(0.10),
                                  textColor: overdue
                                      ? AppColors.danger
                                      : AppColors.primary,
                                  icon: overdue
                                      ? Icons.warning_amber_rounded
                                      : Icons.schedule,
                                ),
                              if (task.reminderSet)
                                Icon(Icons.notifications_active,
                                    size: 12,
                                    color: AppColors.subtleLight),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _chip(String text, Color bg, {Color? textColor, IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: textColor ?? AppColors.subtleLight),
            const SizedBox(width: 3),
          ],
          Text(text,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: textColor ?? AppColors.subtleLight,
              )),
        ],
      ),
    );
  }

  String _categoryLabel(TaskCategory c) => switch (c) {
        TaskCategory.office => '🏢 Office',
        TaskCategory.personal => '👤 Personal',
        TaskCategory.email => '✉ Email',
        TaskCategory.meeting => '📅 Meeting',
        TaskCategory.other => 'Other',
      };

  String _formatDue(DateTime due) {
    final now = DateTime.now();
    final diff = due.difference(now);
    if (diff.isNegative) {
      final ago = now.difference(due);
      if (ago.inDays > 0) return 'Overdue ${ago.inDays}d';
      if (ago.inHours > 0) return 'Overdue ${ago.inHours}h';
      return 'Overdue';
    }
    if (due.day == now.day && due.month == now.month && due.year == now.year) {
      return 'Today ${DateFormat('h:mm a').format(due)}';
    }
    final tomorrow = now.add(const Duration(days: 1));
    if (due.day == tomorrow.day &&
        due.month == tomorrow.month &&
        due.year == tomorrow.year) {
      return 'Tomorrow ${DateFormat('h:mm a').format(due)}';
    }
    if (diff.inDays < 7) {
      return DateFormat('EEE • h:mm a').format(due);
    }
    return DateFormat('MMM d').format(due);
  }

  Color _priorityColor(Priority p) => switch (p) {
        Priority.high => AppColors.pHigh,
        Priority.medium => AppColors.pMed,
        Priority.low => AppColors.pLow,
      };
}
