import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/json.dart';
import '../models/models.dart';
import '../services/lumatek_api.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Usuarios de la empresa (solo administradores).
class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  late Future<List<CompanyUser>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<LumatekApi>().users();
  }

  Future<void> _reload() async {
    final future = context.read<LumatekApi>().users();
    setState(() {
      _future = future;
    });
    await future.then((_) {}, onError: (_) {});
  }

  Future<void> _edit([CompanyUser? user]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _UserForm(user: user),
    );
    if (saved == true) _reload();
  }

  Future<void> _toggle(CompanyUser user) async {
    final activate = !user.isActive;
    final sure = await confirm(
      context,
      title: activate ? 'Activar usuario' : 'Desactivar usuario',
      message: activate
          ? '${user.name} podrá volver a iniciar sesión.'
          : '${user.name} ya no podrá iniciar sesión.',
    );
    if (!sure || !mounted) return;
    final ok = await runAction(context, () => context.read<LumatekApi>().setUserStatus(user.id, activate));
    if (ok) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Usuarios')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Nuevo'),
      ),
      body: AsyncBody<List<CompanyUser>>(
        future: _future,
        onRetry: _reload,
        builder: (context, users) => RefreshIndicator(
          onRefresh: _reload,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
            itemCount: users.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final u = users[i];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: u.isActive ? LumaColors.greenSoft : const Color(0xFFEEF1EF),
                    child: Text(
                      u.name.isEmpty ? '?' : u.name[0].toUpperCase(),
                      style: TextStyle(
                        color: u.isActive ? LumaColors.green : LumaColors.muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  title: Text(
                    '${u.name}${u.isCurrentUser ? ' (tú)' : ''}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${u.email}\n${u.roleLabel}${u.isCompanyOwner ? ' · Propietario' : ''}'
                    '${u.emailVerified ? '' : ' · Sin verificar'}'
                    // No puede iniciar sesión hasta que el plan lo permita.
                    '${u.planRestricted ? ' · Restringido por el plan' : ''}',
                  ),
                  isThreeLine: true,
                  trailing: u.canManage
                      ? PopupMenuButton<String>(
                          onSelected: (v) => v == 'edit' ? _edit(u) : _toggle(u),
                          itemBuilder: (_) => [
                            const PopupMenuItem(value: 'edit', child: Text('Editar')),
                            PopupMenuItem(
                              value: 'status',
                              child: Text(u.isActive ? 'Desactivar' : 'Activar'),
                            ),
                          ],
                        )
                      : (u.isActive ? null : const StatusChip(label: 'Inactivo', tone: Tone.neutral)),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _UserForm extends StatefulWidget {
  const _UserForm({this.user});

  final CompanyUser? user;

  @override
  State<_UserForm> createState() => _UserFormState();
}

class _UserFormState extends State<_UserForm> {
  final _key = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user?.name);
  late final _email = TextEditingController(text: widget.user?.email);
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  late String _role = widget.user?.role ?? 'employee';
  bool _saving = false;
  Object? _error;

  bool get _editing => widget.user != null;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final Json data = {
      'name': _name.text.trim(),
      'email': _email.text.trim(),
      'role': _role,
      if (!_editing) ...{
        'password': _password.text,
        // El servidor exige la confirmación (regla "confirmed"), igual que en la web.
        'password_confirmation': _confirmation.text,
      },
    };

    try {
      final message = await context.read<LumatekApi>().saveUser(data, id: widget.user?.id);
      if (!mounted) return;
      showMessage(context, message);
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Form(
          key: _key,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_editing ? 'Editar usuario' : 'Nuevo usuario', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              if (_error != null) MessageBox(message: errorMessage(_error)),
              TextFormField(
                controller: _name,
                decoration: InputDecoration(labelText: 'Nombre', errorText: fieldError(_error, 'name')),
                validator: (v) => (v == null || v.trim().length < 3) ? 'Mínimo 3 caracteres.' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(labelText: 'Correo', errorText: fieldError(_error, 'email')),
                validator: (v) => (v == null || !v.contains('@')) ? 'Ingresa un correo válido.' : null,
              ),
              if (!_editing) ...[
                const SizedBox(height: 14),
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Contraseña temporal',
                    errorText: fieldError(_error, 'password'),
                  ),
                  validator: (v) => (v == null || v.length < 8) ? 'Mínimo 8 caracteres.' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _confirmation,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Confirmar contraseña'),
                  validator: (v) => v != _password.text ? 'Las contraseñas no coinciden.' : null,
                ),
              ],
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _role,
                decoration: const InputDecoration(labelText: 'Rol'),
                items: const [
                  DropdownMenuItem(value: 'employee', child: Text('Empleado')),
                  DropdownMenuItem(value: 'company_admin', child: Text('Administrador')),
                ],
                onChanged: (v) => setState(() => _role = v ?? _role),
              ),
              if (!_editing)
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Text(
                    'Se enviará un correo para que el usuario verifique su cuenta.',
                    style: TextStyle(color: LumaColors.muted),
                  ),
                ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Guardando...' : 'Guardar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
