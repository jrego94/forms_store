import 'package:flutter/material.dart';
import '../controllers/weekly_report_controller.dart';
import '../models/form_submission_model.dart';
import '../models/weekly_report_model.dart';

class WeeklyReportPreviewPage extends StatefulWidget {
  final WeeklyReportModel report;

  const WeeklyReportPreviewPage({
    super.key,
    required this.report,
  });

  @override
  State<WeeklyReportPreviewPage> createState() =>
      _WeeklyReportPreviewPageState();
}

class _WeeklyReportPreviewPageState extends State<WeeklyReportPreviewPage> {
  final WeeklyReportController _controller = WeeklyReportController();

  bool _isLoading = true;
  bool _isOpeningEmail = false;
  List<FormSubmissionModel> _submissions = [];

  @override
  void initState() {
    super.initState();
    _loadPreview();
  }

  Future<void> _loadPreview() async {
    try {
      final submissions = await _controller.getSubmissionsForWeek(
        startDate: widget.report.startDate,
        endDate: widget.report.endDate,
      );

      if (!mounted) return;

      setState(() {
        _submissions = submissions;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao carregar pré-visualização: $e'),
        ),
      );
    }
  }

  Future<void> _openEmail() async {
    setState(() {
      _isOpeningEmail = true;
    });

    try {
      await _controller.sendOrOpenWeeklyEmail(widget.report);

      if (widget.report.status != WeeklyReportStatus.inProgress) {
        await _controller.markWeeklyReportAsPrepared(widget.report);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Resumo preparado na aplicação de email.'),
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao abrir email: $e')),
      );
    } finally {
      if (!mounted) return;

      setState(() {
        _isOpeningEmail = false;
      });
    }
  }

  bool get _isWeeklyOverallOk => _controller.isWeeklyOverallOk(_submissions);

  int get _totalIssues =>
      _submissions.fold(0, (sum, item) => sum + item.issues.length);

  int get _okSubmissions =>
      _submissions.where((submission) => submission.overallOk).length;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayEnd = widget.report.endDate.subtract(const Duration(days: 1));
    final reportStatusStyle = _WeeklySemanticStyles.reportStatus(
      context,
      widget.report.status,
    );
    final overallStyle = _WeeklySemanticStyles.overall(
      context,
      _isWeeklyOverallOk,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pré-visualização semanal'),
        centerTitle: true,
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: SizedBox(
          height: 52,
          child: FilledButton.icon(
            onPressed: _isLoading || _isOpeningEmail ? null : _openEmail,
            icon: _isOpeningEmail
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.email_outlined),
            label: Text(
              _isOpeningEmail
                  ? 'A abrir email...'
                  : 'Enviar email com este resumo',
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                  sliver: SliverToBoxAdapter(
                    child: _PageHeader(
                      title: 'Resumo semanal',
                      subtitle:
                          '${_controller.formatDate(widget.report.startDate)} a ${_controller.formatDate(displayEnd)}',
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  sliver: SliverToBoxAdapter(
                    child: _OverviewCard(
                      period:
                          '${_controller.formatDate(widget.report.startDate)} a ${_controller.formatDate(displayEnd)}',
                      statusText:
                          _controller.getStatusText(widget.report.status),
                      statusStyle: reportStatusStyle,
                      overallText:
                          _isWeeklyOverallOk ? 'Tudo OK' : 'Com falhas',
                      overallStyle: overallStyle,
                      totalForms: _submissions.length,
                      okForms: _okSubmissions,
                      totalIssues: _totalIssues,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      'Conteúdo do resumo',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                if (_submissions.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    sliver: SliverToBoxAdapter(
                      child: _EmptyStateCard(
                        icon: Icons.inbox_outlined,
                        title: 'Sem submissões',
                        message: 'Não existem formulários nesta semana.',
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    sliver: SliverList.separated(
                      itemCount: _submissions.length,
                      itemBuilder: (context, index) {
                        final submission = _submissions[index];

                        return _TimelineSubmissionCard(
                          submission: submission,
                          formattedDate: _controller
                              .formatDateTime(submission.submittedAt),
                          isFirst: index == 0,
                          isLast: index == _submissions.length - 1,
                        );
                      },
                      separatorBuilder: (_, __) => const SizedBox(height: 2),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _PageHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _PageHeader({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _OverviewCard extends StatelessWidget {
  final String period;
  final String statusText;
  final _SemanticStyle statusStyle;
  final String overallText;
  final _SemanticStyle overallStyle;
  final int totalForms;
  final int okForms;
  final int totalIssues;

  const _OverviewCard({
    required this.period,
    required this.statusText,
    required this.statusStyle,
    required this.overallText,
    required this.overallStyle,
    required this.totalForms,
    required this.okForms,
    required this.totalIssues,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Informação geral',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 18),
            _InfoTile(
              icon: Icons.calendar_today_outlined,
              title: 'Período',
              value: period,
              iconColor: theme.colorScheme.primary,
              backgroundColor: theme.colorScheme.surfaceContainerHigh,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _InfoTile(
                    icon: statusStyle.icon,
                    title: 'Estado',
                    value: statusText,
                    iconColor: statusStyle.foreground,
                    backgroundColor: statusStyle.background,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _InfoTile(
                    icon: overallStyle.icon,
                    title: 'Overall',
                    value: overallText,
                    iconColor: overallStyle.foreground,
                    backgroundColor: overallStyle.background,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.assignment_outlined,
                    label: 'Submissões',
                    value: totalForms.toString(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.check_circle_outline,
                    label: 'Sem falhas',
                    value: okForms.toString(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.warning_amber_rounded,
                    label: 'Problemas',
                    value: totalIssues.toString(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color iconColor;
  final Color backgroundColor;

  const _InfoTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.iconColor,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: iconColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(height: 8),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineSubmissionCard extends StatelessWidget {
  final FormSubmissionModel submission;
  final String formattedDate;
  final bool isFirst;
  final bool isLast;

  const _TimelineSubmissionCard({
    required this.submission,
    required this.formattedDate,
    required this.isFirst,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style =
        _WeeklySemanticStyles.submission(context, submission.overallOk);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TimelineMarker(
          color: style.foreground,
          backgroundColor: style.background,
          icon: style.icon,
          isFirst: isFirst,
          isLast: isLast,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: BorderSide(
                  color: theme.colorScheme.outlineVariant,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _StatusIconBadge(
                          icon: style.icon,
                          foregroundColor: style.foreground,
                          backgroundColor: style.background,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                formattedDate,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                submission.overallOk
                                    ? 'Submissão sem problemas identificados.'
                                    : '${submission.issues.length} problema(s) identificado(s).',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (!submission.overallOk) ...[
                      const SizedBox(height: 16),
                      const Divider(height: 1),
                      const SizedBox(height: 14),
                      Column(
                        children: submission.issues
                            .map(
                              (issue) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _IssueTile(issue: issue),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TimelineMarker extends StatelessWidget {
  final Color color;
  final Color backgroundColor;
  final IconData icon;
  final bool isFirst;
  final bool isLast;

  const _TimelineMarker({
    required this.color,
    required this.backgroundColor,
    required this.icon,
    required this.isFirst,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final lineColor = Theme.of(context).colorScheme.outlineVariant;

    return SizedBox(
      width: 32,
      child: Column(
        children: [
          Container(
            width: 2,
            height: isFirst ? 8 : 18,
            color: isFirst ? Colors.transparent : lineColor,
          ),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: backgroundColor,
              shape: BoxShape.circle,
              border: Border.all(color: color.withOpacity(0.25)),
            ),
            child: Icon(
              icon,
              size: 18,
              color: color,
            ),
          ),
          Container(
            width: 2,
            height: isLast ? 8 : 90,
            color: isLast ? Colors.transparent : lineColor,
          ),
        ],
      ),
    );
  }
}

class _StatusIconBadge extends StatelessWidget {
  final IconData icon;
  final Color foregroundColor;
  final Color backgroundColor;

  const _StatusIconBadge({
    required this.icon,
    required this.foregroundColor,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        icon,
        size: 22,
        color: foregroundColor,
      ),
    );
  }
}

class _IssueTile extends StatelessWidget {
  final dynamic issue;

  const _IssueTile({
    required this.issue,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${issue.sectionTitle} • ${issue.questionTitle}',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            issue.description,
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _EmptyStateCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              icon,
              size: 42,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SemanticStyle {
  final Color foreground;
  final Color background;
  final IconData icon;

  const _SemanticStyle({
    required this.foreground,
    required this.background,
    required this.icon,
  });
}

class _WeeklySemanticStyles {
  static _SemanticStyle reportStatus(
    BuildContext context,
    WeeklyReportStatus status,
  ) {
    final scheme = Theme.of(context).colorScheme;

    switch (status) {
      case WeeklyReportStatus.pending:
        return _SemanticStyle(
          foreground: Colors.orange.shade700,
          background: Colors.orange.shade50,
          icon: Icons.schedule_outlined,
        );
      case WeeklyReportStatus.inProgress:
        return _SemanticStyle(
          foreground: Colors.blue.shade700,
          background: Colors.blue.shade50,
          icon: Icons.autorenew_rounded,
        );
      case WeeklyReportStatus.prepared:
        return _SemanticStyle(
          foreground: Colors.teal.shade700,
          background: Colors.teal.shade50,
          icon: Icons.drafts_outlined,
        );
      case WeeklyReportStatus.sent:
        return _SemanticStyle(
          foreground: Colors.green.shade700,
          background: Colors.green.shade50,
          icon: Icons.mark_email_read_outlined,
        );
      case WeeklyReportStatus.failed:
        return _SemanticStyle(
          foreground: scheme.error,
          background: scheme.errorContainer,
          icon: Icons.error_outline,
        );
    }
  }

  static _SemanticStyle overall(BuildContext context, bool isOk) {
    final scheme = Theme.of(context).colorScheme;

    if (isOk) {
      return _SemanticStyle(
        foreground: Colors.green.shade700,
        background: Colors.green.shade50,
        icon: Icons.verified_outlined,
      );
    }

    return _SemanticStyle(
      foreground: scheme.error,
      background: scheme.errorContainer,
      icon: Icons.report_problem_outlined,
    );
  }

  static _SemanticStyle submission(BuildContext context, bool isOk) {
    final scheme = Theme.of(context).colorScheme;

    if (isOk) {
      return _SemanticStyle(
        foreground: Colors.green.shade700,
        background: Colors.green.shade50,
        icon: Icons.check_circle_outline,
      );
    }

    return _SemanticStyle(
      foreground: scheme.error,
      background: scheme.errorContainer,
      icon: Icons.error_outline,
    );
  }
}
