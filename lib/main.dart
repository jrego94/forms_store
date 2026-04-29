import 'package:flutter/material.dart';
import 'background_dispatcher.dart';
import 'controllers/email_sender_controller.dart';
import 'controllers/weekly_report_controller.dart';
import 'services/background_task_service.dart';
import 'views/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final emailSenderController = EmailSenderController();
  await emailSenderController.initializeGoogle(
    serverClientId:
        '254168240428-a5dja7quc41raqg67p9ci9jjgk97ka03.apps.googleusercontent.com',
  );

  final backgroundTaskService = BackgroundTaskService();
  await backgroundTaskService.initialize(callbackDispatcher);
  await backgroundTaskService.registerDailyWeeklySummaryCheck();

  final weeklyReportController = WeeklyReportController();
  await weeklyReportController.trySendLastClosedWeeklyReportAutomatically();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Checklist MVC',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blue,
      ),
      home: const HomePage(),
    );
  }
}
