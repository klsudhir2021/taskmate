// lib/main.dart
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import 'config/theme.dart';
import 'config/app_config.dart';
import 'models/task.dart';
import 'providers/settings_provider.dart';
import 'providers/task_provider.dart';
import 'services/notification_service.dart';
import 'services/purchase_service.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Local DB
  await Hive.initFlutter();
  Hive.registerAdapter(PriorityAdapter());
  Hive.registerAdapter(TaskCategoryAdapter());
  Hive.registerAdapter(TaskAdapter());

  // Notifications
  await NotificationService.instance.init();

  // Providers
  final taskProvider = TaskProvider();
  await taskProvider.init();

  final settings = SettingsProvider();
  await settings.init();

  // Purchases (best-effort, don't block startup if it fails on emulator)
  try {
    await PurchaseService.instance.init();
  } catch (_) {}

  runApp(TaskMateApp(
    taskProvider: taskProvider,
    settingsProvider: settings,
  ));
}

class TaskMateApp extends StatelessWidget {
  final TaskProvider taskProvider;
  final SettingsProvider settingsProvider;

  const TaskMateApp({
    super.key,
    required this.taskProvider,
    required this.settingsProvider,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: taskProvider),
        ChangeNotifierProvider.value(value: settingsProvider),
        ChangeNotifierProvider.value(value: PurchaseService.instance),
      ],
      child: Consumer<SettingsProvider>(
        builder: (_, settings, __) => MaterialApp(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          themeMode: settings.themeMode,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          home: const HomeScreen(),
        ),
      ),
    );
  }
}
