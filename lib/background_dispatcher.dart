import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';
import 'controllers/email_sender_controller.dart';
import 'controllers/weekly_report_controller.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();

    final emailSenderController = EmailSenderController();
    await emailSenderController.initializeGoogle(
      serverClientId:
          '254168240428-a5dja7quc41raqg67p9ci9jjgk97ka03.apps.googleusercontent.com',
    );

    final weeklyReportController = WeeklyReportController();

    switch (task) {
      case 'weekly_summary_daily_check_task':
        await weeklyReportController
            .trySendLastClosedWeeklyReportAutomatically();
        break;
    }

    return Future.value(true);
  });
}
