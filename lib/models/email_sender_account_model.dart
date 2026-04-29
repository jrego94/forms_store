enum EmailProvider {
  none,
  google,
  microsoft,
  apple,
}

enum EmailSenderStatus {
  disconnected,
  connected,
  expired,
  error,
}

class EmailSenderAccountModel {
  final EmailProvider provider;
  final EmailSenderStatus status;
  final String email;
  final String displayName;
  final String mode; // oauth | mailto

  const EmailSenderAccountModel({
    required this.provider,
    required this.status,
    required this.email,
    required this.displayName,
    required this.mode,
  });

  factory EmailSenderAccountModel.empty() {
    return const EmailSenderAccountModel(
      provider: EmailProvider.none,
      status: EmailSenderStatus.disconnected,
      email: '',
      displayName: '',
      mode: 'mailto',
    );
  }

  bool get isConnected =>
      provider != EmailProvider.none &&
      status == EmailSenderStatus.connected &&
      email.isNotEmpty;

  Map<String, dynamic> toMap() {
    return {
      'provider': provider.name,
      'status': status.name,
      'email': email,
      'displayName': displayName,
      'mode': mode,
    };
  }

  factory EmailSenderAccountModel.fromMap(Map<String, dynamic> map) {
    return EmailSenderAccountModel(
      provider: EmailProvider.values.firstWhere(
        (e) => e.name == map['provider'],
        orElse: () => EmailProvider.none,
      ),
      status: EmailSenderStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => EmailSenderStatus.disconnected,
      ),
      email: map['email'] ?? '',
      displayName: map['displayName'] ?? '',
      mode: map['mode'] ?? 'mailto',
    );
  }

  EmailSenderAccountModel copyWith({
    EmailProvider? provider,
    EmailSenderStatus? status,
    String? email,
    String? displayName,
    String? mode,
  }) {
    return EmailSenderAccountModel(
      provider: provider ?? this.provider,
      status: status ?? this.status,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      mode: mode ?? this.mode,
    );
  }
}
