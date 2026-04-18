// lib/screens/all_tasks_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../widgets/task_tile.dart';

class AllTasksScreen extends StatefulWidget {
  const AllTasksScreen({super.key});

  @override
  State<AllTasksScreen> createState() => _AllTasksScreenState();
}

class _AllTasksScreenState extends State<AllTasksScreen> {
  String _filter = 'open'; // open | all | done | office | personal | email

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('All tasks'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (v) async {
              if (v == 'clear_done') {
                await context.read<TaskProvider>().clearCompleted();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Cleared completed tasks')),
                  );
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                  value: 'clear_done', child: Text('Clear completed')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _chip('Open', 'open'),
                _chip('All', 'all'),
                _chip('Done', 'done'),
                _chip('Office', 'office'),
                _chip('Personal', 'personal'),
                _chip('Email', 'email'),
                _chip('Meetings', 'meeting'),
              ],
            ),
          ),
          Expanded(
            child: Consumer<TaskProvider>(
              builder: (_, tp, __) {
                final list = _apply(tp);
                if (list.isEmpty) {
                  return Center(
                    child: Text('No tasks here yet.',
                        style: TextStyle(color: AppColors.subtleLight)),
                  );
                }
                return ListView.builder(
                  itemCount: list.length,
                  padding: const EdgeInsets.only(bottom: 100),
                  itemBuilder: (_, i) => TaskTile(task: list[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, String value) {
    final selected = _filter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _filter = value),
        selectedColor: AppColors.primary,
        labelStyle: TextStyle(
          color: selected ? Colors.white : null,
          fontWeight: FontWeight.w500,
        ),
        side: BorderSide(color: Colors.black.withOpacity(0.08)),
      ),
    );
  }

  List<Task> _apply(TaskProvider tp) {
    switch (_filter) {
      case 'all':
        return tp.all;
      case 'done':
        return tp.done;
      case 'office':
        return tp.byCategory(TaskCategory.office);
      case 'personal':
        return tp.byCategory(TaskCategory.personal);
      case 'email':
        return tp.byCategory(TaskCategory.email);
      case 'meeting':
        return tp.byCategory(TaskCategory.meeting);
      case 'open':
      default:
        return tp.open;
    }
  }
}
