import 'form_item_model.dart';

class FormModel {
  final List<FormSectionModel> sections;
  String observations;

  FormModel({
    required this.sections,
    this.observations = '',
  });

  String toEmailBody() {
    final buffer = StringBuffer();

    buffer.writeln('Checklist de auditoria');
    buffer.writeln('');

    for (final section in sections) {
      buffer.writeln('== ${section.title} ==');

      for (final question in section.questions) {
        final answer = switch (question.selectedOption) {
          AuditOption.ok => 'OK',
          AuditOption.notOk => 'NOT OK',
          AuditOption.na => 'N/A',
          null => 'Sem resposta',
        };

        buffer.writeln('- ${question.title}: $answer');

        if (question.selectedOption == AuditOption.notOk &&
            question.problemDescription.trim().isNotEmpty) {
          buffer.writeln('  Problema: ${question.problemDescription.trim()}');
        }
      }

      buffer.writeln('');
    }

    buffer.writeln('Observações gerais:');
    buffer.writeln(
      observations.trim().isEmpty ? 'Sem observações.' : observations.trim(),
    );

    return buffer.toString();
  }
}
