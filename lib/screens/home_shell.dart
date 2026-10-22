import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/luma_chat_controller.dart';
import '../services/lumatek_api.dart';

import 'alerts_screen.dart';
import 'dashboard_screen.dart';
import 'greenhouses/greenhouses_screen.dart';
import 'irrigation_screen.dart';
import 'luma_chat_screen.dart';
import 'more_screen.dart';

/// Navegación inferior con las secciones principales.
/// Historial, reportes, usuarios y configuración están en "Más".
/// Luma (el asistente) está disponible desde un botón flotante en todas las pestañas.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  /// La conversación con Luma dura lo que dura la sesión: al cerrar sesión
  /// este widget se destruye y el historial se pierde.
  late final _luma = LumaChatController(context.read<LumatekApi>());

  @override
  void dispose() {
    _luma.dispose();
    super.dispose();
  }

  static const _screens = [
    DashboardScreen(),
    GreenhousesScreen(),
    AlertsScreen(),
    IrrigationScreen(),
    MoreScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      floatingActionButton: LumaButton(
        controller: _luma,
        lift: lumaButtonLift(tabIndex: _index),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.eco_outlined),
            selectedIcon: Icon(Icons.eco),
            label: 'Invernaderos',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_outlined),
            selectedIcon: Icon(Icons.notifications),
            label: 'Alertas',
          ),
          NavigationDestination(
            icon: Icon(Icons.water_drop_outlined),
            selectedIcon: Icon(Icons.water_drop),
            label: 'Riego',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu),
            label: 'Más',
          ),
        ],
      ),
    );
  }
}
