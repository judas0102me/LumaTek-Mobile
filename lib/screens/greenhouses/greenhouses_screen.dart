import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/permissions.dart';
import '../../models/models.dart';
import '../../services/lumatek_api.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'greenhouse_detail_screen.dart';
import 'greenhouse_form_screen.dart';

class GreenhousesScreen extends StatefulWidget {
  const GreenhousesScreen({super.key});

  @override
  State<GreenhousesScreen> createState() => _GreenhousesScreenState();
}

class _GreenhousesScreenState extends State<GreenhousesScreen> {
  late Future<List<Greenhouse>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<LumatekApi>().greenhouses();
  }

  Future<void> _reload() async {
    final future = context.read<LumatekApi>().greenhouses();
    setState(() {
      _future = future;
    });
    await future.catchError((_) => <Greenhouse>[]);
  }

  Future<void> _create() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const GreenhouseFormScreen()),
    );
    if (saved == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final manage = canManage(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Invernaderos')),
      // Registrar invernaderos es solo para administradores (igual que la web).
      floatingActionButton: !manage
          ? null
          : FloatingActionButton.extended(
              // Etiqueta propia: las pestañas del panel viven a la vez (IndexedStack).
              heroTag: 'greenhouses-new',
              onPressed: _create,
              icon: const Icon(Icons.add),
              label: const Text('Nuevo'),
            ),
      body: AsyncBody<List<Greenhouse>>(
        future: _future,
        onRetry: _reload,
        builder: (context, greenhouses) => RefreshIndicator(
          onRefresh: _reload,
          child: greenhouses.isEmpty
              ? ListView(
                  children: [
                    EmptyState(
                      icon: Icons.eco_outlined,
                      message: manage
                          ? 'Aún no tienes invernaderos. Presiona "Nuevo" para registrar el primero.'
                          : 'Aún no hay invernaderos registrados.',
                    ),
                  ],
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: greenhouses.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final g = greenhouses[i];
                    return Card(
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: const CircleAvatar(
                          backgroundColor: LumaColors.greenSoft,
                          child: Icon(Icons.eco, color: LumaColors.green),
                        ),
                        title: Text(g.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          '${g.cropType} · ${formatNumber(g.area, decimals: 0)} m²\n${g.location}',
                        ),
                        isThreeLine: true,
                        trailing: g.planRestricted
                            ? const PlanRestrictedChip()
                            : g.status == 'active'
                                ? const Icon(Icons.chevron_right)
                                : const StatusChip(label: 'Inactivo', tone: Tone.neutral),
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => GreenhouseDetailScreen(greenhouseId: g.id),
                            ),
                          );
                          _reload();
                        },
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
