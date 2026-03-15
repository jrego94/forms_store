import '../models/settings_model.dart';
import '../services/local_storage_service.dart';

class SettingsController {
  final LocalStorageService _localStorageService = LocalStorageService();

  Future<void> saveEmails(String email1, String email2) async {
    await _localStorageService.saveEmails(email1.trim(), email2.trim());
  }

  Future<SettingsModel> loadEmails() async {
    return _localStorageService.getEmails();
  }

  bool isValidEmail(String email) {
    final regex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
    return regex.hasMatch(email.trim());
  }
}
