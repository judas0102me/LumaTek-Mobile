import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/permissions.dart';
import '../../models/models.dart';
import '../../services/lumatek_api.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/forms.dart';
import 'irrigation_setting_screen.dart';

class _DeviceWithSensors {
  _DeviceWithSensors(this.device, this.sensors);

  final Device device;
  final List<Sensor> sensors;
}

/// Zona: dispositivos con sus sensores, lecturas actuales y riego.
class ZoneDetailScreen extends StatefulWidget {
  const ZoneDetailScreen({super.key, required this.zone, required this.greenhouseName});

  final Zone zone;
  final String greenhouseName;

  @override
  State<ZoneDetailScreen> createState() => _ZoneDetailScreenState();
}

class _ZoneDetailScreenState extends State<ZoneDetailScreen> {
  late Zone _zone = widget.zone;
  late Future<List<_DeviceWithSensors>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<_DeviceWithSensors>> _load() async {
    final api = context.read<LumatekApi>();
    final devices = await api.devices(_zone.id);
    final sensors = await Future.wait(devices.map((d) => api.sensors(d.id)));
    return [
      for (var i = 0; i < devices.length; i++) _DeviceWithSensors(devices[i], sensors[i]),
    ];
  }

  Future<void> _reload() async {
    final future = _load();
    setState(() {
      _future = future;
    });
    await future.then((_) {}, onError: (_) {});
  }

  LumatekApi get _api => context.read<LumatekApi>();

  Future<void> _editZone() async {
    final data = await showZoneForm(context, name: _zone.name, description: _zone.description);
    if (data == null || !mounted) return;
    final ok = await runAction(context, () => _api.saveZone(data, zoneId: _zone.id));
    if (ok) {
      setState(() {
        _zone = Zone(
          id: _zone.id,
          greenhouseId: _zone.greenhouseId,
          name: data['name'] as String,
          description: data['description'] as String?,
          status: _zone.status,
          planRestricted: _zone.planRestricted,
          devicesCount: _zone.devicesCount,
        );
      });
    }
  }

  Future<void> _toggleZone() async {
    final activate = !_zone.isActive;
    final sure = await confirm(
      context,
      title: activate ? 'Activar zona' : 'Desactivar zona',
      message: activate
          ? '¿Activar ${_zone.name}?'
          : 'La zona dejará de aparecer en el monitoreo. ¿Continuar?',
    );
    if (!sure || !mounted) return;

    final ok = await runAction(context, () => _api.setZoneStatus(_zone.id, activate));
    if (ok && mounted) Navigator.of(context).pop();
  }

  Future<void> _addDevice() async {
    final data = await showDeviceForm(context);
    if (data == null || !mounted) return;
    final ok = await runAction(context, () => _api.createDevice(_zone.id, data));
    if (ok) _reload();
  }

  Future<void> _editDevice(Device device) async {
    final data = await showDeviceForm(context, device: device);
    if (data == null || !mounted) return;
    final ok = await runAction(context, () => _api.updateDevice(device.id, data));
    if (ok) _reload();
  }

  Future<void> _editSensor(Sensor sensor, List<Sensor> siblings) async {
    final data = await showSensorForm(context, sensor: sensor, siblings: siblings);
    if (data == null || !mounted) return;
    final ok = await runAction(context, () => _api.updateSensor(sensor.id, data));
    if (ok) _reload();
  }

  Future<void> _addSensor(Device device, List<Sensor> siblings) async {
    final data = await showSensorForm(context, siblings: siblings);
    if (data == null || !mounted) return;
    final ok = await runAction(context, () => _api.createSensor(device.id, data));
    if (ok) _reload();
  }

  Future<void> _pair(Device device) async {
    final data = await showPairingForm(context, deviceName: device.name);
    if (data == null || !mounted) return;
    final ok = await runAction(
      context,
      () => _api.approvePairing(
        device.id,
        pairingId: data['pairing_id'] as String,
        operatorProof: data['operator_proof'] as String,
      ),
    );
    if (ok) _reload();
  }

  Future<void> _revoke(Device device) async {
    final sure = await confirm(
      context,
      title: 'Revocar vinculación',
      message: '¿Revocar la credencial de ${device.name} y cancelar vinculaciones pendientes? '
          'Para renovarla hará falta otro desafío del ESP32.',
      confirmLabel: 'Revocar',
    );
    if (!sure || !mounted) return;
    final ok = await runAction(context, () => _api.revokePairing(device.id));
    if (ok) _reload();
  }

  Future<void> _irrigate() async {
    final data = await showIrrigationForm(
      context,
      title: 'Regar ${_zone.name}',
      subtitle: 'Se iniciará un riego manual. Después podrás finalizarlo desde la pestaña Riego.',
    );
    if (data == null || !mounted) return;
    await runAction(
      context,
      () => _api.startZoneIrrigation(_zone.id, waterLiters: data.waterLiters, notes: data.notes),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Zona bloqueada por el plan: se puede consultar, pero sin acciones.
    final restricted = _zone.planRestricted;
    // El empleado consulta y riega; administrar es solo para administradores.
    final manage = canManage(context) && !restricted;

    return Scaffold(
      appBar: AppBar(
        title: Text(_zone.name),
        actions: [
          if (manage) PopupMenuButton<String>(
            onSelected: (value) => switch (value) {
              'edit' => _editZone(),
              'status' => _toggleZone(),
              _ => null,
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('Editar zona')),
              PopupMenuItem(
                value: 'status',
                child: Text(_zone.isActive ? 'Desactivar zona' : 'Activar zona'),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: !manage
          ? null
          : FloatingActionButton.extended(
              onPressed: _addDevice,
              icon: const Icon(Icons.add),
              label: const Text('Dispositivo'),
            ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
          children: [
            Text(
              '${widget.greenhouseName}${_zone.description != null ? ' · ${_zone.description}' : ''}',
              style: const TextStyle(color: LumaColors.muted),
            ),
            const SizedBox(height: 16),
            if (restricted) const PlanRestrictedNotice(what: 'Esta zona'),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _zone.isActive && !restricted ? _irrigate : null,
                    icon: const Icon(Icons.water_drop),
                    label: const Text('Regar'),
                  ),
                ),
                if (canManage(context)) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: restricted
                          ? null
                          : () => Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => IrrigationSettingScreen(zone: _zone)),
                              ),
                      icon: const Icon(Icons.tune),
                      label: const Text('Riego auto.'),
                    ),
                  ),
                ],
              ],
            ),
            const SectionTitle('Dispositivos y sensores'),
            AsyncBody<List<_DeviceWithSensors>>(
              future: _future,
              onRetry: _reload,
              builder: (context, items) {
                if (items.isEmpty) {
                  return EmptyState(
                    icon: Icons.memory,
                    message: manage
                        ? 'Esta zona no tiene dispositivos. Agrega uno con el botón "Dispositivo".'
                        : 'Esta zona no tiene dispositivos.',
                  );
                }
                return Column(
                  children: [
                    for (final item in items) ...[
                      _DeviceCard(
                        item: item,
                        readOnly: !manage,
                        onEdit: () => _editDevice(item.device),
                        onPair: () => _pair(item.device),
                        onRevoke: () => _revoke(item.device),
                        onEditSensor: (sensor) => _editSensor(sensor, item.sensors),
                        onAddSensor: () => _addSensor(item.device, item.sensors),
                        onToggle: () async {
                          final ok = await runAction(
                            context,
                            () => _api.setDeviceStatus(item.device.id, !item.device.isActive),
                          );
                          if (ok) _reload();
                        },
                        onToggleSensor: (sensor) async {
                          final ok = await runAction(
                            context,
                            () => _api.setSensorStatus(sensor.id, !sensor.isActive),
                          );
                          if (ok) _reload();
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.item,
    required this.readOnly,
    required this.onEdit,
    required this.onPair,
    required this.onRevoke,
    required this.onEditSensor,
    required this.onAddSensor,
    required this.onToggle,
    required this.onToggleSensor,
  });

  final _DeviceWithSensors item;

  /// Zona restringida por el plan, o usuario empleado: sin acciones.
  final bool readOnly;
  final VoidCallback onEdit;
  final VoidCallback onPair;
  final VoidCallback onRevoke;
  final void Function(Sensor) onEditSensor;
  final VoidCallback onAddSensor;
  final VoidCallback onToggle;
  final void Function(Sensor) onToggleSensor;

  @override
  Widget build(BuildContext context) {
    final d = item.device;

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            leading: Icon(Icons.memory, color: d.isActive ? LumaColors.green : LumaColors.muted),
            title: Text(d.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(
              '${d.connectionLabel ?? connectionName(d.connectionType)} · cada ${d.measurementInterval} s\n'
              '${d.deviceCode} · última conexión: ${timeAgo(d.lastConnectionAt)}',
            ),
            isThreeLine: true,
            trailing: readOnly ? null : PopupMenuButton<String>(
              tooltip: 'Opciones del dispositivo',
              onSelected: (v) => switch (v) {
                'edit' => onEdit(),
                'sensor' => onAddSensor(),
                'pair' => onPair(),
                'revoke' => onRevoke(),
                _ => onToggle(),
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'edit', child: Text('Editar dispositivo')),
                const PopupMenuItem(value: 'sensor', child: Text('Agregar sensor')),
                // El servidor solo vincula ESP32 activos por Wi-Fi.
                if (d.connectionType == 'wifi' && d.isActive)
                  const PopupMenuItem(value: 'pair', child: Text('Vincular / renovar'))
                else
                  PopupMenuItem(
                    enabled: false,
                    child: Text(d.isActive ? 'Para vincular, cámbialo a Wi-Fi' : 'Actívalo para vincularlo'),
                  ),
                const PopupMenuItem(value: 'revoke', child: Text('Revocar vinculación')),
                PopupMenuItem(
                  value: 'status',
                  child: Text(d.isActive ? 'Desactivar dispositivo' : 'Activar dispositivo'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (item.sensors.isEmpty && !readOnly)
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextButton.icon(
                onPressed: onAddSensor,
                icon: const Icon(Icons.add),
                label: const Text('Agregar sensor'),
              ),
            )
          else
            for (final s in item.sensors)
              ListTile(
                dense: true,
                leading: Icon(metricIcon(s.sensorType), color: s.isActive ? null : LumaColors.muted),
                title: Text(s.name),
                subtitle: Text('${s.sensorCode} · ${timeAgo(s.latestAt)}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (s.planRestricted)
                      const PlanRestrictedChip()
                    else if (s.isActive)
                      Text(
                        formatValue(s.latestValue, s.unit),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                      )
                    else
                      const StatusChip(label: 'Inactivo', tone: Tone.neutral),
                    if (!readOnly && !s.planRestricted) PopupMenuButton<String>(
                      tooltip: 'Opciones del sensor',
                      onSelected: (v) => v == 'edit' ? onEditSensor(s) : onToggleSensor(s),
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'edit', child: Text('Editar sensor')),
                        PopupMenuItem(
                          value: 'status',
                          child: Text(s.isActive ? 'Desactivar sensor' : 'Activar sensor'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
