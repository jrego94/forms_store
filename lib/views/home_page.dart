import 'package:flutter/material.dart';
import '../controllers/home_controller.dart';
import '../controllers/weekly_report_controller.dart';
import '../models/form_submission_model.dart';
import '../models/weekly_report_model.dart';
import 'form_page.dart';
import 'settings_page.dart';
import 'submission_detail_page.dart';
import 'weekly_report_preview_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final HomeController _controller = HomeController();
  final WeeklyReportController _weeklyReportController =
      WeeklyReportController();

  bool _isLoading = true;
  List<FormSubmissionModel> _submissions = [];

  WeeklyReportModel? _currentWeekReport;
  WeeklyReportModel? _lastClosedWeekReport;
  List<FormSubmissionModel> _currentWeekSubmissions = [];
  List<FormSubmissionModel> _lastClosedWeekSubmissions = [];

  @override
  void initState() {
    super.initState();
    _loadHomeData();
  }

  Future<void> _loadHomeData() async {
    final submissions = await _controller.loadSubmissions();
    final currentWeekReport =
        await _weeklyReportController.getCurrentWeekReport();
    final lastClosedWeekReport =
        await _weeklyReportController.getLastClosedWeekReport();

    final currentWeekSubmissions =
        await _weeklyReportController.getSubmissionsForWeek(
      startDate: currentWeekReport.startDate,
      endDate: currentWeekReport.endDate,
    );

    List<FormSubmissionModel> lastClosedWeekSubmissions = [];
    if (lastClosedWeekReport != null) {
      lastClosedWeekSubmissions =
          await _weeklyReportController.getSubmissionsForWeek(
        startDate: lastClosedWeekReport.startDate,
        endDate: lastClosedWeekReport.endDate,
      );
    }

    if (!mounted) return;

    setState(() {
      _submissions = submissions;
      _currentWeekReport = currentWeekReport;
      _lastClosedWeekReport = lastClosedWeekReport;
      _currentWeekSubmissions = currentWeekSubmissions;
      _lastClosedWeekSubmissions = lastClosedWeekSubmissions;
      _isLoading = false;
    });
  }

  Future<void> _openSettings({bool cameFromStartForm = false}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsPage(cameFromStartForm: cameFromStartForm),
      ),
    );

    if (result == true) {
      await _loadHomeData();
    }
  }

  Future<void> _startForm() async {
    final canStart = await _controller.canStartForm();

    if (!canStart) {
      if (!mounted) return;

      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Emails não definidos'),
          content: const Text(
            'Tens de definir os emails antes de iniciar o formulário.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );

      if (!mounted) return;
      await _openSettings(cameFromStartForm: true);
      return;
    }

    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const FormPage()),
    );

    if (result == true) {
      await _loadHomeData();
    }
  }

  Future<void> _openWeeklyPreview(WeeklyReportModel report) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WeeklyReportPreviewPage(report: report),
      ),
    );

    if (result == true) {
      await _loadHomeData();
    }
  }

  Widget _buildWeekCard({
    required String title,
    required WeeklyReportModel report,
    required List<FormSubmissionModel> submissions,
    required bool isCurrentWeek,
  }) {
    final displayEnd = report.endDate.subtract(const Duration(days: 1));
    final overallOk = _weeklyReportController.isWeeklyOverallOk(submissions);
    final issuesCount = _weeklyReportController.countIssues(submissions);

    final effectiveStatus =
        isCurrentWeek ? WeeklyReportStatus.inProgress : report.status;

    final buttonText = isCurrentWeek
        ? 'Pré-visualizar semana atual'
        : report.status == WeeklyReportStatus.prepared
            ? 'Ver resumo preparado'
            : 'Pré-visualizar e partilhar';

    final buttonIcon = isCurrentWeek
        ? Icons.visibility
        : report.status == WeeklyReportStatus.prepared
            ? Icons.drafts
            : Icons.email;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Período: ${_weeklyReportController.formatDate(report.startDate)} '
              'a ${_weeklyReportController.formatDate(displayEnd)}',
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildStatusChip(effectiveStatus),
                _buildOverallChip(overallOk),
              ],
            ),
            const SizedBox(height: 12),
            Text('Formulários: ${submissions.length}'),
            const SizedBox(height: 6),
            Text('Problemas: $issuesCount'),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _openWeeklyPreview(report),
                icon: Icon(buttonIcon),
                label: Text(buttonText),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmissionCard(FormSubmissionModel submission) {
    return Card(
      child: ListTile(
        leading: Icon(
          submission.overallOk ? Icons.check_circle : Icons.error,
        ),
        title: Text(
          _controller.formatDateTime(submission.submittedAt),
        ),
        subtitle: submission.overallOk
            ? const Text('Tudo OK')
            : Text('${submission.issues.length} problema(s) identificado(s)'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SubmissionDetailPage(submission: submission),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _loadHomeData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _startForm,
              child: const Text('Iniciar formulário'),
            ),
          ),
          const SizedBox(height: 20),
          if (_currentWeekReport != null)
            _buildWeekCard(
              title: 'Resumo da semana atual',
              report: _currentWeekReport!,
              submissions: _currentWeekSubmissions,
              isCurrentWeek: true,
            ),
          const SizedBox(height: 20),
          if (_lastClosedWeekReport != null)
            _buildWeekCard(
              title: 'Última semana fechada',
              report: _lastClosedWeekReport!,
              submissions: _lastClosedWeekSubmissions,
              isCurrentWeek: false,
            ),
          if (_lastClosedWeekReport != null) const SizedBox(height: 20),
          const Text(
            'Formulários realizados',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          if (_submissions.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Ainda não existem formulários realizados.'),
              ),
            )
          else
            ..._submissions.map(_buildSubmissionCard),
        ],
      ),
    );
  }

  Widget _buildStatusChip(WeeklyReportStatus status) {
    return Chip(
      label: Text(_weeklyReportController.getStatusText(status)),
    );
  }

  Widget _buildOverallChip(bool overallOk) {
    return Chip(
      label: Text(overallOk ? 'Overall: OK' : 'Overall: NOT OK'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          IconButton(
            onPressed: _openSettings,
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }
}
