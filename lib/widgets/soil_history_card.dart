import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../models/models.dart';
import '../services/lumatek_api.dart';
import '../theme.dart';
import 'common.dart';

/// Humedad del suelo de las últimas 24 horas de un invernadero, en lista
/// (igual que en la web): la más reciente primero.
class SoilHistoryCard extends StatefulWidget {
  const SoilHistoryCard({super.key, required this.greenhouseId});

  final int greenhouseId;

  /// Lecturas visibles antes de "Ver todas".
  static const preview = 5;

  @override
  State<SoilHistoryCard> createState() => _SoilHistoryCardState();
}

class _SoilHistoryCardState extends State<SoilHistoryCard> {
  late Future<SoilHistory> _future = _load();
  bool _showAll = false;

  Future<SoilHistory> _load() => context.read<LumatekApi>().soilHistory(widget.greenhouseId);

  void _reload() {
    final future = _load();
    setState(() {
      _future = future;
    });
    // Mismo patrón que las pantallas: el error lo muestra FutureBuilder; esto evita
    // que se reporte como no manejado si llega antes del siguiente cuadro.
    future.then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Humedad del suelo · últimas 24 h'),
        Card(
          child: FutureBuilder<SoilHistory>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(errorMessage(snapshot.error), textAlign: TextAlign.center),
                      const SizedBox(height: 8),
                      TextButton(onPressed: _reload, child: const Text('Reintentar')),
                    ],
                  ),
                );
              }
              return _content(snapshot.data!);
            },
          ),
        ),
      ],
    );
  }

  Widget _content(SoilHistory history) {
    if (!history.hasSensor) {
      return const _Message('Este invernadero no tiene sensor de humedad del suelo.');
    }

    final readings = history.newestFirst;
    final visible = _showAll ? readings : readings.take(SoilHistoryCard.preview).toList();
    final time = DateFormat('HH:mm', 'es');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          dense: true,
          leading: const Icon(Icons.water_drop_outlined, color: LumaColors.green),
          title: Text(history.sensorName ?? 'Sensor de humedad del suelo'),
          trailing: Text(
            '${history.totalReadings} lectura${history.totalReadings == 1 ? '' : 's'}',
            style: const TextStyle(color: LumaColors.muted),
          ),
        ),
        const Divider(height: 1),
        if (readings.isEmpty)
          const _Message('No hay lecturas registradas en las últimas 24 horas.')
        else ...[
          for (final reading in visible)
            ListTile(
              dense: true,
              title: Text(reading.recordedAt == null ? '—' : time.format(reading.recordedAt!)),
              subtitle: Text(formatDate(reading.recordedAt)),
              trailing: Text(
                '${formatNumber(reading.humidity)} %',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          if (readings.length > SoilHistoryCard.preview)
            TextButton(
              onPressed: () => setState(() => _showAll = !_showAll),
              child: Text(_showAll ? 'Ver menos' : 'Ver todas (${readings.length})'),
            ),
        ],
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: LumaColors.muted)),
      );
}
