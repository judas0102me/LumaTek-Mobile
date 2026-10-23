import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/lumatek_api.dart';
import '../widgets/common.dart';

/// Datos de la empresa (solo administradores).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Future<Company> _future;
  final _key = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _legalName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  bool _filled = false;
  bool _saving = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _future = context.read<LumatekApi>().company();
  }

  @override
  void dispose() {
    for (final c in [_name, _legalName, _email, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(Company c) {
    if (_filled) return;
    _filled = true;
    _name.text = c.name;
    _legalName.text = c.legalName ?? '';
    _email.text = c.email;
    _phone.text = c.phone ?? '';
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    String? optional(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

    try {
      final message = await context.read<LumatekApi>().saveCompany({
        'name': _name.text.trim(),
        'legal_name': optional(_legalName),
        'email': _email.text.trim(),
        'phone': optional(_phone),
      });
      if (mounted) showMessage(context, message);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: AsyncBody<Company>(
        future: _future,
        onRetry: () => setState(() {
          _future = context.read<LumatekApi>().company();
        }),
        builder: (context, company) {
          _fill(company);
          return Form(
            key: _key,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const SectionTitle('Datos de la empresa'),
                if (_error != null) MessageBox(message: errorMessage(_error)),
                TextFormField(
                  controller: _name,
                  decoration: InputDecoration(labelText: 'Nombre comercial', errorText: fieldError(_error, 'name')),
                  validator: (v) => (v == null || v.trim().length < 3) ? 'Mínimo 3 caracteres.' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _legalName,
                  decoration: InputDecoration(
                    labelText: 'Razón social (opcional)',
                    errorText: fieldError(_error, 'legal_name'),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(labelText: 'Correo de contacto', errorText: fieldError(_error, 'email')),
                  validator: (v) => (v == null || !v.contains('@')) ? 'Ingresa un correo válido.' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: 'Teléfono (opcional)', errorText: fieldError(_error, 'phone')),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Guardando...' : 'Guardar cambios'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
