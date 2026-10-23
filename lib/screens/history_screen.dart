import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../models/models.dart';
import '../services/lumatek_api.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/filters.dart';

/// Historial de lecturas (con gráfica) y de riegos.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Historial'),
          bottom: const TabBar(tabs: [Tab(text: 'Lecturas'), Tab(text: 'Riegos')]),
        ),
        body: const TabBarView(children: [_ReadingsTab(), _IrrigationsTab()]),
      ),
    );
  }
}

class _ReadingsTab extends StatefulWidget {
  const _ReadingsTab();

  @override
  State<_ReadingsTab> createState() => _ReadingsTabState();
}

class _ReadingsTabState extends State<_ReadingsTab> with AutomaticKeepAliveClientMixin {
  String _metric = 'temperature';
  int? _greenhouseId;
  DateTimeRange _range = lastWeek();
  late Future<HistoryResult> _future;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<HistoryResult> _load() => context.read<LumatekApi>().history(
        metric: _metric,
        greenhouseId: _greenhouseId,
        startDate: apiDate(_range.start),
        endDate: apiDate(_range.end),
      );

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: [
            for (final type in const ['temperature', 'soil_humidity', 'ambient_humidity'])
              ButtonSegment(value: type, icon: Icon(metricIcon(type)), label: Text(_short(type))),
          ],
          selected: {_metric},
          onSelectionChanged: (s) {
            _metric = s.first;
            _reload();
          },
        ),
        const SizedBox(height: 14),
        GreenhouseDropdown(
          value: _greenhouseId,
          onChanged: (g) {
            _greenhouseId = g?.id;
            _reload();
          },
        ),
        const SizedBox(height: 14),
        DateRangeButton(
          range: _range,
          onChanged: (r) {
            _range = r;
            _reload();
          },
        ),
        const SizedBox(height: 8),
        AsyncBody<HistoryResult>(
          future: _future,
          onRetry: _reload,
          builder: (context, result) {
            if (result.readings.isEmpty) {
              return const EmptyState(icon: Icons.show_chart, message: 'No hay lecturas en este periodo.');
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: StatTile(label: 'Mínimo', value: formatValue(result.minimum, result.unit), icon: Icons.south)),
                    const SizedBox(width: 8),
                    Expanded(child: StatTile(label: 'Promedio', value: formatValue(result.average, result.unit), icon: Icons.horizontal_rule)),
                    const SizedBox(width: 8),
                    Expanded(child: StatTile(label: 'Máximo', value: formatValue(result.maximum, result.unit), icon: Icons.north)),
                  ],
                ),
                const SectionTitle('Gráfica'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 20, 20, 8),
                    child: SizedBox(height: 220, child: _HistoryChart(result: result)),
                  ),
                ),
                SectionTitle('Lecturas (${result.total})'),
                Card(
                  child: Column(
                    children: [
                      for (final r in result.readings.reversed.take(50))
                        ListTile(
                          dense: true,
                          title: Text(formatValue(r.value, result.unit),
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${r.sensorName ?? ''} · ${r.zoneName ?? ''}'),
                          trailing: Text(formatDateTime(r.recordedAt),
                              style: const TextStyle(color: LumaColors.muted, fontSize: 12)),
                        ),
                    ],
                  ),
                ),
                if (result.readings.length > 50)
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('Se muestran las 50 lecturas más recientes.',
                        textAlign: TextAlign.center, style: TextStyle(color: LumaColors.muted)),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  String _short(String type) => switch (type) {
        'temperature' => 'Temp.',
        'soil_humidity' => 'Suelo',
        _ => 'Ambiente',
      };
}

class _HistoryChart extends StatelessWidget {
  const _HistoryChart({required this.result});

  final HistoryResult result;

  @override
  Widget build(BuildContext context) {
    final points = result.readings.where((r) => r.recordedAt != null).toList()
      ..sort((a, b) => a.recordedAt!.compareTo(b.recordedAt!));
    final color = Theme.of(context).colorScheme.primary;
    final hourFormat = DateFormat('dd/MM HH:mm', 'es');

    return LineChart(
      LineChartData(
        gridData: const FlGridData(drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          bottomTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) => Text(
                value.toStringAsFixed(0),
                style: const TextStyle(fontSize: 11, color: LumaColors.muted),
              ),
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (spots) => spots
                .map((s) => LineTooltipItem(
                      '${formatValue(s.y, result.unit)}\n${hourFormat.format(points[s.x.toInt()].recordedAt!)}',
                      const TextStyle(color: Colors.white, fontSize: 12),
                    ))
                .toList(),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), points[i].value),
            ],
            isCurved: true,
            color: color,
            barWidth: 2.5,
            dotData: FlDotData(show: points.length <= 30),
            belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.12)),
          ),
        ],
      ),
    );
  }
}

class _IrrigationsTab extends StatefulWidget {
  const _IrrigationsTab();

  @override
  State<_IrrigationsTab> createState() => _IrrigationsTabState();
}

class _IrrigationsTabState extends State<_IrrigationsTab> with AutomaticKeepAliveClientMixin {
  int? _greenhouseId;
  String? _mode;
  DateTimeRange _range = lastWeek();
  late Future<IrrigationHistory> _future;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<IrrigationHistory> _load() => context.read<LumatekApi>().irrigationHistory(
        greenhouseId: _greenhouseId,
        mode: _mode,
        startDate: apiDate(_range.start),
        endDate: apiDate(_range.end),
      );

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<String?>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: null, label: Text('Todos')),
            ButtonSegment(value: 'manual', label: Text('Manual')),
            ButtonSegment(value: 'automatic', label: Text('Automático')),
          ],
          selected: {_mode},
          onSelectionChanged: (s) {
            _mode = s.first;
            _reload();
          },
        ),
        const SizedBox(height: 14),
        GreenhouseDropdown(
          value: _greenhouseId,
          onChanged: (g) {
            _greenhouseId = g?.id;
            _reload();
          },
        ),
        const SizedBox(height: 14),
        DateRangeButton(
          range: _range,
          onChanged: (r) {
            _range = r;
            _reload();
          },
        ),
        const SizedBox(height: 8),
        AsyncBody<IrrigationHistory>(
          future: _future,
          onRetry: _reload,
          builder: (context, history) {
            final s = history.summary;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: StatTile(label: 'Riegos', value: '${(s['total'] ?? 0).toInt()}', icon: Icons.water_drop)),
                    const SizedBox(width: 8),
                    Expanded(child: StatTile(label: 'Completados', value: '${(s['completed'] ?? 0).toInt()}', icon: Icons.check)),
                    const SizedBox(width: 8),
                    Expanded(child: StatTile(label: 'Litros', value: formatNumber(s['total_water_liters'], decimals: 0), icon: Icons.opacity)),
                  ],
                ),
                const SectionTitle('Riegos'),
                if (history.events.isEmpty)
                  const EmptyState(icon: Icons.history, message: 'No hay riegos en este periodo.')
                else
                  Card(
                    child: Column(
                      children: [
                        for (final e in history.events)
                          ListTile(
                            dense: true,
                            leading: Icon(e.mode == 'automatic' ? Icons.autorenew : Icons.touch_app_outlined),
                            title: Text('${e.zoneName ?? ''} · ${e.greenhouseName ?? ''}'),
                            subtitle: Text(
                              '${formatDateTime(e.startedAt)}'
                              '${e.durationMinutes != null ? ' · ${e.durationMinutes} min' : ''}'
                              '${e.waterLiters != null ? ' · ${formatNumber(e.waterLiters)} L' : ''}',
                            ),
                            trailing: StatusChip(label: e.statusLabel, tone: Tone.forIrrigation(e.status)),
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
