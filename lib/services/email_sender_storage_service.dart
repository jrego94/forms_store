import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/email_sender_account_model.dart';

class EmailSenderStorageService {
  static const String _senderAccountKey = 'sender_account';

  Future<void> saveSenderAccount(EmailSenderAccountModel account) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_senderAccountKey, jsonEncode(account.toMap()));
  }

  Future<EmailSenderAccountModel> getSenderAccount() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_senderAccountKey);

    if (raw == null || raw.isEmpty) {
      return EmailSenderAccountModel.empty();
    }

    return EmailSenderAccountModel.fromMap(
      Map<String, dynamic>.from(jsonDecode(raw)),
    );
  }

  Future<void> clearSenderAccount() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_senderAccountKey);
  }
}
