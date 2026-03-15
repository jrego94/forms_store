import '../models/form_submission_model.dart';
import '../services/local_storage_service.dart';
import '../services/submission_storage_service.dart';

class HomeController {
  final LocalStorageService _localStorageService = LocalStorageService();
  final SubmissionStorageService _submissionStorageService =
      SubmissionStorageService();

  Future<bool> canStartForm() async {
    return _localStorageService.hasEmailsSaved();
  }

  Future<List<FormSubmissionModel>> loadSubmissions() async {
    return _submissionStorageService.getSubmissions();
  }

  String formatDateTime(DateTime dateTime) {
    final day = dateTime.day.toString().padLeft(2, '0');
    final month = dateTime.month.toString().padLeft(2, '0');
    final year = dateTime.year.toString();
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');

    return '$day/$month/$year às $hour:$minute';
  }
}
