// lib/services/ai_service.dart
//
// Provider-agnostic AI service. Today it speaks to Groq (free, fast).
// Tomorrow flip ONE constant in app_config.dart and it speaks to Anthropic.
// The rest of the app never knows the difference.

import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/task.dart';

abstract class AiService {
  Future<String> chat(String userMessage, {String? systemPrompt});

  /// Ask the model to extract a structured task from natural-language input,
  /// e.g. "Remind me to send the Q3 report to Anil by Friday 5pm".
  Future<Map<String, dynamic>?> extractTask(String input);

  /// Draft a reply to an email based on user-provided context.
  Future<String> draftEmailReply({
    required String emailContext,
    required String userIntent,
    String tone = 'professional',
  });

  /// Summarize today's open tasks into a short briefing.
  Future<String> summarizeTasks(List<Task> tasks, {String? focus});

  /// Factory — picks the implementation based on config.
  static AiService instance() {
    switch (AppConfig.aiProvider) {
      case 'anthropic':
        return AnthropicService();
      case 'groq':
      default:
        return GroqService();
    }
  }
}

// ---------------------------------------------------------------------------
//  GROQ implementation (OpenAI-compatible API)
// ---------------------------------------------------------------------------
class GroqService implements AiService {
  @override
  Future<String> chat(String userMessage, {String? systemPrompt}) async {
    if (AppConfig.runtimeGroqApiKey.isEmpty) {
      return _missingKeyMessage('Groq');
    }

    final messages = <Map<String, String>>[
      if (systemPrompt != null) {'role': 'system', 'content': systemPrompt},
      {'role': 'user', 'content': userMessage},
    ];

    final res = await http.post(
      Uri.parse('${AppConfig.groqBaseUrl}/chat/completions'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${AppConfig.runtimeGroqApiKey}',
      },
      body: jsonEncode({
        'model': AppConfig.groqModel,
        'messages': messages,
        'temperature': 0.4,
        'max_tokens': 1024,
      }),
    );

    if (res.statusCode != 200) {
      throw AiException(
          'Groq API error ${res.statusCode}: ${res.body.substring(0, res.body.length.clamp(0, 200))}');
    }

    final data = jsonDecode(res.body);
    return (data['choices'][0]['message']['content'] as String).trim();
  }

  @override
  Future<Map<String, dynamic>?> extractTask(String input) async {
    final systemPrompt = '''
You convert natural language into a structured task. Return ONLY valid JSON, no prose.
Schema:
{
  "title": "short imperative phrase",
  "description": "optional details, or null",
  "due_iso": "ISO 8601 datetime, or null",
  "priority": "low" | "medium" | "high",
  "category": "office" | "personal" | "email" | "meeting" | "other",
  "tags": ["array", "of", "strings"]
}
Infer due date from phrases like "tomorrow", "Friday", "in 2 hours". Use the user's local timezone.
If ambiguous, leave field null. Today is ${_todayIso()}.
''';

    final raw = await chat(input, systemPrompt: systemPrompt);
    return _safeJson(raw);
  }

  @override
  Future<String> draftEmailReply({
    required String emailContext,
    required String userIntent,
    String tone = 'professional',
  }) async {
    final systemPrompt =
        'You draft email replies in a $tone tone. Keep them concise and clear. '
        'Output ONLY the email body — no subject, no salutation explanations.';
    final userMessage = '''
ORIGINAL EMAIL / CONTEXT:
$emailContext

WHAT I WANT TO SAY:
$userIntent

Draft the reply.''';
    return chat(userMessage, systemPrompt: systemPrompt);
  }

  @override
  Future<String> summarizeTasks(List<Task> tasks, {String? focus}) async {
    if (tasks.isEmpty) return 'You have no tasks. Enjoy the calm!';
    final list = tasks.map((t) {
      final due = t.dueDate != null ? ' (due ${t.dueDate})' : '';
      return '- [${t.priority.name.toUpperCase()}] ${t.title}$due';
    }).join('\n');

    final systemPrompt =
        'You are a concise productivity coach. Summarize the user\'s tasks in '
        '3-5 short bullet points, surfacing what matters most today. '
        'Be direct, no filler.';
    final user = focus != null
        ? 'Focus area: $focus\n\nTasks:\n$list'
        : 'Tasks:\n$list';
    return chat(user, systemPrompt: systemPrompt);
  }
}

// ---------------------------------------------------------------------------
//  ANTHROPIC implementation
// ---------------------------------------------------------------------------
class AnthropicService implements AiService {
  Future<String> _call(String userMessage, {String? systemPrompt}) async {
    if (AppConfig.anthropicApiKey.isEmpty) {
      return _missingKeyMessage('Anthropic');
    }

    final body = <String, dynamic>{
      'model': AppConfig.anthropicModel,
      'max_tokens': 1024,
      'messages': [
        {'role': 'user', 'content': userMessage},
      ],
    };
    if (systemPrompt != null) body['system'] = systemPrompt;

    final res = await http.post(
      Uri.parse('${AppConfig.anthropicBaseUrl}/messages'),
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': AppConfig.anthropicApiKey,
        'anthropic-version': AppConfig.anthropicVersion,
      },
      body: jsonEncode(body),
    );

    if (res.statusCode != 200) {
      throw AiException(
          'Anthropic API error ${res.statusCode}: ${res.body.substring(0, res.body.length.clamp(0, 200))}');
    }

    final data = jsonDecode(res.body);
    final content = data['content'] as List;
    return content
        .where((c) => c['type'] == 'text')
        .map((c) => c['text'] as String)
        .join('\n')
        .trim();
  }

  @override
  Future<String> chat(String userMessage, {String? systemPrompt}) =>
      _call(userMessage, systemPrompt: systemPrompt);

  @override
  Future<Map<String, dynamic>?> extractTask(String input) async {
    const systemPrompt = '''
Convert natural language to a structured task. Return ONLY valid JSON.
Schema: {"title": str, "description": str|null, "due_iso": str|null,
"priority": "low"|"medium"|"high", "category": "office"|"personal"|"email"|"meeting"|"other",
"tags": [str]}
''';
    final raw = await _call(input, systemPrompt: systemPrompt);
    return _safeJson(raw);
  }

  @override
  Future<String> draftEmailReply({
    required String emailContext,
    required String userIntent,
    String tone = 'professional',
  }) =>
      _call(
        'CONTEXT:\n$emailContext\n\nINTENT:\n$userIntent\n\nDraft a $tone reply (body only).',
      );

  @override
  Future<String> summarizeTasks(List<Task> tasks, {String? focus}) {
    final list = tasks
        .map((t) =>
            '- [${t.priority.name.toUpperCase()}] ${t.title}${t.dueDate != null ? ' (due ${t.dueDate})' : ''}')
        .join('\n');
    return _call(
      focus != null ? 'Focus: $focus\nTasks:\n$list' : 'Tasks:\n$list',
      systemPrompt:
          'Summarize tasks in 3-5 concise bullets. Surface what matters most today.',
    );
  }
}

// ---------------------------------------------------------------------------
class AiException implements Exception {
  final String message;
  AiException(this.message);
  @override
  String toString() => 'AiException: $message';
}

String _todayIso() => DateTime.now().toIso8601String().split('T').first;

String _missingKeyMessage(String provider) =>
    'No $provider API key configured. Add one in Settings → AI Provider, '
    'or pass it at build time with --dart-define.';

Map<String, dynamic>? _safeJson(String raw) {
  // Models sometimes wrap JSON in ```json fences. Strip them.
  var cleaned = raw.trim();
  if (cleaned.startsWith('```')) {
    cleaned = cleaned.replaceAll(RegExp(r'```(?:json)?'), '').trim();
  }
  // Keep only the first {...} block in case the model added prose.
  final start = cleaned.indexOf('{');
  final end = cleaned.lastIndexOf('}');
  if (start == -1 || end == -1) return null;
  try {
    return jsonDecode(cleaned.substring(start, end + 1)) as Map<String, dynamic>;
  } catch (_) {
    return null;
  }
}
