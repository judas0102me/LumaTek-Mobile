import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/permissions.dart';
import '../../models/models.dart';
import '../../services/lumatek_api.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import '../../widgets/soil_history_card.dart';
import '../dashboard_screen.dart';
import 'greenhouse_form_screen.dart';
import 'zone_detail_screen.dart';

class _GreenhouseData {
  _GreenhouseData(this.greenhouse, this.zones, this.metrics);

  final Greenhouse greenhouse;
  final List<Zone> zones;

  /// Lecturas actuales (vienen del dashboard; null si el invernadero está inactivo).
  final DashboardGreenhouse? metrics;
}

class GreenhouseDetailScreen extends StatefulWidget {
  const GreenhouseDetailScreen({super.key, required this.greenhouseId});

  final int greenhouseId;

  @override
  State<GreenhouseDetailScreen> createState() => _GreenhouseDetailScreenState();
}

class _GreenhouseDetailScreenState extends State<GreenhouseDetailScreen> {
  late Future<_GreenhouseData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_GreenhouseData> _load() async {
    final api = context.read<LumatekApi>();
    final results = await Future.wait([
      api.greenhouse(widget.greenhouseId),
      api.zones(widget.greenhouseId),
      api.dashboard(),
    ]);

    final dashboard = results[2] as DashboardData;
    DashboardGreenhouse? metrics;
    for (final g in dashboard.greenhouses) {
      if (g.id == widget.greenhouseId) metrics = g;
    }

    return _GreenhouseData(results[0] as Greenhouse, results[1] as List<Zone>, metrics);
  }

  Future<void> _reload() async {
    final future = _load();
    setState(() {
      _future = future;
    });
    await future.then((_) {}, onError: (_) {});
  }

  Future<void> _addZone() async {
    final data = await showZoneForm(context);
    if (data == null || !mounted) return;
    final ok = await runAction(
      context,
      () => context.read<LumatekApi>().saveZone(data, greenhouseId: widget.greenhouseId),
    );
    if (ok) _reload();
  }

  Future<void> _irrigateAll(Greenhouse greenhouse) async {
    final data = await showIrrigationForm(
      context,
      title: 'Regar todo el invernadero',
      subtitle: 'Se iniciará un riego manual en todas las zonas activas de ${greenhouse.name}.',
    );
    if (data == null || !mounted) return;
    final ok = await runAction(
      context,
      () => context.read<LumatekApi>().startGreenhouseIrrigation(
            greenhouse.id,
            waterLiters: data.waterLiters,
            notes: data.notes,
          ),
    );
    if (ok) _reload();
  }

  Future<void> _toggleStatus(Greenhouse greenhouse) async {
    final activate = greenhouse.status != 'active';
    final sure = await confirm(
      context,
      title: activate ? 'Activar invernadero' : 'Desactivar invernadero',
      message: activate
          ? '¿Activar ${greenhouse.name}?'
          : '${greenhouse.name} dejará de aparecer en el monitoreo y no se podrá regar. ¿Continuar?',
      confirmLabel: activate ? 'Activar' : 'Desactivar',
    );
    if (!sure || !mounted) return;

    final ok = await runAction(
      context,
      () => context.read<LumatekApi>().setGreenhouseStatus(greenhouse.id, activate),
    );
    if (ok) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return AsyncBody<_GreenhouseData>(
      future: _future,
      onRetry: _reload,
      builder: (context, data) {
        final g = data.greenhouse;
        final active = g.status == 'active';
        // Bloqueado por el plan: se puede consultar, pero sin acciones.
        final restricted = g.planRestricted;
        // El empleado consulta y riega; administrar es solo para administradores.
        final manage = canManage(context) && !restricted;

        return Scaffold(
          appBar: AppBar(
            title: Text(g.name),
            actions: [
              if (manage) IconButton(
                tooltip: 'Editar',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () async {
                  final saved = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (_) => GreenhouseFormScreen(greenhouse: g)),
                  );
                  if (saved == true) _reload();
                },
              ),
              if (manage)
                PopupMenuButton<String>(
                  tooltip: 'Opciones del invernadero',
                  onSelected: (_) => _toggleStatus(g),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'status',
                      child: Text(active ? 'Desactivar invernadero' : 'Activar invernadero'),
                    ),
                  ],
                ),
            ],
          ),
          floatingActionButton: !manage || !active
              ? null
              : FloatingActionButton.extended(
                  onPressed: _addZone,
                  icon: const Icon(Icons.add),
                  label: const Text('Zona'),
                ),
          body: RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              children: [
                if (restricted) const PlanRestrictedNotice(what: 'Este invernadero'),
                if (!active && !restricted)
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: StatusChip(label: 'Inactivo', tone: Tone.neutral),
                    ),
                  ),
                if (data.metrics != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                      child: Row(
                        children: [
                          for (final type in const ['temperature', 'soil_humidity', 'ambient_humidity'])
                            Expanded(child: MetricBox(type: type, metric: data.metrics!.metrics[type])),
                        ],
                      ),
                    ),
                  ),
                // Igual que la web: lecturas de humedad del suelo de las últimas 24 h.
                if (active && !restricted) SoilHistoryCard(greenhouseId: g.id),
                const SectionTitle('Información'),
                Card(
                  child: Column(
                    children: [
                      _InfoRow('Cultivo', g.cropType),
                      _InfoRow('Área', '${formatNumber(g.area, decimals: 0)} m²'),
                      _InfoRow('Ubicación', g.location),
                      _InfoRow('Fecha de siembra', formatDate(g.plantingDate)),
                      _InfoRow('Caudal nominal', '${formatNumber(g.nominalFlow)} L/min'),
                    ],
                  ),
                ),
                const SectionTitle('Umbrales'),
                Card(
                  child: Column(
                    children: [
                      for (final type in const ['temperature', 'soil_humidity', 'ambient_humidity'])
                        _InfoRow(
                          metricLabel(type),
                          _thresholdText(g.threshold(type)),
                          icon: metricIcon(type),
                        ),
                    ],
                  ),
                ),
                if (active && !restricted) ...[
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () => _irrigateAll(g),
                    icon: const Icon(Icons.water_drop_outlined),
                    label: const Text('Regar todo el invernadero'),
                  ),
                ],
                SectionTitle('Zonas (${data.zones.length})'),
                if (data.zones.isEmpty)
                  const EmptyState(
                    icon: Icons.grid_view_rounded,
                    message: 'Este invernadero no tiene zonas. Agrega una con el botón "Zona".',
                  )
                else
                  for (final zone in data.zones) ...[
                    Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: zone.isActive ? LumaColors.greenSoft : const Color(0xFFEEF1EF),
                          child: Icon(
                            Icons.grid_view_rounded,
                            color: zone.isActive ? LumaColors.green : LumaColors.muted,
                          ),
                        ),
                        title: Text(zone.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          '${zone.description ?? 'Sin descripción'}\n'
                          '${zone.devicesCount} dispositivo${zone.devicesCount == 1 ? '' : 's'}',
                        ),
                        isThreeLine: true,
                        trailing: zone.planRestricted
                            ? const PlanRestrictedChip()
                            : zone.isActive
                                ? const Icon(Icons.chevron_right)
                                : const StatusChip(label: 'Inactiva', tone: Tone.neutral),
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ZoneDetailScreen(zone: zone, greenhouseName: g.name),
                            ),
                          );
                          _reload();
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          ),
        );
      },
    );
  }

  String _thresholdText(GreenhouseThreshold? t) {
    if (t == null) return 'Sin configurar';
    return '${formatNumber(t.minValue)} – ${formatNumber(t.maxValue)} ${t.unit}';
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value, {this.icon});

  final String label;
  final String value;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: icon == null ? null : Icon(icon, color: LumaColors.muted, size: 20),
      title: Text(label, style: const TextStyle(color: LumaColors.muted)),
      trailing: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 200),
        child: Text(
          value,
          textAlign: TextAlign.right,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
