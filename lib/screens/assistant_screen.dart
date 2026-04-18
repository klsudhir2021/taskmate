// lib/screens/assistant_screen.dart
//
// Chat interface where the user can:
//   - Ask "What are my office tasks today?" → answered from local data
//   - Say "Remind me to send the Q3 report by Friday 5pm" → adds a task
//   - Say "Draft a polite reply to my manager about pushing the deadline"
//
// All AI calls go through AiService, which can be Groq today / Anthropic later.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../config/app_config.dart';
import '../models/task.dart';
import '../providers/settings_provider.dart';
import '../providers/task_provider.dart';
import '../services/ai_service.dart';
import '../services/purchase_service.dart';
import 'paywall_screen.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final List<_Msg> _messages = [
    _Msg(
      isUser: false,
      text:
          'Hi! Ask me things like:\n• "What are my office tasks today?"\n• "Remind me to send the audit report by Friday 6pm"\n• "Draft a polite reply declining the meeting"',
    ),
  ];
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          const Icon(Icons.auto_awesome, color: AppColors.primary, size: 22),
          const SizedBox(width: 8),
          const Text('Assistant'),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              AppConfig.aiProvider.toUpperCase(),
              style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary),
            ),
          ),
        ]),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (_, i) => _bubble(_messages[i]),
            ),
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(8),
              child: LinearProgressIndicator(minHeight: 2),
            ),
          _composer(),
        ],
      ),
    );
  }

  Widget _bubble(_Msg m) {
    return Align(
      alignment: m.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.8),
        decoration: BoxDecoration(
          color: m.isUser
              ? AppColors.primary
              : Theme.of(context).cardColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(m.isUser ? 16 : 4),
            bottomRight: Radius.circular(m.isUser ? 4 : 16),
          ),
          border: Border.all(color: Colors.black.withOpacity(0.05)),
        ),
        child: Text(
          m.text,
          style: GoogleFonts.inter(
            color: m.isUser ? Colors.white : null,
            height: 1.4,
          ),
        ),
      ),
    );
  }

  Widget _composer() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          border: Border(top: BorderSide(color: Colors.black.withOpacity(0.05))),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                minLines: 1,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Ask or add a task…',
                ),
                onSubmitted: (_) => _send(),
              ),
            ),
            const SizedBox(width: 8),
            FloatingActionButton.small(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              onPressed: _busy ? null : _send,
              child: const Icon(Icons.send, size: 18),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    // Free-tier gating
    final settings = context.read<SettingsProvider>();
    final purchases = context.read<PurchaseService>();
    if (!purchases.isPro &&
        settings.aiQueriesUsedToday >= AppConfig.freeAiQueriesPerDay) {
      _showPaywall();
      return;
    }

    setState(() {
      _messages.add(_Msg(isUser: true, text: text));
      _busy = true;
      _controller.clear();
    });
    _scrollDown();

    try {
      final reply = await _route(text);
      setState(() => _messages.add(_Msg(isUser: false, text: reply)));
      await settings.incrementAiQueries();
    } catch (e) {
      setState(() => _messages
          .add(_Msg(isUser: false, text: '⚠ Something went wrong: $e')));
    } finally {
      setState(() => _busy = false);
      _scrollDown();
    }
  }

  /// Light intent routing — keeps obvious queries on-device
  /// so we don't burn AI quota on data lookups.
  Future<String> _route(String text) async {
    final ai = AiService.instance();
    final tp = context.read<TaskProvider>();
    final lower = text.toLowerCase();

    // 1) Local lookup intents
    if (_matchesAny(lower, [
      'office task',
      'work task',
      'tasks today',
      'tasks for today',
      'what do i have today',
      'what is on my plate today',
      'agenda today',
    ])) {
      final list = lower.contains('office') || lower.contains('work')
          ? tp.officeToday
          : tp.today;
      if (list.isEmpty) return 'You have no tasks scheduled for today. 🎉';
      return _formatList(list, header: 'Here\'s what you have today:');
    }

    if (_matchesAny(lower, ['overdue', 'missed deadline', 'late tasks'])) {
      final list = tp.overdue;
      if (list.isEmpty) return 'Nothing overdue. Nicely done.';
      return _formatList(list, header: '⚠ Overdue:');
    }

    if (_matchesAny(lower, ['email', 'reply', 'respond'])) {
      if (lower.contains('draft') ||
          lower.contains('write') ||
          lower.contains('compose')) {
        // Email drafting flow
        return ai.draftEmailReply(
          emailContext:
              'No specific email context provided yet — write a generic professional template based on user request.',
          userIntent: text,
        );
      }
      final list = tp.pendingEmails;
      if (list.isEmpty) return 'No pending emails to reply to.';
      return _formatList(list, header: 'Emails awaiting your reply:');
    }

    // 2) Add-task intents
    if (_matchesAny(lower, [
      'remind me',
      'add task',
      'add a task',
      'create task',
      'don\'t let me forget',
    ])) {
      final json = await ai.extractTask(text);
      if (json == null) {
        return 'I couldn\'t parse that into a task. Try: "Remind me to file the GST return on April 25 at 5pm."';
      }
      final task = _taskFromJson(json);
      await tp.add(task);
      return '✅ Added: "${task.title}"'
          '${task.dueDate != null ? "\nDue: ${task.dueDate}" : ""}'
          '${task.reminderSet ? "\n🔔 Reminder set 30 min before." : ""}';
    }

    // 3) Summarize intent
    if (_matchesAny(lower, ['summary', 'summarise', 'summarize', 'briefing'])) {
      return ai.summarizeTasks(tp.open);
    }

    // 4) Fallback — give the model a snapshot so it can answer naturally.
    final system = '''
You are TaskMate, a productivity assistant inside the user's task app.
You can refer to their current tasks listed below. Be concise and direct.
If the user wants to add a task, instruct them to phrase it as "Remind me to ..."

USER'S CURRENT STATE:
${tp.contextSnapshot()}
''';
    return ai.chat(text, systemPrompt: system);
  }

  Task _taskFromJson(Map<String, dynamic> j) {
    DateTime? due;
    if (j['due_iso'] is String) {
      try {
        due = DateTime.parse(j['due_iso']);
      } catch (_) {}
    }
    return Task(
      title: (j['title'] as String?)?.trim() ?? 'Untitled task',
      description: j['description'] as String?,
      dueDate: due,
      priority: switch (j['priority']) {
        'high' => Priority.high,
        'low' => Priority.low,
        _ => Priority.medium,
      },
      category: switch (j['category']) {
        'personal' => TaskCategory.personal,
        'email' => TaskCategory.email,
        'meeting' => TaskCategory.meeting,
        'other' => TaskCategory.other,
        _ => TaskCategory.office,
      },
      tags: (j['tags'] as List?)?.cast<String>() ?? [],
    );
  }

  String _formatList(List<Task> list, {required String header}) {
    final buf = StringBuffer('$header\n');
    for (final t in list) {
      final tag = '[${t.priority.name.toUpperCase()}]';
      final due = t.dueDate != null
          ? ' — due ${t.dueDate!.hour.toString().padLeft(2, '0')}:${t.dueDate!.minute.toString().padLeft(2, '0')}'
          : '';
      buf.writeln('• $tag ${t.title}$due');
    }
    return buf.toString().trim();
  }

  bool _matchesAny(String text, List<String> phrases) =>
      phrases.any((p) => text.contains(p));

  void _scrollDown() {
    Future.delayed(const Duration(milliseconds: 80), () {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showPaywall() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PaywallScreen()),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }
}

class _Msg {
  final bool isUser;
  final String text;
  _Msg({required this.isUser, required this.text});
}
