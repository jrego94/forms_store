import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/form_submission_model.dart';

class SubmissionStorageService {
  static const String _submissionsKey = 'form_submissions';

  Future<List<FormSubmissionModel>> getSubmissions() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_submissionsKey) ?? [];

    return rawList
        .map((item) => FormSubmissionModel.fromMap(jsonDecode(item)))
        .toList()
      ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
  }

  Future<void> saveSubmission(FormSubmissionModel submission) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getStringList(_submissionsKey) ?? [];

    current.add(jsonEncode(submission.toMap()));

    await prefs.setStringList(_submissionsKey, current);
  }
}
