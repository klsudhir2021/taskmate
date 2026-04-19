// lib/config/app_config.dart
//
// Central configuration. NEVER hard-code production keys here in a real
// release — load them from secure storage, --dart-define, or a backend.
// Kept here for clarity during development.

class AppConfig {
  // ---------------- AI Provider ----------------
  // Switch between providers without touching the rest of the codebase.
  // 'groq' for development (free tier), 'anthropic' for production.
  static const String aiProvider = 'groq';

  // ---------------- Groq ----------------
  // Get a free key at https://console.groq.com
  // Pass at build time:  flutter run --dart-define=GROQ_API_KEY=gsk_xxx
  static const String groqApiKey = String.fromEnvironment(
    'GROQ_API_KEY',
    defaultValue: '',
  );

  // Runtime override — set by SettingsProvider from SharedPreferences.
  // Takes precedence over the compile-time groqApiKey.
  static String runtimeGroqApiKey = groqApiKey;
  static const String groqBaseUrl = 'https://api.groq.com/openai/v1';
  static const String groqModel = 'llama-3.3-70b-versatile';

  // ---------------- Anthropic (future) ----------------
  // flutter run --dart-define=ANTHROPIC_API_KEY=sk-ant-xxx
  static const String anthropicApiKey = String.fromEnvironment(
    'ANTHROPIC_API_KEY',
    defaultValue: '',
  );
  static const String anthropicBaseUrl = 'https://api.anthropic.com/v1';
  static const String anthropicModel = 'claude-sonnet-4-5-20250929';
  static const String anthropicVersion = '2023-06-01';

  // ---------------- App ----------------
  static const String appName = 'TaskMate';
  static const String appTagline = 'Never miss a deadline';

  // ---------------- In-App Purchases ----------------
  // Product IDs you'll register on Play Console & App Store Connect.
  static const String proMonthlyId = 'taskmate_pro_monthly';
  static const String proYearlyId = 'taskmate_pro_yearly';
  static const String proLifetimeId = 'taskmate_pro_lifetime';

  static const Set<String> proProductIds = {
    proMonthlyId,
    proYearlyId,
    proLifetimeId,
  };

  // ---------------- Free tier limits ----------------
  static const int freeTaskLimit = 25;
  static const int freeAiQueriesPerDay = 10;
  static const int freeEmailDraftsPerDay = 3;
}
