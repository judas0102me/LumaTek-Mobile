import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../models/models.dart';
import '../services/auth_service.dart';
import '../services/lumatek_api.dart';
import '../theme.dart';
import '../widgets/alert_tile.dart';
import '../widgets/common.dart';
import 'greenhouses/greenhouse_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<DashboardData> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<LumatekApi>().dashboard();
  }

  Future<void> _reload() async {
    final future = context.read<LumatekApi>().dashboard();
    setState(() {
      _future = future;
    });
    await future.catchError((_) => DashboardData.fromJson({}));
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().user;

    return Scaffold(
      appBar: AppBar(
        title: Text('Hola, ${user?.name.split(' ').first ?? ''}'),
        actions: [
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh), tooltip: 'Actualizar'),
        ],
      ),
      body: AsyncBody<DashboardData>(
        future: _future,
        onRetry: _reload,
        builder: (context, data) => RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              _SummaryGrid(summary: data.summary),
              const SectionTitle('Invernaderos'),
              if (data.greenhouses.isEmpty)
                const EmptyState(
                  icon: Icons.eco_outlined,
                  message: 'Aún no tienes invernaderos activos. Créalos en la pestaña Invernaderos.',
                )
              else
                for (final g in data.greenhouses) ...[
                  _GreenhouseCard(greenhouse: g, onChanged: _reload),
                  const SizedBox(height: 12),
                ],
              const SectionTitle('Alertas recientes'),
              if (data.recentAlerts.isEmpty)
                const EmptyState(icon: Icons.check_circle_outline, message: 'Sin alertas recientes.')
              else
                Card(
                  child: Column(
                    children: [
                      for (final alert in data.recentAlerts) AlertTile(alert: alert, dense: true),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      StatTile(label: 'Invernaderos', value: '${summary.greenhouses}', icon: Icons.eco),
      StatTile(label: 'Zonas', value: '${summary.zones}', icon: Icons.grid_view_rounded),
      StatTile(label: 'Sensores', value: '${summary.sensors}', icon: Icons.sensors),
      StatTile(
        label: 'Alertas activas',
        value: '${summary.activeAlerts}',
        icon: Icons.warning_amber_rounded,
        tone: summary.activeAlerts > 0 ? Tone.critical : Tone.good,
      ),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.55,
      children: tiles,
    );
  }
}

class _GreenhouseCard extends StatelessWidget {
  const _GreenhouseCard({required this.greenhouse, required this.onChanged});

  final DashboardGreenhouse greenhouse;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => GreenhouseDetailScreen(greenhouseId: greenhouse.id)),
          );
          onChanged();
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          greenhouse.name,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          [greenhouse.cropType, greenhouse.location]
                              .whereType<String>()
                              .join(' · '),
                          style: const TextStyle(color: LumaColors.muted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  if (greenhouse.activeAlerts > 0)
                    StatusChip(
                      label: '${greenhouse.activeAlerts} alerta${greenhouse.activeAlerts == 1 ? '' : 's'}',
                      tone: Tone.critical,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (final type in const ['temperature', 'soil_humidity', 'ambient_humidity'])
                    Expanded(child: MetricBox(type: type, metric: greenhouse.metrics[type])),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Valor actual de una variable, con su estado.
class MetricBox extends StatelessWidget {
  const MetricBox({super.key, required this.type, required this.metric});

  final String type;
  final Metric? metric;

  @override
  Widget build(BuildContext context) {
    final m = metric;
    final tone = Tone.forMetric(m?.status ?? 'no_data');
    final disconnected = m?.connectionStatus == 'disconnected';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          Icon(metricIcon(type), color: tone.colors.$1),
          const SizedBox(height: 4),
          Text(
            formatValue(m?.value, m?.unit),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          Text(
            metricLabel(type),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: LumaColors.muted),
          ),
          const SizedBox(height: 6),
          StatusChip(
            label: disconnected ? 'Sin conexión' : (m?.statusLabel ?? 'Sin datos'),
            tone: disconnected ? Tone.neutral : tone,
          ),
        ],
      ),
    );
  }
}
