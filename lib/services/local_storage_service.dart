import 'package:shared_preferences/shared_preferences.dart';
import '../models/settings_model.dart';

class LocalStorageService {
  static const String _email1Key = 'email1';
  static const String _email2Key = 'email2';

  Future<void> saveEmails(String email1, String email2) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_email1Key, email1);
    await prefs.setString(_email2Key, email2);
  }

  Future<SettingsModel> getEmails() async {
    final prefs = await SharedPreferences.getInstance();

    return SettingsModel(
      email1: prefs.getString(_email1Key) ?? '',
      email2: prefs.getString(_email2Key) ?? '',
    );
  }

  Future<bool> hasEmailsSaved() async {
    final settings = await getEmails();
    return settings.hasValidEmails;
  }
}
