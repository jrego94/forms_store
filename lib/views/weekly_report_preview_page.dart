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
    final submissions = await _controller.getSubmissionsForWeek(
      startDate: widget.report.startDate,
      endDate: widget.report.endDate,
    );

    if (!mounted) return;

    setState(() {
      _submissions = submissions;
      _isLoading = false;
    });
  }

  Future<void> _openEmail() async {
    setState(() {
      _isOpeningEmail = true;
    });

    try {
      await _controller.openWeeklyEmail(widget.report);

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
      if (mounted) {
        setState(() {
          _isOpeningEmail = false;
        });
      }
    }
  }

  Widget _buildSubmissionBlock(FormSubmissionModel submission) {
    if (submission.overallOk) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Text(
          '[${_controller.formatDateTime(submission.submittedAt)}] Tudo OK',
          style: const TextStyle(fontSize: 15),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '[${_controller.formatDateTime(submission.submittedAt)}]',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          ...submission.issues.map(
            (issue) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('- ${issue.sectionTitle} > ${issue.questionTitle}'),
                  const SizedBox(height: 2),
                  Text('  Problema: ${issue.description}'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayEnd = widget.report.endDate.subtract(const Duration(days: 1));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pré-visualização semanal'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Informação geral',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Período: ${_controller.formatDate(widget.report.startDate)} '
                          'a ${_controller.formatDate(displayEnd)}',
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Estado: ${_controller.getStatusText(widget.report.status)}',
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Overall semanal: '
                          '${_controller.isWeeklyOverallOk(_submissions) ? "OK" : "NOT OK"}',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Conteúdo do resumo',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_submissions.isEmpty)
                          const Text('Sem formulários nesta semana.')
                        else
                          ..._submissions.map(_buildSubmissionBlock),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isOpeningEmail ? null : _openEmail,
                    icon: _isOpeningEmail
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.email),
                    label: Text(
                      _isOpeningEmail
                          ? 'A abrir email...'
                          : 'Abrir email com este resumo',
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
