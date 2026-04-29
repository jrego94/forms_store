import 'package:workmanager/workmanager.dart';

class BackgroundTaskService {
  static const String weeklySummaryCheckTask =
      'weekly_summary_daily_check_task';

  Future<void> initialize(void Function() callbackDispatcher) async {
    await Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: false,
    );
  }

  Future<void> registerDailyWeeklySummaryCheck() async {
    await Workmanager().registerPeriodicTask(
      'weekly-summary-daily-check',
      weeklySummaryCheckTask,
      frequency: const Duration(days: 1),
      initialDelay: const Duration(hours: 1),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
    );
  }
}
