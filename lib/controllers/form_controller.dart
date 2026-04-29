import '../models/form_item_model.dart';
import '../models/form_model.dart';
import '../models/form_submission_model.dart';
import '../models/settings_model.dart';
import '../models/submission_issue_model.dart';
import '../services/email_launcher_service.dart';
import '../services/local_storage_service.dart';
import '../services/submission_storage_service.dart';
import '../controllers/email_sender_controller.dart';
import '../models/email_sender_account_model.dart';

class FormController {
  final LocalStorageService _localStorageService = LocalStorageService();
  final SubmissionStorageService _submissionStorageService =
      SubmissionStorageService();
  final EmailLauncherService _emailLauncherService = EmailLauncherService();
  final EmailSenderController _emailSenderController = EmailSenderController();

  Future<SettingsModel> getSavedEmails() async {
    return _localStorageService.getEmails();
  }

  FormModel buildInitialForm() {
    return FormModel(
      sections: [
        FormSectionModel(
          title: 'Parque de estacionamento',
          questions: [
            FormQuestionModel(title: 'Limpeza (lixo e ervas - papeleiras)'),
            FormQuestionModel(title: 'ECOSPOT - Limpeza e funcionamento'),
            FormQuestionModel(title: 'Apresentação sombreadores/equipamentos'),
            FormQuestionModel(title: 'Iluminação reclames/mupis'),
            FormQuestionModel(title: 'Iluminação (Sombreadores/parque)'),
          ],
        ),
        FormSectionModel(
          title: 'Entrada de loja',
          questions: [
            FormQuestionModel(title: 'Cestos clientes'),
            FormQuestionModel(title: 'Carrinhos de compras'),
            FormQuestionModel(title: 'Iluminação loja'),
            FormQuestionModel(title: 'Iluminação frutas'),
            FormQuestionModel(title: 'Cacifos de clientes'),
            FormQuestionModel(title: 'Avaliar ambiente térmico'),
          ],
        ),
        FormSectionModel(
          title: 'WC\'s clientes',
          questions: [
            FormQuestionModel(title: 'Limpeza'),
            FormQuestionModel(title: 'Tampos sanitas'),
            FormQuestionModel(title: 'Desinfetantes'),
            FormQuestionModel(title: 'Papel/secador'),
            FormQuestionModel(title: 'Sabonete'),
            FormQuestionModel(title: 'Piaçaba'),
          ],
        ),
        FormSectionModel(
          title: 'Caixas',
          questions: [
            FormQuestionModel(title: 'Identificar polivalências de caixa'),
            FormQuestionModel(title: 'Self-checkout "regra"'),
          ],
        ),
        FormSectionModel(
          title: 'Frescos',
          questions: [
            FormQuestionModel(title: 'Avaliação qualidade fruta'),
            FormQuestionModel(title: 'Avaliar nivel enchimento frescos'),
            FormQuestionModel(
                title: 'Garantir consumiveis cliente (frutas, padaria)'),
            FormQuestionModel(title: 'Pão - Qualidade cozedura'),
          ],
        ),
        FormSectionModel(
          title: 'Alimentar',
          questions: [
            FormQuestionModel(title: 'Avaliar nível enchimento alimentar'),
            FormQuestionModel(title: 'Implementação sinalética promocional'),
          ],
        ),
        FormSectionModel(
          title: 'Áreas sociais',
          questions: [
            FormQuestionModel(title: 'Transforma-te'),
            FormQuestionModel(
                title: 'Organização escritórios/Areas sociais/balnearios'),
          ],
        ),
        FormSectionModel(
          title: 'Areas tecnicas/retaguarda',
          questions: [
            FormQuestionModel(title: 'Salas limpas e desobstruidas'),
            FormQuestionModel(title: 'Verificar saidas emergência'),
            FormQuestionModel(title: 'Alarmes equipamentos'),
            FormQuestionModel(title: 'Arrumação e limpeza Armazem/cais')
          ],
        ),
        FormSectionModel(
          title: 'Fecho',
          questions: [
            FormQuestionModel(
                title: 'Verificação realização checklist energia'),
          ],
        ),
      ],
    );
  }

  void updateAnswer({
    required FormQuestionModel question,
    required AuditOption option,
  }) {
    question.selectedOption = option;

    if (option != AuditOption.notOk) {
      question.problemDescription = '';
    }
  }

  void updateProblemDescription({
    required FormQuestionModel question,
    required String description,
  }) {
    question.problemDescription = description;
  }

  void updateObservations({
    required FormModel form,
    required String observations,
  }) {
    form.observations = observations;
  }

  int getTotalQuestions(FormModel form) {
    return form.sections.fold(
      0,
      (total, section) => total + section.questions.length,
    );
  }

  int getAnsweredQuestions(FormModel form) {
    int answered = 0;

    for (final section in form.sections) {
      for (final question in section.questions) {
        if (question.selectedOption != null) {
          answered++;
        }
      }
    }

    return answered;
  }

  double getProgressValue(FormModel form) {
    final total = getTotalQuestions(form);
    if (total == 0) return 0;
    return getAnsweredQuestions(form) / total;
  }

  String getProgressText(FormModel form) {
    return '${getAnsweredQuestions(form)}/${getTotalQuestions(form)}';
  }

  String getProgressPercentage(FormModel form) {
    final value = getProgressValue(form) * 100;
    return '${value.toStringAsFixed(0)}%';
  }

  bool hasUnansweredQuestions(FormModel form) {
    for (final section in form.sections) {
      for (final question in section.questions) {
        if (question.selectedOption == null) {
          return true;
        }
      }
    }
    return false;
  }

  bool hasMissingProblemDescriptions(FormModel form) {
    for (final section in form.sections) {
      for (final question in section.questions) {
        if (question.selectedOption == AuditOption.notOk &&
            question.problemDescription.trim().isEmpty) {
          return true;
        }
      }
    }
    return false;
  }

  List<SubmissionIssueModel> extractIssues(FormModel form) {
    final issues = <SubmissionIssueModel>[];

    for (final section in form.sections) {
      for (final question in section.questions) {
        if (question.selectedOption == AuditOption.notOk) {
          issues.add(
            SubmissionIssueModel(
              sectionTitle: section.title,
              questionTitle: question.title,
              description: question.problemDescription.trim(),
            ),
          );
        }
      }
    }

    return issues;
  }

  bool isOverallOk(FormModel form) {
    return extractIssues(form).isEmpty;
  }

  FormSubmissionModel buildSubmission(FormModel form) {
    final now = DateTime.now();
    final issues = extractIssues(form);

    return FormSubmissionModel(
      id: now.millisecondsSinceEpoch.toString(),
      submittedAt: now,
      overallOk: issues.isEmpty,
      issues: issues,
      weeklyKey: buildWeeklyKey(now),
    );
  }

  Future<void> saveSubmission(FormSubmissionModel submission) async {
    await _submissionStorageService.saveSubmission(submission);
  }

  String buildDailyEmailSubject(FormSubmissionModel submission) {
    final day = submission.submittedAt.day.toString().padLeft(2, '0');
    final month = submission.submittedAt.month.toString().padLeft(2, '0');
    final year = submission.submittedAt.year.toString();

    return 'Checklist diaria - $day/$month/$year';
  }

  String buildDailyEmailBody(FormSubmissionModel submission) {
    final day = submission.submittedAt.day.toString().padLeft(2, '0');
    final month = submission.submittedAt.month.toString().padLeft(2, '0');
    final year = submission.submittedAt.year.toString();
    final hour = submission.submittedAt.hour.toString().padLeft(2, '0');
    final minute = submission.submittedAt.minute.toString().padLeft(2, '0');

    final buffer = StringBuffer();

    if (submission.overallOk) {
      buffer.writeln('Overall: OK');
      buffer.writeln('');
      buffer.writeln(
        'No dia $day/$month/$year às $hour:$minute, o formulário foi concluído e ficou tudo em conformidade.',
      );
    } else {
      buffer.writeln('Overall: NOT OK');
      buffer.writeln('');
      buffer.writeln(
        'No dia $day/$month/$year às $hour:$minute, foram identificados os seguintes pontos:',
      );
      buffer.writeln('');

      for (final issue in submission.issues) {
        buffer.writeln('- ${issue.sectionTitle} > ${issue.questionTitle}');
        buffer.writeln('  Problema: ${issue.description}');
        buffer.writeln('');
      }
    }

    return buffer.toString().trim();
  }

  Future<void> openDailyEmail(FormSubmissionModel submission) async {
    final settings = await getSavedEmails();

    await _emailLauncherService.openEmail(
      to: settings.email1,
      subject: buildDailyEmailSubject(submission),
      body: buildDailyEmailBody(submission),
    );
  }

  String buildWeeklyKey(DateTime date) {
    final dateOnly = DateTime(date.year, date.month, date.day);
    final daysSinceFriday = (dateOnly.weekday - DateTime.friday + 7) % 7;

    final currentFriday = dateOnly.subtract(Duration(days: daysSinceFriday));
    final nextFriday = currentFriday.add(const Duration(days: 7));

    final sDay = currentFriday.day.toString().padLeft(2, '0');
    final sMonth = currentFriday.month.toString().padLeft(2, '0');
    final sYear = currentFriday.year.toString();

    final eDay = nextFriday.day.toString().padLeft(2, '0');
    final eMonth = nextFriday.month.toString().padLeft(2, '0');
    final eYear = nextFriday.year.toString();

    return '$sDay/$sMonth/$sYear|$eDay/$eMonth/$eYear';
  }

  Future<void> sendOrOpenDailyEmail(FormSubmissionModel submission) async {
    final settings = await getSavedEmails();
    final senderAccount = await _emailSenderController.loadSenderAccount();
    final subject = buildDailyEmailSubject(submission);
    final body = buildDailyEmailBody(submission);

    if (senderAccount.provider == EmailProvider.google &&
        senderAccount.isConnected &&
        senderAccount.mode == 'oauth') {
      await _emailSenderController.sendWithGoogle(
        to: settings.email1,
        cc: settings.email2.trim().isEmpty ? null : settings.email2,
        subject: subject,
        body: body,
      );
      return;
    }

    await _emailLauncherService.openEmail(
      to: settings.email1,
      subject: subject,
      body: body,
    );
  }
}
