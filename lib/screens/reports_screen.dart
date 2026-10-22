import 'dart:io';

import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../models/models.dart';
import '../services/lumatek_api.dart';
import '../theme.dart';
import '../widgets/alert_tile.dart';
import '../widgets/common.dart';
import '../widgets/filters.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  Greenhouse? _greenhouse;
  DateTimeRange _range = lastWeek();
  Future<Report>? _future;
  bool _downloading = false;

  void _generate() {
    final g = _greenhouse;
    if (g == null) return;
    setState(() {
      _future = context.read<LumatekApi>().report(
            greenhouseId: g.id,
            startDate: apiDate(_range.start),
            endDate: apiDate(_range.end),
          );
    });
  }

  /// Descarga el PDF que genera Laravel (dompdf) y lo abre.
  Future<void> _downloadPdf() async {
    final g = _greenhouse;
    if (g == null) return;

    setState(() => _downloading = true);
    try {
      final bytes = await context.read<LumatekApi>().reportPdf(
            greenhouseId: g.id,
            startDate: apiDate(_range.start),
            endDate: apiDate(_range.end),
          );
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/reporte-lumatek-${g.id}-${apiDate(_range.start)}-${apiDate(_range.end)}.pdf',
      );
      await file.writeAsBytes(bytes);

      final result = await OpenFilex.open(file.path, type: 'application/pdf');
      if (result.type != ResultType.done && mounted) {
        showMessage(context, 'No hay una app para abrir PDF en este dispositivo.', error: true);
      }
    } catch (error) {
      if (mounted) showMessage(context, errorMessage(error), error: true);
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reportes')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GreenhouseDropdown(
            value: _greenhouse?.id,
            allowAll: false,
            onChanged: (g) {
              final first = _greenhouse == null;
              _greenhouse = g;
              if (first) {
                _generate();
              } else {
                setState(() {});
              }
            },
          ),
          const SizedBox(height: 14),
          DateRangeButton(range: _range, onChanged: (r) => setState(() => _range = r)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _greenhouse == null ? null : _generate,
                  icon: const Icon(Icons.assessment_outlined),
                  label: const Text('Generar'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _greenhouse == null || _downloading ? null : _downloadPdf,
                  icon: _downloading
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('PDF'),
                ),
              ),
            ],
          ),
          if (_future != null)
            AsyncBody<Report>(
              future: _future!,
              onRetry: _generate,
              builder: (context, report) => _ReportBody(report: report),
            ),
        ],
      ),
    );
  }
}

class _ReportBody extends StatelessWidget {
  const _ReportBody({required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final alerts = report.alertsSummary;
    final irrigation = report.irrigationSummary;
    int n(double? v) => (v ?? 0).toInt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle('Variables · ${report.greenhouseName}'),
        Card(
          child: Column(
            children: [
              for (final m in report.metrics)
                ListTile(
                  title: Text(m.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('${m.total} lecturas'),
                  trailing: Text(
                    'Prom. ${formatValue(m.average, m.unit)}\n'
                    '${formatValue(m.minimum, m.unit)} – ${formatValue(m.maximum, m.unit)}',
                    textAlign: TextAlign.right,
                  ),
                ),
            ],
          ),
        ),
        const SectionTitle('Alertas'),
        Row(
          children: [
            Expanded(child: StatTile(label: 'Total', value: '${n(alerts['total'])}', icon: Icons.notifications)),
            const SizedBox(width: 8),
            Expanded(
              child: StatTile(
                label: 'Activas',
                value: '${n(alerts['active'])}',
                icon: Icons.warning_amber_rounded,
                tone: n(alerts['active']) > 0 ? Tone.critical : Tone.good,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(child: StatTile(label: 'Resueltas', value: '${n(alerts['resolved'])}', icon: Icons.check)),
          ],
        ),
        if (report.recentAlerts.isNotEmpty) ...[
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [for (final a in report.recentAlerts) AlertTile(alert: a, dense: true)],
            ),
          ),
        ],
        const SectionTitle('Riego'),
        Row(
          children: [
            Expanded(child: StatTile(label: 'Riegos', value: '${n(irrigation['total'])}', icon: Icons.water_drop)),
            const SizedBox(width: 8),
            Expanded(
              child: StatTile(
                label: 'Minutos',
                value: '${n(irrigation['total_duration_minutes'])}',
                icon: Icons.timer_outlined,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: StatTile(
                label: 'Litros',
                value: formatNumber(irrigation['total_water_liters'], decimals: 0),
                icon: Icons.opacity,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Periodo: ${report.startDate} a ${report.endDate}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: LumaColors.muted),
        ),
      ],
    );
  }
}
