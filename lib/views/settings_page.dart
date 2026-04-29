import 'package:flutter/material.dart';
import '../controllers/email_sender_controller.dart';
import '../controllers/settings_controller.dart';
import '../models/email_sender_account_model.dart';
import 'form_page.dart';

class SettingsPage extends StatefulWidget {
  final bool cameFromStartForm;

  const SettingsPage({
    super.key,
    required this.cameFromStartForm,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final SettingsController _settingsController = SettingsController();
  final EmailSenderController _emailSenderController = EmailSenderController();

  final _formKey = GlobalKey<FormState>();
  final _email1Controller = TextEditingController();
  final _email2Controller = TextEditingController();

  EmailSenderAccountModel _senderAccount = EmailSenderAccountModel.empty();

  bool _isLoading = true;
  bool _isConnectingGoogle = false;
  bool _isDisconnectingGoogle = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    try {
      final settings = await _settingsController.loadEmails();
      final senderAccount = await _emailSenderController.loadSenderAccount();

      _email1Controller.text = settings.email1;
      _email2Controller.text = settings.email2;

      if (!mounted) return;

      setState(() {
        _senderAccount = senderAccount;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage('Erro ao carregar definições: $e');
    }
  }

  Future<void> _connectGoogle() async {
    setState(() => _isConnectingGoogle = true);

    try {
      final account = await _emailSenderController.connectGoogle();

      if (!mounted) return;

      setState(() {
        _senderAccount = account;
      });

      _showMessage('Conta Google ligada: ${account.email}');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Erro ao ligar Google: $e');
    } finally {
      if (mounted) {
        setState(() => _isConnectingGoogle = false);
      }
    }
  }

  Future<void> _disconnectGoogle() async {
    setState(() => _isDisconnectingGoogle = true);

    try {
      await _emailSenderController.disconnectCurrentAccount();
      final account = await _emailSenderController.loadSenderAccount();

      if (!mounted) return;

      setState(() {
        _senderAccount = account;
      });

      _showMessage('Conta Google desligada com sucesso.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Erro ao desligar conta Google: $e');
    } finally {
      if (mounted) {
        setState(() => _isDisconnectingGoogle = false);
      }
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      await _settingsController.saveEmails(
        _email1Controller.text.trim(),
        _email2Controller.text.trim(),
      );

      if (!mounted) return;

      if (widget.cameFromStartForm) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const FormPage()),
        );
      } else {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (!mounted) return;
      _showMessage('Erro ao guardar definições: $e');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String get _senderStatusText =>
      _senderAccount.isConnected ? 'Configurada' : 'Não configurada';

  String get _providerText =>
      _senderAccount.provider == EmailProvider.google ? 'Google' : '—';

  String get _accountEmailText =>
      _senderAccount.email.isEmpty ? '—' : _senderAccount.email;

  String get _sendModeText => _senderAccount.isConnected ? 'Automático' : '—';

  String? _validateRequiredEmail(String? value, String emptyMessage) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return emptyMessage;
    }

    if (!_settingsController.isValidEmail(text)) {
      return 'Email inválido';
    }

    return null;
  }

  @override
  void dispose() {
    _email1Controller.dispose();
    _email2Controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          title: const Text('Definições'),
          centerTitle: true,
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
              children: [
                Text(
                  'Configura os emails de receção e a conta usada para envio automático.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  icon: Icons.mail_outline,
                  title: 'Emails para envio dos formulários',
                  child: Column(
                    children: [
                      _buildEmailField(
                        controller: _email1Controller,
                        label: 'Email do gerente',
                        emptyMessage: 'Insere o email do gerente',
                      ),
                      const SizedBox(height: 16),
                      _buildEmailField(
                        controller: _email2Controller,
                        label: 'Email do diretor de área',
                        emptyMessage: 'Insere o email do diretor de área',
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _isSaving ? null : _save,
                          icon: _isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.save_outlined),
                          label: Text(
                            _isSaving ? 'A guardar...' : 'Guardar definições',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  icon: Icons.account_circle_outlined,
                  title: 'Conta de envio automático',
                  child: _buildSenderAccountContent(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmailField({
    required TextEditingController controller,
    required String label,
    required String emptyMessage,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.email],
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.email_outlined),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      validator: (value) => _validateRequiredEmail(value, emptyMessage),
    );
  }

  Widget _buildSenderAccountContent() {
    return Column(
      children: [
        _InfoRow(label: 'Estado', value: _senderStatusText),
        const SizedBox(height: 12),
        _InfoRow(label: 'Fornecedor', value: _providerText),
        const SizedBox(height: 12),
        _InfoRow(label: 'Conta', value: _accountEmailText),
        const SizedBox(height: 12),
        _InfoRow(label: 'Modo de envio', value: _sendModeText),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: _senderAccount.isConnected
              ? OutlinedButton.icon(
                  onPressed: _isDisconnectingGoogle ? null : _disconnectGoogle,
                  icon: _isDisconnectingGoogle
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.logout),
                  label: Text(
                    _isDisconnectingGoogle ? 'A desligar...' : 'Desligar conta',
                  ),
                )
              : FilledButton.icon(
                  onPressed: _isConnectingGoogle ? null : _connectGoogle,
                  icon: _isConnectingGoogle
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.login),
                  label: Text(
                    _isConnectingGoogle
                        ? 'A configurar Google...'
                        : 'Ligar com Google',
                  ),
                ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            child,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            '$label:',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}
