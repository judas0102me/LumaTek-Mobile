import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../models/models.dart';
import '../services/lumatek_api.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/forms.dart';

/// Riegos en curso y recientes, con opción de iniciar uno nuevo.
class IrrigationScreen extends StatefulWidget {
  const IrrigationScreen({super.key});

  @override
  State<IrrigationScreen> createState() => _IrrigationScreenState();
}

class _IrrigationScreenState extends State<IrrigationScreen> {
  late Future<List<IrrigationEvent>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<LumatekApi>().irrigationEvents();
  }

  Future<void> _reload() async {
    final future = context.read<LumatekApi>().irrigationEvents();
    setState(() {
      _future = future;
    });
    await future.then((_) {}, onError: (_) {});
  }

  LumatekApi get _api => context.read<LumatekApi>();

  Future<void> _start() async {
    final zone = await showModalBottomSheet<(Zone, String)>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => const _ZonePicker(),
    );
    if (zone == null || !mounted) return;

    final data = await showIrrigationForm(context, title: 'Regar ${zone.$1.name}', subtitle: zone.$2);
    if (data == null || !mounted) return;

    final ok = await runAction(
      context,
      () => _api.startZoneIrrigation(zone.$1.id, waterLiters: data.waterLiters, notes: data.notes),
    );
    if (ok) _reload();
  }

  Future<void> _complete(IrrigationEvent event) async {
    final data = await showIrrigationForm(
      context,
      title: 'Finalizar riego',
      subtitle: '${event.zoneName} · iniciado ${formatDateTime(event.startedAt)}',
      submitLabel: 'Finalizar',
    );
    if (data == null || !mounted) return;
    final ok = await runAction(
      context,
      () => _api.completeIrrigation(event.id, waterLiters: data.waterLiters, notes: data.notes),
    );
    if (ok) _reload();
  }

  Future<void> _cancel(IrrigationEvent event) async {
    final data = await showIrrigationForm(
      context,
      title: 'Cancelar riego',
      subtitle: '${event.zoneName} · iniciado ${formatDateTime(event.startedAt)}',
      submitLabel: 'Cancelar riego',
      askWater: false,
    );
    if (data == null || !mounted) return;
    final ok = await runAction(context, () => _api.cancelIrrigation(event.id, notes: data.notes));
    if (ok) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riego')),
      floatingActionButton: FloatingActionButton.extended(
        // Etiqueta propia: las pestañas del panel viven a la vez (IndexedStack).
        heroTag: 'irrigation-start',
        onPressed: _start,
        icon: const Icon(Icons.water_drop),
        label: const Text('Iniciar riego'),
      ),
      body: AsyncBody<List<IrrigationEvent>>(
        future: _future,
        onRetry: _reload,
        builder: (context, events) {
          final running = events.where((e) => e.isRunning).toList();
          final others = events.where((e) => !e.isRunning).toList();

          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              children: [
                SectionTitle('En curso (${running.length})'),
                if (running.isEmpty)
                  const EmptyState(icon: Icons.water_drop_outlined, message: 'No hay riegos en curso.')
                else
                  for (final e in running) ...[
                    _EventCard(
                      event: e,
                      actions: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(onPressed: () => _cancel(e), child: const Text('Cancelar')),
                          const SizedBox(width: 8),
                          FilledButton.tonal(onPressed: () => _complete(e), child: const Text('Finalizar')),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                const SectionTitle('Recientes'),
                if (others.isEmpty)
                  const EmptyState(icon: Icons.history, message: 'Aún no hay riegos registrados.')
                else
                  for (final e in others) ...[
                    _EventCard(event: e),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event, this.actions});

  final IrrigationEvent event;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final details = [
      if (event.durationMinutes != null) '${event.durationMinutes} min',
      if (event.waterLiters != null) '${formatNumber(event.waterLiters)} L',
      if (event.soilHumidityBefore != null)
        'Suelo: ${formatNumber(event.soilHumidityBefore)}%'
            '${event.soilHumidityAfter != null ? ' → ${formatNumber(event.soilHumidityAfter)}%' : ''}',
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  event.mode == 'automatic' ? Icons.autorenew : Icons.touch_app_outlined,
                  color: LumaColors.muted,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${event.zoneName ?? ''} · ${event.greenhouseName ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                StatusChip(label: event.statusLabel, tone: Tone.forIrrigation(event.status)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${event.modeLabel} · ${formatDateTime(event.startedAt)}'
              '${event.userName != null ? ' · ${event.userName}' : ''}',
              style: const TextStyle(color: LumaColors.muted, fontSize: 13),
            ),
            if (details.isNotEmpty)
              Text(details.join(' · '), style: const TextStyle(fontSize: 13)),
            if (event.notes != null && event.notes!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('“${event.notes}”', style: const TextStyle(fontStyle: FontStyle.italic)),
              ),
            if (actions != null) ...[const SizedBox(height: 8), actions!],
          ],
        ),
      ),
    );
  }
}

/// Lista de invernaderos → zonas activas para elegir dónde regar.
class _ZonePicker extends StatefulWidget {
  const _ZonePicker();

  @override
  State<_ZonePicker> createState() => _ZonePickerState();
}

class _ZonePickerState extends State<_ZonePicker> {
  late final Future<List<(Greenhouse, List<Zone>)>> _future = _load();

  Future<List<(Greenhouse, List<Zone>)>> _load() async {
    final api = context.read<LumatekApi>();
    final greenhouses = (await api.greenhouses()).where((g) => g.status == 'active').toList();
    final zones = await Future.wait(greenhouses.map((g) => api.zones(g.id)));
    return [
      for (var i = 0; i < greenhouses.length; i++)
        (greenhouses[i], zones[i].where((z) => z.isActive).toList()),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.6,
      child: FutureBuilder(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text(errorMessage(snapshot.error)));
          }
          final items = snapshot.data!;
          if (items.every((i) => i.$2.isEmpty)) {
            return const EmptyState(icon: Icons.grid_view_rounded, message: 'No hay zonas activas para regar.');
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text('¿Qué zona quieres regar?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ),
              for (final (greenhouse, zones) in items)
                if (zones.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                    child: Text(greenhouse.name, style: const TextStyle(color: LumaColors.muted)),
                  ),
                  for (final zone in zones)
                    ListTile(
                      leading: const Icon(Icons.grid_view_rounded),
                      title: Text(zone.name),
                      subtitle: zone.description == null ? null : Text(zone.description!),
                      onTap: () => Navigator.of(context).pop((zone, greenhouse.name)),
                    ),
                ],
            ],
          );
        },
      ),
    );
  }
}
