import 'dart:async';
import 'dart:convert';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import '../models/email_sender_account_model.dart';

class GoogleGmailService {
  GoogleGmailService._internal();

  static final GoogleGmailService _instance = GoogleGmailService._internal();

  factory GoogleGmailService() => _instance;

  static const List<String> _gmailScopes = <String>[
    'email',
    'https://www.googleapis.com/auth/gmail.send',
  ];

  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  bool _initialized = false;
  GoogleSignInAccount? _authenticatedUser;
  StreamSubscription<GoogleSignInAuthenticationEvent>? _authSubscription;

  Future<void> initialize({
    String? clientId,
    String? serverClientId,
  }) async {
    if (_initialized) return;

    await _googleSignIn.initialize(
      clientId: clientId,
      serverClientId: serverClientId,
    );

    _authSubscription = _googleSignIn.authenticationEvents.listen(
      _handleAuthenticationEvent,
      onError: _handleAuthenticationError,
    );

    _initialized = true;
  }

  void _handleAuthenticationEvent(GoogleSignInAuthenticationEvent event) {
    switch (event) {
      case GoogleSignInAuthenticationEventSignIn():
        _authenticatedUser = event.user;
        break;
      case GoogleSignInAuthenticationEventSignOut():
        _authenticatedUser = null;
        break;
    }
  }

  void _handleAuthenticationError(Object error) {
    _authenticatedUser = null;
  }

  Future<GoogleSignInAccount?> tryRestoreSession() async {
    final account = await _googleSignIn.attemptLightweightAuthentication();
    _authenticatedUser = account;
    return account;
  }

  Future<EmailSenderAccountModel> signInAndConnect() async {
    if (!_initialized) {
      throw Exception('GoogleGmailService não foi inicializado.');
    }

    final GoogleSignInAccount account = await _googleSignIn.authenticate();
    _authenticatedUser = account;

    final GoogleSignInClientAuthorization authorization =
        await account.authorizationClient.authorizeScopes(_gmailScopes);

    if (authorization.accessToken.isEmpty) {
      throw Exception('Não foi possível obter autorização Gmail.');
    }

    return EmailSenderAccountModel(
      provider: EmailProvider.google,
      status: EmailSenderStatus.connected,
      email: account.email,
      displayName: account.displayName ?? '',
      mode: 'oauth',
    );
  }

  Future<void> disconnect() async {
    try {
      await _googleSignIn.disconnect();
    } finally {
      _authenticatedUser = null;
    }
  }

  Future<String> _getAccessToken() async {
    if (!_initialized) {
      throw Exception('GoogleGmailService não foi inicializado.');
    }

    GoogleSignInAccount? user = _authenticatedUser;

    user ??= await tryRestoreSession();

    if (user == null) {
      throw Exception('Nenhuma conta Google autenticada.');
    }

    final GoogleSignInClientAuthorization? cachedAuthorization =
        await user.authorizationClient.authorizationForScopes(_gmailScopes);

    if (cachedAuthorization != null &&
        cachedAuthorization.accessToken.isNotEmpty) {
      return cachedAuthorization.accessToken;
    }

    final GoogleSignInClientAuthorization freshAuthorization =
        await user.authorizationClient.authorizeScopes(_gmailScopes);

    if (freshAuthorization.accessToken.isEmpty) {
      throw Exception('Token Google inválido ou expirado.');
    }

    return freshAuthorization.accessToken;
  }

  String _buildRawMimeMessage({
    required String from,
    required String to,
    String? cc,
    required String subject,
    required String body,
  }) {
    final List<String> lines = <String>[
      'From: $from',
      'To: $to',
      if (cc != null && cc.trim().isNotEmpty) 'Cc: $cc',
      'Subject: $subject',
      'MIME-Version: 1.0',
      'Content-Type: text/plain; charset="UTF-8"',
      'Content-Transfer-Encoding: 8bit',
      '',
      body,
    ];

    final String mimeMessage = lines.join('\r\n');
    final List<int> bytes = utf8.encode(mimeMessage);

    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  Future<void> sendEmail({
    required String fromEmail,
    required String to,
    String? cc,
    required String subject,
    required String body,
  }) async {
    final String accessToken = await _getAccessToken();

    final String raw = _buildRawMimeMessage(
      from: fromEmail,
      to: to,
      cc: cc,
      subject: subject,
      body: body,
    );

    final http.Response response = await http.post(
      Uri.parse('https://gmail.googleapis.com/gmail/v1/users/me/messages/send'),
      headers: <String, String>{
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(<String, dynamic>{
        'raw': raw,
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Falha ao enviar email Gmail (${response.statusCode}): ${response.body}',
      );
    }
  }

  Future<void> dispose() async {
    await _authSubscription?.cancel();
    _authSubscription = null;
  }
}
