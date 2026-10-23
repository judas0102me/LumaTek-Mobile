import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/lumatek_api.dart';
import '../widgets/alert_tile.dart';
import '../widgets/common.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  /// null = todas
  String? _status = 'active';
  late Future<AlertsResult> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<AlertsResult> _load() => context.read<LumatekApi>().alerts(status: _status);

  Future<void> _reload() async {
    final future = _load();
    setState(() {
      _future = future;
    });
    await future.then((_) {}, onError: (_) {});
  }

  Future<void> _act(AlertItem alert, String action) async {
    final api = context.read<LumatekApi>();
    final ok = await runAction(
      context,
      () => action == 'acknowledge' ? api.acknowledgeAlert(alert.id) : api.resolveAlert(alert.id),
    );
    if (ok) _reload();
  }

  @override
  Widget build(BuildContext context) {
    const filters = {
      'active': 'Activas',
      'acknowledged': 'Atendidas',
      'resolved': 'Resueltas',
      null: 'Todas',
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Alertas')),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final entry in filters.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(entry.value),
                      selected: _status == entry.key,
                      onSelected: (_) {
                        _status = entry.key;
                        _reload();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: AsyncBody<AlertsResult>(
              future: _future,
              onRetry: _reload,
              builder: (context, result) => RefreshIndicator(
                onRefresh: _reload,
                child: result.alerts.isEmpty
                    ? ListView(
                        children: const [
                          EmptyState(icon: Icons.check_circle_outline, message: 'No hay alertas en esta categoría.'),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: result.alerts.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final alert = result.alerts[i];
                          return Card(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                AlertTile(alert: alert),
                                if (alert.status != 'resolved')
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        if (alert.status == 'active')
                                          TextButton(
                                            onPressed: () => _act(alert, 'acknowledge'),
                                            child: const Text('Marcar atendida'),
                                          ),
                                        const SizedBox(width: 8),
                                        FilledButton.tonal(
                                          onPressed: () => _act(alert, 'resolve'),
                                          child: const Text('Resolver'),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
