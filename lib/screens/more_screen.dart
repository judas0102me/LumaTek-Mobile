import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/terms_checkbox.dart';
import 'history_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import 'subscription_screen.dart';
import 'users_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final user = auth.user;

    void open(Widget screen) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

    return Scaffold(
      appBar: AppBar(title: const Text('Más')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(14),
              leading: CircleAvatar(
                radius: 24,
                backgroundColor: LumaColors.greenSoft,
                child: Text(
                  (user?.name.isNotEmpty ?? false) ? user!.name[0].toUpperCase() : '?',
                  style: const TextStyle(color: LumaColors.green, fontWeight: FontWeight.w800, fontSize: 20),
                ),
              ),
              title: Text(user?.name ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${user?.email ?? ''}\n${user?.isAdmin == true ? 'Administrador' : 'Empleado'}'),
              isThreeLine: true,
            ),
          ),
          const SectionTitle('Monitoreo'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.show_chart),
                  title: const Text('Historial'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => open(const HistoryScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.assessment_outlined),
                  title: const Text('Reportes'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => open(const ReportsScreen()),
                ),
              ],
            ),
          ),
          if (user?.isAdmin == true) ...[
            const SectionTitle('Administración'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.group_outlined),
                    title: const Text('Usuarios'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => open(const UsersScreen()),
                  ),
                  ListTile(
                    leading: const Icon(Icons.settings_outlined),
                    title: const Text('Configuración'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => open(const SettingsScreen()),
                  ),
                  // Solo el propietario puede gestionarla; la pantalla lo explica si no lo es.
                  ListTile(
                    leading: const Icon(Icons.workspace_premium_outlined),
                    title: const Text('Mi suscripción'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => open(const SubscriptionScreen()),
                  ),
                ],
              ),
            ),
          ],
          const SectionTitle('Legal'),
          Card(
            child: ListTile(
              leading: const Icon(Icons.description_outlined),
              title: const Text('Términos y Condiciones'),
              trailing: const Icon(Icons.open_in_new),
              onTap: openTerms,
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: LumaColors.critical),
            onPressed: () async {
              final sure = await confirm(
                context,
                title: 'Cerrar sesión',
                message: '¿Quieres cerrar tu sesión en este dispositivo?',
                confirmLabel: 'Cerrar sesión',
              );
              if (sure) await auth.logout();
            },
            icon: const Icon(Icons.logout),
            label: const Text('Cerrar sesión'),
          ),
          const SizedBox(height: 16),
          Text(
            'Servidor: ${AppConfig.apiUrl}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: LumaColors.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
