class SubmissionIssueModel {
  final String sectionTitle;
  final String questionTitle;
  final String description;

  SubmissionIssueModel({
    required this.sectionTitle,
    required this.questionTitle,
    required this.description,
  });

  Map<String, dynamic> toMap() {
    return {
      'sectionTitle': sectionTitle,
      'questionTitle': questionTitle,
      'description': description,
    };
  }

  factory SubmissionIssueModel.fromMap(Map<String, dynamic> map) {
    return SubmissionIssueModel(
      sectionTitle: map['sectionTitle'] ?? '',
      questionTitle: map['questionTitle'] ?? '',
      description: map['description'] ?? '',
    );
  }
}
