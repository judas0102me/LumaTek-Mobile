import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../theme.dart';

/// El superadmin no pertenece a una empresa: su panel (empresas, planes y
/// solicitudes Pro) solo existe en la web, así que la app se lo indica.
class PlatformOnlyScreen extends StatelessWidget {
  const PlatformOnlyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.admin_panel_settings_outlined, size: 56, color: LumaColors.green),
                const SizedBox(height: 16),
                Text(
                  'Panel de plataforma',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Text(
                  'Tu cuenta es de administración de la plataforma. Ese panel (empresas, planes y '
                  'solicitudes Pro) solo está disponible en la versión web de LumaTek.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: LumaColors.muted),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: auth.logout,
                  child: const Text('Cerrar sesión'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
