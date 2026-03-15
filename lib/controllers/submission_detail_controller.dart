import '../controllers/form_controller.dart';
import '../models/form_submission_model.dart';

class SubmissionDetailController {
  final FormController _formController = FormController();

  String formatDateTime(DateTime dateTime) {
    final day = dateTime.day.toString().padLeft(2, '0');
    final month = dateTime.month.toString().padLeft(2, '0');
    final year = dateTime.year.toString();
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');

    return '$day/$month/$year às $hour:$minute';
  }

  String getOverallText(FormSubmissionModel submission) {
    return submission.overallOk ? 'OK' : 'NOT OK';
  }

  Future<void> resendDailyEmail(FormSubmissionModel submission) async {
    await _formController.openDailyEmail(submission);
  }
}
