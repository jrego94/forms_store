import 'package:flutter/material.dart';
import '../controllers/settings_controller.dart';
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
  final SettingsController _controller = SettingsController();

  final TextEditingController _email1Controller = TextEditingController();
  final TextEditingController _email2Controller = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEmails();
  }

  Future<void> _loadEmails() async {
    final settings = await _controller.loadEmails();

    _email1Controller.text = settings.email1;
    _email2Controller.text = settings.email2;

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    await _controller.saveEmails(
      _email1Controller.text,
      _email2Controller.text,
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
  }

  @override
  void dispose() {
    _email1Controller.dispose();
    _email2Controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Definições'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _email1Controller,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Primeiro email',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Insere o primeiro email';
                  }
                  if (!_controller.isValidEmail(value)) {
                    return 'Email inválido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _email2Controller,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Segundo email',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Insere o segundo email';
                  }
                  if (!_controller.isValidEmail(value)) {
                    return 'Email inválido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _save,
                  child: const Text('Guardar emails'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
