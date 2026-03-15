import 'package:url_launcher/url_launcher.dart';

class EmailLauncherService {
  Future<void> openEmail({
    required String to,
    required String subject,
    required String body,
  }) async {
    final encodedSubject = Uri.encodeComponent(subject);
    final encodedBody = Uri.encodeComponent(body);

    final uri = Uri.parse(
      'mailto:$to?subject=$encodedSubject&body=$encodedBody',
    );

    if (!await launchUrl(uri)) {
      throw Exception('Não foi possível abrir a aplicação de email.');
    }
  }
}
