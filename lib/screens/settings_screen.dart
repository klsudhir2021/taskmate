// lib/screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../config/theme.dart';
import '../providers/settings_provider.dart';
import '../services/purchase_service.dart';
import 'paywall_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final purchases = context.watch<PurchaseService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          // Pro banner
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: purchases.isPro
                    ? [AppColors.success, const Color(0xFF15803D)]
                    : [AppColors.primary, AppColors.primaryDark],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(
                  purchases.isPro ? Icons.workspace_premium : Icons.rocket_launch,
                  color: Colors.white,
                  size: 32,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        purchases.isPro ? 'TaskMate Pro' : 'Upgrade to Pro',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700),
                      ),
                      Text(
                        purchases.isPro
                            ? 'Thanks for supporting TaskMate ❤'
                            : 'Unlimited tasks, unlimited AI queries',
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.85),
                            fontSize: 13),
                      ),
                    ],
                  ),
                ),
                if (!purchases.isPro)
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PaywallScreen()),
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                    ),
                    child: const Text('Upgrade'),
                  ),
              ],
            ),
          ),

          // Daily quota
          if (!purchases.isPro)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Today\'s usage',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: settings.aiQueriesUsedToday /
                            AppConfig.freeAiQueriesPerDay,
                        backgroundColor: Colors.black.withOpacity(0.05),
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${settings.aiQueriesUsedToday} / ${AppConfig.freeAiQueriesPerDay} AI queries used',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.subtleLight),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          const SizedBox(height: 16),
          _section('Appearance'),
          ListTile(
            title: const Text('Theme'),
            trailing: DropdownButton<ThemeMode>(
              value: settings.themeMode,
              onChanged: (v) =>
                  v == null ? null : settings.setThemeMode(v),
              items: const [
                DropdownMenuItem(
                    value: ThemeMode.system, child: Text('System')),
                DropdownMenuItem(value: ThemeMode.light, child: Text('Light')),
                DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark')),
              ],
            ),
          ),

          _section('AI Provider'),
          ListTile(
            leading: const Icon(Icons.bolt),
            title: const Text('Current provider'),
            subtitle: Text(AppConfig.aiProvider.toUpperCase()),
            trailing: const Icon(Icons.info_outline),
            onTap: () => showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('Switching AI providers'),
                content: const Text(
                  'TaskMate ships with two providers:\n\n'
                  '• Groq — free, fast, good for development.\n'
                  '• Anthropic Claude — higher quality, billed.\n\n'
                  'Edit lib/config/app_config.dart and set aiProvider to '
                  '"anthropic" once you have an API key. The rest of the '
                  'app needs no changes.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Got it'),
                  ),
                ],
              ),
            ),
          ),

          _section('Account'),
          ListTile(
            leading: const Icon(Icons.restore),
            title: const Text('Restore purchases'),
            onTap: () async {
              await purchases.restore();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Restore requested')),
                );
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy policy'),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Terms of service'),
            onTap: () {},
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              'TaskMate v1.0.0',
              style: TextStyle(color: AppColors.subtleLight, fontSize: 12),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
        child: Text(
          title.toUpperCase(),
          style: TextStyle(
            color: AppColors.subtleLight,
            fontWeight: FontWeight.w700,
            fontSize: 11,
            letterSpacing: 1.2,
          ),
        ),
      );
}
