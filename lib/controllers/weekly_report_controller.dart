import '../models/form_submission_model.dart';
import '../models/settings_model.dart';
import '../models/weekly_report_model.dart';
import '../services/email_launcher_service.dart';
import '../services/local_storage_service.dart';
import '../services/submission_storage_service.dart';
import '../services/weekly_report_storage_service.dart';
import '../controllers/email_sender_controller.dart';
import '../models/email_sender_account_model.dart';

class WeeklyReportController {
  final SubmissionStorageService _submissionStorageService =
      SubmissionStorageService();
  final WeeklyReportStorageService _weeklyReportStorageService =
      WeeklyReportStorageService();
  final LocalStorageService _localStorageService = LocalStorageService();
  final EmailLauncherService _emailLauncherService = EmailLauncherService();
  final EmailSenderController _emailSenderController = EmailSenderController();

  Future<SettingsModel> getSavedEmails() async {
    return _localStorageService.getEmails();
  }

  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  DateTime _currentFridayStart(DateTime now) {
    final today = _dateOnly(now);

    // DateTime weekday: Monday=1 ... Sunday=7
    // Friday = 5
    final daysSinceFriday = (today.weekday - DateTime.friday + 7) % 7;
    return today.subtract(Duration(days: daysSinceFriday));
  }

  String buildWeeklyKey(DateTime startDate, DateTime endDate) {
    final sDay = startDate.day.toString().padLeft(2, '0');
    final sMonth = startDate.month.toString().padLeft(2, '0');
    final sYear = startDate.year.toString();

    final eDay = endDate.day.toString().padLeft(2, '0');
    final eMonth = endDate.month.toString().padLeft(2, '0');
    final eYear = endDate.year.toString();

    return '$sDay/$sMonth/$sYear|$eDay/$eMonth/$eYear';
  }

  ({
    DateTime startDate,
    DateTime endDate,
    String weeklyKey,
  }) getCurrentWeekRange(DateTime now) {
    final startDate = _currentFridayStart(now);
    final endDate = startDate.add(const Duration(days: 7));

    return (
      startDate: startDate,
      endDate: endDate,
      weeklyKey: buildWeeklyKey(startDate, endDate),
    );
  }

  ({
    DateTime startDate,
    DateTime endDate,
    String weeklyKey,
  }) getLastClosedWeekRange(DateTime now) {
    final current = getCurrentWeekRange(now);
    final endDate = current.startDate;
    final startDate = endDate.subtract(const Duration(days: 7));

    return (
      startDate: startDate,
      endDate: endDate,
      weeklyKey: buildWeeklyKey(startDate, endDate),
    );
  }

  bool _isInsideRange(DateTime date, DateTime start, DateTime end) {
    return !date.isBefore(start) && date.isBefore(end);
  }

  Future<List<FormSubmissionModel>> getSubmissionsForWeek({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final all = await _submissionStorageService.getSubmissions();

    final filtered = all.where((submission) {
      return _isInsideRange(submission.submittedAt, startDate, endDate);
    }).toList();

    filtered.sort((a, b) => a.submittedAt.compareTo(b.submittedAt));
    return filtered;
  }

  Future<WeeklyReportModel> getCurrentWeekReport() async {
    final range = getCurrentWeekRange(DateTime.now());

    return WeeklyReportModel(
      weeklyKey: range.weeklyKey,
      startDate: range.startDate,
      endDate: range.endDate,
      status: WeeklyReportStatus.inProgress,
    );
  }

  Future<WeeklyReportModel?> getLastClosedWeekReport() async {
    final range = getLastClosedWeekRange(DateTime.now());

    final submissions = await getSubmissionsForWeek(
      startDate: range.startDate,
      endDate: range.endDate,
    );

    if (submissions.isEmpty) {
      return null;
    }

    final existing = await _weeklyReportStorageService.getWeeklyReportByKey(
      range.weeklyKey,
    );

    if (existing != null) {
      return existing;
    }

    return WeeklyReportModel(
      weeklyKey: range.weeklyKey,
      startDate: range.startDate,
      endDate: range.endDate,
      status: WeeklyReportStatus.pending,
    );
  }

  String formatDate(DateTime dateTime) {
    final day = dateTime.day.toString().padLeft(2, '0');
    final month = dateTime.month.toString().padLeft(2, '0');
    final year = dateTime.year.toString();

    return '$day/$month/$year';
  }

  String formatDateTime(DateTime dateTime) {
    final day = dateTime.day.toString().padLeft(2, '0');
    final month = dateTime.month.toString().padLeft(2, '0');
    final year = dateTime.year.toString();
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');

    return '$day/$month/$year às $hour:$minute';
  }

  String getStatusText(WeeklyReportStatus status) {
    switch (status) {
      case WeeklyReportStatus.inProgress:
        return 'Em curso';
      case WeeklyReportStatus.pending:
        return 'Pendente de envio';
      case WeeklyReportStatus.prepared:
        return 'Preparado';
      case WeeklyReportStatus.sent:
        return 'Enviado';
      case WeeklyReportStatus.failed:
        return 'Falhou';
    }
  }

  bool isWeeklyOverallOk(List<FormSubmissionModel> submissions) {
    if (submissions.isEmpty) return true;
    return submissions.every((s) => s.overallOk);
  }

  int countIssues(List<FormSubmissionModel> submissions) {
    int total = 0;
    for (final submission in submissions) {
      total += submission.issues.length;
    }
    return total;
  }

  String buildWeeklyEmailSubject(WeeklyReportModel report) {
    final displayEnd = report.endDate.subtract(const Duration(days: 1));

    return 'Resumo semanal de formularios - '
        '${formatDate(report.startDate)} a ${formatDate(displayEnd)}';
  }

  String buildWeeklyEmailBody({
    required WeeklyReportModel report,
    required List<FormSubmissionModel> submissions,
  }) {
    final buffer = StringBuffer();
    final displayEnd = report.endDate.subtract(const Duration(days: 1));
    final overallText = isWeeklyOverallOk(submissions) ? 'OK' : 'NOT OK';

    buffer.writeln('Resumo semanal de formulários');
    buffer.writeln(
      'Período: ${formatDate(report.startDate)} a ${formatDate(displayEnd)}',
    );
    buffer.writeln('Overall semanal: $overallText');
    buffer.writeln('');

    for (final submission in submissions) {
      if (submission.overallOk) {
        buffer.writeln('[${formatDateTime(submission.submittedAt)}] Tudo OK');
        buffer.writeln('');
      } else {
        buffer.writeln('[${formatDateTime(submission.submittedAt)}]');

        for (final issue in submission.issues) {
          buffer.writeln('- ${issue.sectionTitle} > ${issue.questionTitle}');
          buffer.writeln('  Problema: ${issue.description}');
        }

        buffer.writeln('');
      }
    }

    return buffer.toString().trim();
  }

  Future<void> sendOrOpenWeeklyEmail(WeeklyReportModel report) async {
    final submissions = await getSubmissionsForWeek(
      startDate: report.startDate,
      endDate: report.endDate,
    );

    final settings = await getSavedEmails();
    final senderAccount = await _emailSenderController.loadSenderAccount();

    final subject = buildWeeklyEmailSubject(report);
    final body = buildWeeklyEmailBody(
      report: report,
      submissions: submissions,
    );

    if (senderAccount.provider == EmailProvider.google &&
        senderAccount.isConnected &&
        senderAccount.mode == 'oauth') {
      await _emailSenderController.sendWithGoogle(
        to: settings.email2,
        subject: subject,
        body: body,
      );
      return;
    }

    await _emailLauncherService.openEmail(
      to: settings.email2,
      subject: subject,
      body: body,
    );
  }

  Future<void> markWeeklyReportAsPrepared(WeeklyReportModel report) async {
    await _weeklyReportStorageService.saveOrUpdateWeeklyReport(
      report.copyWith(status: WeeklyReportStatus.prepared),
    );
  }

  Future<void> markWeeklyReportAsSent(WeeklyReportModel report) async {
    await _weeklyReportStorageService.saveOrUpdateWeeklyReport(
      report.copyWith(
        status: WeeklyReportStatus.sent,
        sentAt: DateTime.now(),
        clearLastError: true,
      ),
    );
  }

  Future<void> markWeeklyReportAsFailed(
    WeeklyReportModel report,
    String error,
  ) async {
    await _weeklyReportStorageService.saveOrUpdateWeeklyReport(
      report.copyWith(
        status: WeeklyReportStatus.failed,
        lastError: error,
        clearSentAt: true,
      ),
    );
  }

  Future<void> markWeeklyReportAsPending(WeeklyReportModel report) async {
    await _weeklyReportStorageService.saveOrUpdateWeeklyReport(
      report.copyWith(
        status: WeeklyReportStatus.pending,
        clearLastError: true,
        clearSentAt: true,
      ),
    );
  }

  Future<bool> trySendLastClosedWeeklyReportAutomatically() async {
    final report = await getLastClosedWeekReport();

    if (report == null) {
      return false;
    }

    if (report.status == WeeklyReportStatus.sent) {
      return false;
    }

    final senderAccount = await _emailSenderController.loadSenderAccount();

    if (senderAccount.provider != EmailProvider.google ||
        !senderAccount.isConnected ||
        senderAccount.mode != 'oauth') {
      return false;
    }

    try {
      await sendOrOpenWeeklyEmail(report);
      await markWeeklyReportAsSent(report);
      return true;
    } catch (e) {
      await markWeeklyReportAsFailed(report, e.toString());
      return false;
    }
  }
}
