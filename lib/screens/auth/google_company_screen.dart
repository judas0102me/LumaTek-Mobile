import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import '../../widgets/terms_checkbox.dart';
import 'auth_layout.dart';

/// "Un paso más": igual que en la web, la cuenta de Google es nueva
/// y falta el nombre de la empresa.
class GoogleCompanyScreen extends StatefulWidget {
  const GoogleCompanyScreen({super.key, required this.pending});

  final CompanyRequiredException pending;

  @override
  State<GoogleCompanyScreen> createState() => _GoogleCompanyScreenState();
}

class _GoogleCompanyScreenState extends State<GoogleCompanyScreen> {
  final _company = TextEditingController();
  bool _loading = false;
  bool _terms = false;
  String? _error;

  @override
  void dispose() {
    _company.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_company.text.trim().isEmpty) {
      setState(() => _error = 'El nombre de la empresa es obligatorio.');
      return;
    }
    if (!_terms) {
      setState(() => _error = termsRequiredMessage);
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await context.read<AuthService>().completeGoogleSignup(widget.pending.idToken, _company.text);
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      if (mounted) setState(() => _error = errorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      showBack: true,
      title: 'Un paso más',
      subtitle:
          'Hola, ${widget.pending.name}. Escribe el nombre de tu empresa para crear tu cuenta de administrador.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) MessageBox(message: _error!),
          TextField(
            enabled: false,
            controller: TextEditingController(text: widget.pending.email),
            decoration: const InputDecoration(labelText: 'Correo electrónico'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _company,
            autofocus: true,
            onSubmitted: (_) => _submit(),
            decoration: const InputDecoration(
              labelText: 'Nombre de la empresa',
              hintText: 'Ej. Invernaderos del Sur',
            ),
          ),
          const SizedBox(height: 12),
          TermsCheckbox(value: _terms, onChanged: (v) => setState(() => _terms = v)),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _loading ? null : _submit,
            child: _loading
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                  )
                : const Text('Crear cuenta'),
          ),
        ],
      ),
    );
  }
}
