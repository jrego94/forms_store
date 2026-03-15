import 'package:flutter/material.dart';
import '../controllers/submission_detail_controller.dart';
import '../models/form_submission_model.dart';

class SubmissionDetailPage extends StatefulWidget {
  final FormSubmissionModel submission;

  const SubmissionDetailPage({
    super.key,
    required this.submission,
  });

  @override
  State<SubmissionDetailPage> createState() => _SubmissionDetailPageState();
}

class _SubmissionDetailPageState extends State<SubmissionDetailPage> {
  final SubmissionDetailController _controller = SubmissionDetailController();
  bool _isSharing = false;

  Future<void> _shareAgain() async {
    setState(() {
      _isSharing = true;
    });

    try {
      await _controller.resendDailyEmail(widget.submission);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aplicação de email aberta com sucesso.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao abrir email: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSharing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final submission = widget.submission;
    final overallText = _controller.getOverallText(submission);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalhe do formulário'),
      ),
      body: ListView(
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
                    'Data/Hora: ${_controller.formatDateTime(submission.submittedAt)}',
                  ),
                  const SizedBox(height: 8),
                  Text('Overall: $overallText'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (submission.overallOk)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Tudo em conformidade neste formulário.',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Problemas identificados',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...submission.issues.map(
                      (issue) => Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${issue.sectionTitle} > ${issue.questionTitle}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text('Problema: ${issue.description}'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isSharing ? null : _shareAgain,
              icon: _isSharing
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.email),
              label: Text(
                _isSharing
                    ? 'A abrir email...'
                    : 'Partilhar novamente por email',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
