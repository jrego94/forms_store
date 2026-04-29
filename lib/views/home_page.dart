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
  final HomeController _homeController = HomeController();
  final WeeklyReportController _weeklyReportController =
      WeeklyReportController();

  bool _isLoading = true;
  String? _errorMessage;
  HomePageData? _data;

  @override
  void initState() {
    super.initState();
    _loadHomeData();
  }

  Future<void> _loadHomeData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final submissions = await _homeController.loadSubmissions();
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
        _data = HomePageData(
          submissions: submissions,
          currentWeekReport: currentWeekReport,
          lastClosedWeekReport: lastClosedWeekReport,
          currentWeekSubmissions: currentWeekSubmissions,
          lastClosedWeekSubmissions: lastClosedWeekSubmissions,
        );
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Ocorreu um erro ao carregar os dados.';
        _isLoading = false;
      });
    }
  }

  Future<void> _navigateAndReload(Future<dynamic> navigation) async {
    final result = await navigation;
    if (result == true) {
      await _loadHomeData();
    }
  }

  Future<void> _openSettings({bool cameFromStartForm = false}) async {
    await _navigateAndReload(
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SettingsPage(cameFromStartForm: cameFromStartForm),
        ),
      ),
    );
  }

  Future<void> _startForm() async {
    final canStart = await _homeController.canStartForm();

    if (!canStart) {
      if (!mounted) return;

      final shouldOpenSettings = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Emails não definidos'),
          content: const Text(
            'Tens de definir os emails antes de iniciar o formulário.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Ir para definições'),
            ),
          ],
        ),
      );

      if (shouldOpenSettings == true) {
        await _openSettings(cameFromStartForm: true);
      }
      return;
    }

    await _navigateAndReload(
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const FormPage()),
      ),
    );
  }

  Future<void> _openWeeklyPreview(WeeklyReportModel report) async {
    await _navigateAndReload(
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => WeeklyReportPreviewPage(report: report),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadHomeData,
                icon: const Icon(Icons.refresh),
                label: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      );
    }

    final data = _data;
    if (data == null) {
      return const Center(
        child: Text('Sem dados disponíveis'),
      );
    }
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: _loadHomeData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _HomeHeaderCard(
            submissionsCount: data.submissions.length,
            onStartForm: _startForm,
          ),
          const SizedBox(height: 24),
          if (data.currentWeekReport != null) ...[
            const _SectionTitle('Resumo da semana atual'),
            const SizedBox(height: 12),
            _WeekSummaryCard(
              report: data.currentWeekReport!,
              submissions: data.currentWeekSubmissions,
              isCurrentWeek: true,
              weeklyReportController: _weeklyReportController,
              onTap: () => _openWeeklyPreview(data.currentWeekReport!),
            ),
            const SizedBox(height: 24),
          ],
          if (data.lastClosedWeekReport != null) ...[
            const _SectionTitle('Resumo da semana anterior'),
            const SizedBox(height: 12),
            _WeekSummaryCard(
              report: data.lastClosedWeekReport!,
              submissions: data.lastClosedWeekSubmissions,
              isCurrentWeek: false,
              weeklyReportController: _weeklyReportController,
              onTap: () => _openWeeklyPreview(data.lastClosedWeekReport!),
            ),
            const SizedBox(height: 24),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const _SectionTitle('Formulários realizados'),
              Text(
                '${data.submissions.length}',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (data.submissions.isEmpty)
            const _EmptyStateCard(
              message: 'Ainda não existem formulários realizados.',
            )
          else
            ...data.submissions.map(
              (submission) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _SubmissionCard(
                  submission: submission,
                  homeController: _homeController,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            SubmissionDetailPage(submission: submission),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SafeArea(child: _buildBody()),
    );
  }
}

class HomePageData {
  final List<FormSubmissionModel> submissions;
  final WeeklyReportModel? currentWeekReport;
  final WeeklyReportModel? lastClosedWeekReport;
  final List<FormSubmissionModel> currentWeekSubmissions;
  final List<FormSubmissionModel> lastClosedWeekSubmissions;

  const HomePageData({
    required this.submissions,
    required this.currentWeekReport,
    required this.lastClosedWeekReport,
    required this.currentWeekSubmissions,
    required this.lastClosedWeekSubmissions,
  });
}

class _HomeHeaderCard extends StatelessWidget {
  final int submissionsCount;
  final VoidCallback onStartForm;

  const _HomeHeaderCard({
    required this.submissionsCount,
    required this.onStartForm,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bem-vindo',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tens $submissionsCount formulário(s) registado(s).',
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onStartForm,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Iniciar formulário'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
    );
  }
}

class _WeekSummaryCard extends StatelessWidget {
  final WeeklyReportModel report;
  final List<FormSubmissionModel> submissions;
  final bool isCurrentWeek;
  final WeeklyReportController weeklyReportController;
  final VoidCallback onTap;

  const _WeekSummaryCard({
    required this.report,
    required this.submissions,
    required this.isCurrentWeek,
    required this.weeklyReportController,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final displayEnd = report.endDate.subtract(const Duration(days: 1));
    final overallOk = weeklyReportController.isWeeklyOverallOk(submissions);
    final issuesCount = weeklyReportController.countIssues(submissions);

    final effectiveStatus =
        isCurrentWeek ? WeeklyReportStatus.inProgress : report.status;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    child: Icon(Icons.calendar_month),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${weeklyReportController.formatDate(report.startDate)} a '
                      '${weeklyReportController.formatDate(displayEnd)}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _InfoChip(
                    icon: Icons.description_outlined,
                    label: '${submissions.length} formulários',
                  ),
                  _InfoChip(
                    icon: overallOk
                        ? Icons.check_circle_outline
                        : Icons.warning_amber_rounded,
                    label: overallOk ? 'Overall OK' : 'Com problemas',
                  ),
                  _InfoChip(
                    icon: Icons.report_problem_outlined,
                    label: '$issuesCount problema(s)',
                  ),
                  _InfoChip(
                    icon: Icons.info_outline,
                    label:
                        weeklyReportController.getStatusText(effectiveStatus),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubmissionCard extends StatelessWidget {
  final FormSubmissionModel submission;
  final HomeController homeController;
  final VoidCallback onTap;

  const _SubmissionCard({
    required this.submission,
    required this.homeController,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isOk = submission.overallOk;
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        leading: CircleAvatar(
          backgroundColor: isOk
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.errorContainer,
          child: Icon(
            isOk ? Icons.check : Icons.priority_high,
            color: isOk ? theme.colorScheme.primary : theme.colorScheme.error,
          ),
        ),
        title: Text(
          homeController.formatDateTime(submission.submittedAt),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            isOk
                ? 'Tudo OK'
                : '${submission.issues.length} problema(s) identificado(s)',
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  final String message;

  const _EmptyStateCard({
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.inbox_outlined, size: 40),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      visualDensity: VisualDensity.compact,
    );
  }
}
