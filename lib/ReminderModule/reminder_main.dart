import 'package:flutter/material.dart';
import 'notification_service.dart';
import 'reminderModule.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService().init();
  runApp(const ReminderDriverApp());
}

class ReminderDriverApp extends StatelessWidget {
  const ReminderDriverApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Reminder Module',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E96B2)),
        useMaterial3: true,
      ),
      home: const ReminderModulePage(),
    );
  }
}

