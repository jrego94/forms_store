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
    setState(() => _isSharing = true);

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
        setState(() => _isSharing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final submission = widget.submission;
    final formattedDate = _controller.formatDateTime(submission.submittedAt);
    final overallText = _controller.getOverallText(submission);
    final issues = submission.issues;
    final isOk = submission.overallOk;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalhe do formulário'),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PageHeader(
              title: 'Resumo da submissão',
              subtitle: formattedDate,
              statusText: overallText,
              isOk: isOk,
            ),
            const SizedBox(height: 20),
            _ProfessionalSummaryCard(
              submittedAt: formattedDate,
              overallText: overallText,
              issueCount: issues.length,
              isOk: isOk,
            ),
            const SizedBox(height: 24),
            _SectionHeader(
              title: isOk ? 'Resultado da análise' : 'Não conformidades',
              subtitle: isOk
                  ? 'O formulário foi validado sem problemas.'
                  : 'Itens identificados durante a verificação.',
            ),
            const SizedBox(height: 12),
            if (isOk)
              const _ProfessionalSuccessState()
            else
              _ProfessionalIssuesList(issues: issues),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _isSharing ? null : _shareAgain,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: _isSharing
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            colorScheme.onPrimary,
                          ),
                        ),
                      )
                    : const Icon(Icons.forward_to_inbox_outlined),
                label: Text(
                  _isSharing
                      ? 'A abrir email...'
                      : 'Partilhar novamente por email',
                  style: textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String statusText;
  final bool isOk;

  const _PageHeader({
    required this.title,
    required this.subtitle,
    required this.statusText,
    required this.isOk,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    final statusColor = isOk ? colorScheme.primary : colorScheme.error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
      ],
    );
  }
}

class _ProfessionalSummaryCard extends StatelessWidget {
  final String submittedAt;
  final String overallText;
  final int issueCount;
  final bool isOk;

  const _ProfessionalSummaryCard({
    required this.submittedAt,
    required this.overallText,
    required this.issueCount,
    required this.isOk,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        children: [
          _SummaryRow(
            label: 'Data e hora',
            value: submittedAt,
          ),
          const Divider(height: 24),
          _SummaryRow(
            label: 'Estado geral',
            value: overallText,
          ),
          const Divider(height: 24),
          _SummaryRow(
            label: 'Problemas identificados',
            value: issueCount.toString(),
            valueColor: isOk ? colorScheme.primary : colorScheme.error,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _ProfessionalSuccessState extends StatelessWidget {
  const _ProfessionalSuccessState();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(
            Icons.verified_outlined,
            color: colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Tudo em conformidade neste formulário.',
              style: textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfessionalIssuesList extends StatelessWidget {
  final List<dynamic> issues;

  const _ProfessionalIssuesList({
    required this.issues,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        children: List.generate(
          issues.length,
          (index) {
            final issue = issues[index];
            final isLast = index == issues.length - 1;

            return Column(
              children: [
                _ProfessionalIssueTile(
                  issueNumber: index + 1,
                  issue: issue,
                ),
                if (!isLast) const Divider(height: 1),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProfessionalIssueTile extends StatelessWidget {
  final int issueNumber;
  final dynamic issue;

  const _ProfessionalIssueTile({
    required this.issueNumber,
    required this.issue,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colorScheme.error.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  issueNumber.toString(),
                  style: textTheme.labelLarge?.copyWith(
                    color: colorScheme.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  issue.questionTitle,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _IssueMetaRow(
            label: 'Secção',
            value: issue.sectionTitle,
          ),
          const SizedBox(height: 8),
          _IssueMetaRow(
            label: 'Descrição',
            value: issue.description,
            isDescription: true,
          ),
        ],
      ),
    );
  }
}

class _IssueMetaRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isDescription;

  const _IssueMetaRow({
    required this.label,
    required this.value,
    this.isDescription = false,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment:
          isDescription ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            style: textTheme.bodyMedium?.copyWith(
              height: isDescription ? 1.45 : 1.2,
              fontWeight: isDescription ? FontWeight.w400 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
