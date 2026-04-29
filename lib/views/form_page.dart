import 'package:flutter/material.dart';
import '../controllers/form_controller.dart';
import '../models/form_item_model.dart';
import '../models/form_model.dart';

class FormPage extends StatefulWidget {
  const FormPage({super.key});

  @override
  State<FormPage> createState() => _FormPageState();
}

class _FormPageState extends State<FormPage> {
  final FormController _controller = FormController();
  final TextEditingController _observationsController = TextEditingController();

  late FormModel _formModel;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _formModel = _controller.buildInitialForm();
  }

  @override
  void dispose() {
    _observationsController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    FocusScope.of(context).unfocus();

    if (_controller.hasUnansweredQuestions(_formModel)) {
      _showMessage('Preenche todas as questões antes de continuar.');
      return;
    }

    if (_controller.hasMissingProblemDescriptions(_formModel)) {
      _showMessage(
        'Descreve os problemas em todos os itens marcados como NOT OK.',
      );
      return;
    }

    _controller.updateObservations(
      form: _formModel,
      observations: _observationsController.text.trim(),
    );

    setState(() {
      _isSubmitting = true;
    });

    try {
      final submission = _controller.buildSubmission(_formModel);
      await _controller.saveSubmission(submission);
      await _controller.sendOrOpenDailyEmail(submission);

      if (!mounted) return;

      _showMessage('Formulário guardado e enviado com sucesso.');
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      _showMessage('Erro ao enviar formulário: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _updateAnswer({
    required FormQuestionModel question,
    required AuditOption option,
  }) {
    setState(() {
      _controller.updateAnswer(
        question: question,
        option: option,
      );
    });
  }

  void _updateProblemDescription({
    required FormQuestionModel question,
    required String description,
  }) {
    _controller.updateProblemDescription(
      question: question,
      description: description,
    );
  }

  int _countQuestionsByOption(AuditOption option) {
    int count = 0;

    for (final section in _formModel.sections) {
      for (final question in section.questions) {
        if (question.selectedOption == option) {
          count++;
        }
      }
    }

    return count;
  }

  int _countAnsweredQuestions() {
    int count = 0;

    for (final section in _formModel.sections) {
      for (final question in section.questions) {
        if (question.selectedOption != null) {
          count++;
        }
      }
    }

    return count;
  }

  int _countTotalQuestions() {
    int count = 0;

    for (final section in _formModel.sections) {
      count += section.questions.length;
    }

    return count;
  }

  double _getAuditScore() {
    int validQuestions = 0;
    int okCount = 0;

    for (final section in _formModel.sections) {
      for (final question in section.questions) {
        final option = question.selectedOption;

        if (option == AuditOption.na) {
          continue; // ignora N/A
        }

        if (option != null) {
          validQuestions++; // só conta perguntas válidas
        }

        if (option == AuditOption.ok) {
          okCount++;
        }
      }
    }

    if (validQuestions == 0) return 0;

    return okCount / validQuestions;
  }

  Color _getScoreColor(BuildContext context) {
    final score = _getAuditScore();
    if (score >= 0.9) return Colors.green;
    if (score >= 0.7) return Colors.orange;
    return Colors.red;
  }

  String _getScoreLabel() {
    final score = _getAuditScore();
    final percentage = (score * 100).round();

    if (percentage >= 90) return '$percentage% • Excelente';
    if (percentage >= 70) return '$percentage% • Atenção';
    return '$percentage% • Crítico';
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              floating: false,
              snap: false,
              expandedHeight: 300,
              collapsedHeight: 90,
              elevation: 0,
              scrolledUnderElevation: 0,
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              surfaceTintColor: Colors.transparent,
              automaticallyImplyLeading: true,
              flexibleSpace: LayoutBuilder(
                builder: (context, constraints) {
                  const minHeight = 90.0;
                  const maxHeight = 300.0;

                  final currentHeight = constraints.biggest.height;
                  final t =
                      ((currentHeight - minHeight) / (maxHeight - minHeight))
                          .clamp(0.0, 1.0);

                  final expandedOpacity = t;
                  final collapsedOpacity = 1 - t;
                  final showExpanded = t > 0.35;

                  return ClipRect(
                    child: SafeArea(
                      bottom: false,
                      child: Stack(
                        children: [
                          // Título
                          Align(
                            alignment: Alignment.topCenter,
                            child: SizedBox(
                              height: kToolbarHeight,
                              child: Center(
                                child: Text(
                                  'Checklist de Auditoria',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                            ),
                          ),

                          // Expanded card
                          Positioned(
                            left: 16,
                            right: 16,
                            top: 72,
                            child: IgnorePointer(
                              ignoring: !showExpanded,
                              child: Opacity(
                                opacity: expandedOpacity,
                                child: Transform.scale(
                                  scale: 0.96 + (0.04 * t),
                                  alignment: Alignment.topCenter,
                                  child: _AuditSummaryExpandedCard(
                                    progress: _controller
                                        .getProgressValue(_formModel),
                                    answered: _countAnsweredQuestions(),
                                    total: _countTotalQuestions(),
                                    okCount:
                                        _countQuestionsByOption(AuditOption.ok),
                                    notOkCount: _countQuestionsByOption(
                                        AuditOption.notOk),
                                    naCount:
                                        _countQuestionsByOption(AuditOption.na),
                                    scoreLabel: _getScoreLabel(),
                                    scoreColor: _getScoreColor(context),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // Collapsed card
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                              child: IgnorePointer(
                                ignoring: showExpanded,
                                child: Opacity(
                                  opacity: collapsedOpacity,
                                  child: Transform.translate(
                                    offset: Offset(0, 12 * t),
                                    child: SizedBox(
                                      height: 48,
                                      child: _AuditSummaryCollapsedCard(
                                        answered: _countAnsweredQuestions(),
                                        total: _countTotalQuestions(),
                                        scoreLabel: _getScoreLabel(),
                                        scoreColor: _getScoreColor(context),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + bottomInset),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  ..._formModel.sections.map(
                    (section) => _AuditSectionCard(
                      section: section,
                      onAnswerChanged: _updateAnswer,
                      onProblemChanged: _updateProblemDescription,
                    ),
                  ),
                  _ObservationsCard(controller: _observationsController),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _isSubmitting ? null : _submitForm,
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.fact_check_outlined),
                      label: Text(
                        _isSubmitting
                            ? 'A guardar...'
                            : 'Fechar auditoria e enviar',
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuditSummaryExpandedCard extends StatelessWidget {
  final double progress;
  final int answered;
  final int total;
  final int okCount;
  final int notOkCount;
  final int naCount;
  final String scoreLabel;
  final Color scoreColor;

  const _AuditSummaryExpandedCard({
    super.key,
    required this.progress,
    required this.answered,
    required this.total,
    required this.okCount,
    required this.notOkCount,
    required this.naCount,
    required this.scoreLabel,
    required this.scoreColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Resumo da auditoria',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _MetricBox(
                    label: 'Respondidas',
                    value: '$answered/$total',
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MetricBox(
                    label: 'Score',
                    value: scoreLabel,
                    color: scoreColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _MiniStatusPill(
                  label: 'OK',
                  count: okCount,
                  color: Colors.green,
                ),
                _MiniStatusPill(
                  label: 'NOT OK',
                  count: notOkCount,
                  color: Colors.red,
                ),
                _MiniStatusPill(
                  label: 'N/A',
                  count: naCount,
                  color: Colors.blueGrey,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AuditSummaryCollapsedCard extends StatelessWidget {
  final int answered;
  final int total;
  final String scoreLabel;
  final Color scoreColor;

  const _AuditSummaryCollapsedCard({
    required this.answered,
    required this.total,
    required this.scoreLabel,
    required this.scoreColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: SizedBox(
          height: 48,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Respondidas: $answered/$total',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scoreColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: scoreColor.withOpacity(0.24),
                      ),
                    ),
                    child: Text(
                      scoreLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scoreColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniStatusPill extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _MiniStatusPill({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.20)),
      ),
      child: Text(
        '$label • $count',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _MetricBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          const SizedBox(height: 6),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _StatusPill({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.18)),
      ),
      alignment: Alignment.center,
      child: Text(
        '$label • $count',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _AuditSectionCard extends StatelessWidget {
  final FormSectionModel section;
  final void Function({
    required FormQuestionModel question,
    required AuditOption option,
  }) onAnswerChanged;
  final void Function({
    required FormQuestionModel question,
    required String description,
  }) onProblemChanged;

  const _AuditSectionCard({
    required this.section,
    required this.onAnswerChanged,
    required this.onProblemChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              section.title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${section.questions.length} itens de verificação',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            ...List.generate(
              section.questions.length,
              (index) => _AuditQuestionTile(
                index: index,
                question: section.questions[index],
                onAnswerChanged: onAnswerChanged,
                onProblemChanged: onProblemChanged,
                showDivider: index != section.questions.length - 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuditQuestionTile extends StatelessWidget {
  final int index;
  final FormQuestionModel question;
  final bool showDivider;
  final void Function({
    required FormQuestionModel question,
    required AuditOption option,
  }) onAnswerChanged;
  final void Function({
    required FormQuestionModel question,
    required String description,
  }) onProblemChanged;

  const _AuditQuestionTile({
    required this.index,
    required this.question,
    required this.onAnswerChanged,
    required this.onProblemChanged,
    required this.showDivider,
  });

  Color _getStatusColor() {
    switch (question.selectedOption) {
      case AuditOption.ok:
        return Colors.green;
      case AuditOption.notOk:
        return Colors.red;
      case AuditOption.na:
        return Colors.blueGrey;
      default:
        return Colors.grey;
    }
  }

  String _getStatusLabel() {
    switch (question.selectedOption) {
      case AuditOption.ok:
        return 'Conforme';
      case AuditOption.notOk:
        return 'Não conforme';
      case AuditOption.na:
        return 'Não aplicável';
      default:
        return 'Pendente';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = _getStatusColor();

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 5,
                height: question.selectedOption == AuditOption.notOk ? 120 : 78,
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${index + 1}. ${question.title}',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _getStatusLabel(),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _AuditOptionChip(
                          label: 'OK',
                          selected: question.selectedOption == AuditOption.ok,
                          selectedColor: Colors.green,
                          onTap: () => onAnswerChanged(
                            question: question,
                            option: AuditOption.ok,
                          ),
                        ),
                        _AuditOptionChip(
                          label: 'NOT OK',
                          selected:
                              question.selectedOption == AuditOption.notOk,
                          selectedColor: Colors.red,
                          onTap: () => onAnswerChanged(
                            question: question,
                            option: AuditOption.notOk,
                          ),
                        ),
                        _AuditOptionChip(
                          label: 'N/A',
                          selected: question.selectedOption == AuditOption.na,
                          selectedColor: Colors.blueGrey,
                          onTap: () => onAnswerChanged(
                            question: question,
                            option: AuditOption.na,
                          ),
                        ),
                      ],
                    ),
                    if (question.selectedOption == AuditOption.notOk) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        initialValue: question.problemDescription,
                        minLines: 1,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'Descrever não conformidade',
                          hintText: 'Indica o problema encontrado',
                          prefixIcon: const Icon(Icons.report_problem_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onChanged: (value) => onProblemChanged(
                          question: question,
                          description: value,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (showDivider) ...[
            const SizedBox(height: 14),
            Divider(
              thickness: 0.8,
              color: theme.dividerColor.withOpacity(0.45),
            ),
          ],
        ],
      ),
    );
  }
}

class _AuditOptionChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  const _AuditOptionChip({
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: selected ? selectedColor : null,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: selectedColor.withOpacity(0.12),
      side: BorderSide(
        color: selected
            ? selectedColor.withOpacity(0.50)
            : Theme.of(context).dividerColor,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }
}

class _ObservationsCard extends StatelessWidget {
  final TextEditingController controller;

  const _ObservationsCard({
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Observações gerais',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              minLines: 3,
              maxLines: 5,
              decoration: InputDecoration(
                labelText: 'Observações',
                hintText: 'Descreve aqui observações adicionais...',
                alignLabelWithHint: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
