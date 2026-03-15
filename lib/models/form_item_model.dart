enum AuditOption {
  ok,
  notOk,
  na,
}

class FormQuestionModel {
  final String title;
  AuditOption? selectedOption;
  String problemDescription;

  FormQuestionModel({
    required this.title,
    this.selectedOption,
    this.problemDescription = '',
  });
}

class FormSectionModel {
  final String title;
  final List<FormQuestionModel> questions;

  FormSectionModel({
    required this.title,
    required this.questions,
  });
}
