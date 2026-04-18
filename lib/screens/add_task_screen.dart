// lib/screens/add_task_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../config/theme.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../services/purchase_service.dart';
import 'paywall_screen.dart';

class AddTaskScreen extends StatefulWidget {
  final Task? existing;
  const AddTaskScreen({super.key, this.existing});

  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends State<AddTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _emailSender;
  late final TextEditingController _emailSubject;

  DateTime? _dueDate;
  Priority _priority = Priority.medium;
  TaskCategory _category = TaskCategory.office;

  @override
  void initState() {
    super.initState();
    final t = widget.existing;
    _title = TextEditingController(text: t?.title ?? '');
    _description = TextEditingController(text: t?.description ?? '');
    _emailSender = TextEditingController(text: t?.emailSender ?? '');
    _emailSubject = TextEditingController(text: t?.emailSubject ?? '');
    _dueDate = t?.dueDate;
    _priority = t?.priority ?? Priority.medium;
    _category = t?.category ?? TaskCategory.office;
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit task' : 'New task'),
        actions: [
          TextButton(onPressed: _save, child: const Text('Save')),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title *'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Title required' : null,
              autofocus: !isEdit,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _description,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                alignLabelWithHint: true,
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),

            // Category
            const Text('Category', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: TaskCategory.values
                  .map((c) => ChoiceChip(
                        label: Text(_categoryLabel(c)),
                        selected: _category == c,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: _category == c ? Colors.white : null,
                        ),
                        onSelected: (_) => setState(() => _category = c),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 16),

            // Priority
            const Text('Priority', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: Priority.values
                  .map((p) => ChoiceChip(
                        label: Text(p.name.toUpperCase()),
                        selected: _priority == p,
                        selectedColor: _priorityColor(p),
                        labelStyle: TextStyle(
                          color: _priority == p ? Colors.white : null,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => setState(() => _priority = p),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 16),

            // Due date
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.black.withOpacity(0.08)),
              ),
              leading: const Icon(Icons.event),
              title: Text(_dueDate == null
                  ? 'No due date'
                  : DateFormat('EEE, MMM d • h:mm a').format(_dueDate!)),
              trailing: _dueDate != null
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() => _dueDate = null),
                    )
                  : const Icon(Icons.chevron_right),
              onTap: _pickDate,
            ),

            if (_category == TaskCategory.email) ...[
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailSender,
                decoration: const InputDecoration(labelText: 'From (sender)'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailSubject,
                decoration: const InputDecoration(labelText: 'Subject'),
              ),
            ],

            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _save,
              icon: Icon(isEdit ? Icons.check : Icons.add),
              label: Text(isEdit ? 'Save changes' : 'Add task'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now.add(const Duration(days: 365 * 3)),
    );
    if (date == null) return;

    if (!mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime:
          TimeOfDay.fromDateTime(_dueDate ?? now.add(const Duration(hours: 1))),
    );
    setState(() {
      _dueDate = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? 9,
        time?.minute ?? 0,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final tp = context.read<TaskProvider>();
    final purchases = context.read<PurchaseService>();

    // Free-tier limit
    if (widget.existing == null &&
        !purchases.isPro &&
        tp.all.length >= AppConfig.freeTaskLimit) {
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => const PaywallScreen()));
      return;
    }

    if (widget.existing != null) {
      final t = widget.existing!;
      t.title = _title.text.trim();
      t.description = _description.text.trim().isEmpty
          ? null
          : _description.text.trim();
      t.dueDate = _dueDate;
      t.priority = _priority;
      t.category = _category;
      t.emailSender = _emailSender.text.trim().isEmpty
          ? null
          : _emailSender.text.trim();
      t.emailSubject = _emailSubject.text.trim().isEmpty
          ? null
          : _emailSubject.text.trim();
      await tp.update(t);
    } else {
      await tp.add(Task(
        title: _title.text.trim(),
        description: _description.text.trim().isEmpty
            ? null
            : _description.text.trim(),
        dueDate: _dueDate,
        priority: _priority,
        category: _category,
        emailSender: _emailSender.text.trim().isEmpty
            ? null
            : _emailSender.text.trim(),
        emailSubject: _emailSubject.text.trim().isEmpty
            ? null
            : _emailSubject.text.trim(),
      ));
    }
    if (mounted) Navigator.pop(context);
  }

  String _categoryLabel(TaskCategory c) => switch (c) {
        TaskCategory.office => '🏢 Office',
        TaskCategory.personal => '👤 Personal',
        TaskCategory.email => '✉ Email',
        TaskCategory.meeting => '📅 Meeting',
        TaskCategory.other => 'Other',
      };

  Color _priorityColor(Priority p) => switch (p) {
        Priority.high => AppColors.pHigh,
        Priority.medium => AppColors.pMed,
        Priority.low => AppColors.pLow,
      };

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _emailSender.dispose();
    _emailSubject.dispose();
    super.dispose();
  }
}
