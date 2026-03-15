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
    if (_controller.hasUnansweredQuestions(_formModel)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preenche todas as questões antes de continuar.'),
        ),
      );
      return;
    }

    if (_controller.hasMissingProblemDescriptions(_formModel)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Descreve os problemas em todos os itens marcados como NOT OK.',
          ),
        ),
      );
      return;
    }

    _controller.updateObservations(
      form: _formModel,
      observations: _observationsController.text,
    );

    setState(() {
      _isSubmitting = true;
    });

    try {
      final submission = _controller.buildSubmission(_formModel);
      await _controller.saveSubmission(submission);
      await _controller.openDailyEmail(submission);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Formulário guardado com sucesso.')),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Widget _buildHorizontalRadio({
    required String label,
    required AuditOption option,
    required FormQuestionModel question,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio<AuditOption>(
          value: option,
          groupValue: question.selectedOption,
          onChanged: (value) {
            if (value == null) return;

            setState(() {
              _controller.updateAnswer(
                question: question,
                option: value,
              );
            });
          },
        ),
        Text(label),
      ],
    );
  }

  Widget _buildQuestionCard(FormQuestionModel question, int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${index + 1}. ${question.title}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildHorizontalRadio(
                    label: 'OK',
                    option: AuditOption.ok,
                    question: question,
                  ),
                  const SizedBox(width: 12),
                  _buildHorizontalRadio(
                    label: 'NOT OK',
                    option: AuditOption.notOk,
                    question: question,
                  ),
                  const SizedBox(width: 12),
                  _buildHorizontalRadio(
                    label: 'N/A',
                    option: AuditOption.na,
                    question: question,
                  ),
                ],
              ),
            ),
            if (question.selectedOption == AuditOption.notOk) ...[
              const SizedBox(height: 12),
              TextFormField(
                initialValue: question.problemDescription,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Descrever problema',
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) {
                  _controller.updateProblemDescription(
                    question: question,
                    description: value,
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard(FormSectionModel section) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              section.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ...List.generate(
              section.questions.length,
              (index) => _buildQuestionCard(section.questions[index], index),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressFooter() {
    final progress = _controller.getProgressValue(_formModel);
    final progressText = _controller.getProgressText(_formModel);
    final progressPercentage = _controller.getProgressPercentage(_formModel);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Progresso do formulário',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 12),
            Text('Respondidas: $progressText'),
            const SizedBox(height: 4),
            Text('Percentagem: $progressPercentage'),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Formulário'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ..._formModel.sections.map(_buildSectionCard),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _observationsController,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Observações',
                  hintText: 'Descreve aqui algum problema por extenso...',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _buildProgressFooter(),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _submitForm,
              child: _isSubmitting
                  ? const Padding(
                      padding: EdgeInsets.all(8),
                      child: CircularProgressIndicator(),
                    )
                  : const Text('Guardar e abrir email'),
            ),
          ),
        ],
      ),
    );
  }
}
