class SettingsModel {
  final String email1;
  final String email2;

  SettingsModel({
    required this.email1,
    required this.email2,
  });

  bool get hasValidEmails =>
      email1.trim().isNotEmpty && email2.trim().isNotEmpty;
}
