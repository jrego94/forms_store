import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/weekly_report_model.dart';

class WeeklyReportStorageService {
  static const String _weeklyReportsKey = 'weekly_reports';

  Future<List<WeeklyReportModel>> getWeeklyReports() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_weeklyReportsKey) ?? [];

    return rawList
        .map((item) => WeeklyReportModel.fromMap(jsonDecode(item)))
        .toList();
  }

  Future<void> saveOrUpdateWeeklyReport(WeeklyReportModel report) async {
    final prefs = await SharedPreferences.getInstance();
    final reports = await getWeeklyReports();

    final index = reports.indexWhere((r) => r.weeklyKey == report.weeklyKey);

    if (index >= 0) {
      reports[index] = report;
    } else {
      reports.add(report);
    }

    final encoded = reports.map((r) => jsonEncode(r.toMap())).toList();
    await prefs.setStringList(_weeklyReportsKey, encoded);
  }

  Future<WeeklyReportModel?> getWeeklyReportByKey(String weeklyKey) async {
    final reports = await getWeeklyReports();

    try {
      return reports.firstWhere((r) => r.weeklyKey == weeklyKey);
    } catch (_) {
      return null;
    }
  }
}
