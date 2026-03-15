import 'submission_issue_model.dart';

class FormSubmissionModel {
  final String id;
  final DateTime submittedAt;
  final bool overallOk;
  final List<SubmissionIssueModel> issues;
  final String weeklyKey;

  FormSubmissionModel({
    required this.id,
    required this.submittedAt,
    required this.overallOk,
    required this.issues,
    required this.weeklyKey,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'submittedAt': submittedAt.toIso8601String(),
      'overallOk': overallOk,
      'issues': issues.map((e) => e.toMap()).toList(),
      'weeklyKey': weeklyKey,
    };
  }

  factory FormSubmissionModel.fromMap(Map<String, dynamic> map) {
    return FormSubmissionModel(
      id: map['id'] ?? '',
      submittedAt: DateTime.parse(map['submittedAt']),
      overallOk: map['overallOk'] ?? true,
      issues: ((map['issues'] ?? []) as List)
          .map(
              (e) => SubmissionIssueModel.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      weeklyKey: map['weeklyKey'] ?? '',
    );
  }
}
