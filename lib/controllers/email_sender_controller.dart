import '../models/email_sender_account_model.dart';
import '../services/email_sender_storage_service.dart';
import '../services/google_gmail_service.dart';

class EmailSenderController {
  final EmailSenderStorageService _storageService = EmailSenderStorageService();
  final GoogleGmailService _googleGmailService = GoogleGmailService();

  bool _isInitialized = false;

  Future<void> initializeGoogle({
    String? clientId,
    String? serverClientId,
  }) async {
    if (_isInitialized) return;

    await _googleGmailService.initialize(
      clientId: clientId,
      serverClientId: serverClientId,
    );

    _isInitialized = true;
  }

  Future<EmailSenderAccountModel> loadSenderAccount() async {
    return _storageService.getSenderAccount();
  }

  Future<EmailSenderAccountModel> connectGoogle() async {
    final account = await _googleGmailService.signInAndConnect();
    await _storageService.saveSenderAccount(account);
    return account;
  }

  Future<void> disconnectCurrentAccount() async {
    final account = await _storageService.getSenderAccount();

    if (account.provider == EmailProvider.google) {
      await _googleGmailService.disconnect();
    }

    await _storageService.clearSenderAccount();
  }

  Future<void> sendWithGoogle({
    required String to,
    String? cc,
    required String subject,
    required String body,
  }) async {
    final account = await _storageService.getSenderAccount();

    if (account.provider != EmailProvider.google || !account.isConnected) {
      throw Exception('Nenhuma conta Google ligada.');
    }

    await _googleGmailService.sendEmail(
      fromEmail: account.email,
      to: to,
      cc: cc,
      subject: subject,
      body: body,
    );
  }

  Future<bool> isGoogleConfigured() async {
    final account = await _storageService.getSenderAccount();

    return account.provider == EmailProvider.google &&
        account.isConnected &&
        account.mode == 'oauth';
  }
}
