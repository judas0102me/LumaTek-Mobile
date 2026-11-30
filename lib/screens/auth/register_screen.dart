import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../../widgets/common.dart';
import '../../widgets/terms_checkbox.dart';
import 'auth_layout.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _company = TextEditingController();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  bool _obscure = true;
  bool _terms = false;
  String? _termsError;
  bool _loading = false;
  Object? _error;
  String? _success;

  @override
  void dispose() {
    for (final c in [_company, _name, _email, _password, _confirmation]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Mismas reglas que RegisterRequest en Laravel.
  String? _validatePassword(String? value) {
    final v = value ?? '';
    if (v.length < 8) return 'Mínimo 8 caracteres.';
    if (!RegExp(r'[A-Z]').hasMatch(v) || !RegExp(r'[a-z]').hasMatch(v)) {
      return 'Incluye una letra mayúscula y una minúscula.';
    }
    if (!RegExp(r'\d').hasMatch(v)) return 'Incluye al menos un número.';
    if (!RegExp(r'[^A-Za-z0-9]').hasMatch(v)) return 'Incluye al menos un símbolo.';
    return null;
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState!.validate();
    setState(() => _termsError = _terms ? null : termsRequiredMessage);
    if (!valid || !_terms) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final message = await context.read<AuthService>().register(
            companyName: _company.text,
            name: _name.text,
            email: _email.text,
            password: _password.text,
            passwordConfirmation: _confirmation.text,
            termsAccepted: _terms,
          );
      if (mounted) setState(() => _success = message);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_success != null) {
      return AuthLayout(
        showBack: true,
        title: 'Revisa tu correo',
        subtitle: 'Te enviamos un enlace para verificar tu cuenta.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MessageBox(message: _success!, success: true),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Volver a iniciar sesión'),
            ),
          ],
        ),
      );
    }

    return AuthLayout(
      showBack: true,
      title: 'Crear cuenta',
      subtitle: 'Registra tu empresa y crea tu cuenta de administrador en LumaTek.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) MessageBox(message: errorMessage(_error)),
            TextFormField(
              controller: _company,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Nombre de la empresa',
                hintText: 'Ej. Invernaderos del Sur',
                errorText: fieldError(_error, 'company_name'),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Campo obligatorio.' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Nombre del responsable',
                errorText: fieldError(_error, 'name'),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Campo obligatorio.' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Correo electrónico',
                errorText: fieldError(_error, 'email'),
              ),
              validator: (v) => (v == null || !v.contains('@')) ? 'Ingresa un correo válido.' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              obscureText: _obscure,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Contraseña',
                helperText: 'Mín. 8 caracteres, mayúscula, minúscula, número y símbolo.',
                helperMaxLines: 2,
                errorText: fieldError(_error, 'password'),
                suffixIcon: IconButton(
                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: _validatePassword,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _confirmation,
              obscureText: _obscure,
              onFieldSubmitted: (_) => _submit(),
              decoration: const InputDecoration(labelText: 'Confirmar contraseña'),
              validator: (v) => v != _password.text ? 'Las contraseñas no coinciden.' : null,
            ),
            const SizedBox(height: 12),
            TermsCheckbox(
              value: _terms,
              errorText: _termsError ?? fieldError(_error, 'terms_accepted'),
              onChanged: (v) => setState(() {
                _terms = v;
                if (v) _termsError = null;
              }),
            ),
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
      ),
    );
  }
}
