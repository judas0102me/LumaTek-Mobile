import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/json.dart';
import '../../models/models.dart';
import '../../services/lumatek_api.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// Riego automático de una zona (ZoneIrrigationSettingController).
class IrrigationSettingScreen extends StatefulWidget {
  const IrrigationSettingScreen({super.key, required this.zone});

  final Zone zone;

  @override
  State<IrrigationSettingScreen> createState() => _IrrigationSettingScreenState();
}

class _IrrigationSettingScreenState extends State<IrrigationSettingScreen> {
  late Future<IrrigationSetting> _future;

  final _duration = TextEditingController();
  final _cooldown = TextEditingController();
  final _water = TextEditingController();
  bool _automatic = false;
  bool _saving = false;
  bool _filled = false;

  @override
  void initState() {
    super.initState();
    _future = context.read<LumatekApi>().irrigationSetting(widget.zone.id);
  }

  @override
  void dispose() {
    _duration.dispose();
    _cooldown.dispose();
    _water.dispose();
    super.dispose();
  }

  void _fill(IrrigationSetting s) {
    if (_filled) return;
    _filled = true;
    _automatic = s.automaticEnabled;
    _duration.text = '${s.durationMinutes}';
    _cooldown.text = '${s.cooldownMinutes}';
    _water.text = s.waterLiters == null ? '' : formatNumber(s.waterLiters);
  }

  /// Datos del formulario listos para la API, o null si no son válidos.
  Json? _formData() {
    final duration = int.tryParse(_duration.text);
    final cooldown = int.tryParse(_cooldown.text);

    if (duration == null || duration < 1 || duration > 1440) {
      showMessage(context, 'La duración debe ser de 1 a 1440 minutos.', error: true);
      return null;
    }
    if (cooldown == null || cooldown < 1 || cooldown > 10080) {
      showMessage(context, 'La espera debe ser de 1 a 10080 minutos.', error: true);
      return null;
    }

    return {
      'automatic_enabled': _automatic,
      'duration_minutes': duration,
      'cooldown_minutes': cooldown,
      'water_liters': double.tryParse(_water.text),
    };
  }

  Future<void> _save() async {
    final data = _formData();
    if (data == null) return;

    setState(() => _saving = true);
    final ok = await runAction(
      context,
      () => context.read<LumatekApi>().saveIrrigationSetting(widget.zone.id, data),
    );
    if (mounted) setState(() => _saving = false);
    if (ok && mounted) Navigator.of(context).pop();
  }

  /// Igual que en la web: copia esta configuración a todas las zonas activas del invernadero.
  Future<void> _applyToAll() async {
    final data = _formData();
    if (data == null) return;

    final sure = await confirm(
      context,
      title: 'Aplicar a todas las zonas',
      message: '¿Aplicar esta configuración de riego automático a todas las zonas activas del invernadero?',
      confirmLabel: 'Aplicar',
    );
    if (!sure || !mounted) return;

    setState(() => _saving = true);
    final ok = await runAction(
      context,
      () => context.read<LumatekApi>().saveGreenhouseIrrigationSetting(widget.zone.greenhouseId, data),
    );
    if (mounted) setState(() => _saving = false);
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Riego · ${widget.zone.name}')),
      body: AsyncBody<IrrigationSetting>(
        future: _future,
        onRetry: () => setState(() {
          _future = context.read<LumatekApi>().irrigationSetting(widget.zone.id);
        }),
        builder: (context, setting) {
          _fill(setting);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: SwitchListTile(
                  value: _automatic,
                  onChanged: (v) => setState(() => _automatic = v),
                  title: const Text('Riego automático', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    'Se activa cuando la humedad del suelo baja de '
                    '${formatNumber(setting.soilMin)}% (umbral del invernadero).',
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _duration,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Duración del riego (minutos)',
                  helperText: 'De 1 a 1440 minutos.',
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _cooldown,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Espera entre riegos (minutos)',
                  helperText: 'Evita regar varias veces seguidas.',
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _water,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Litros por riego (opcional)'),
              ),
              const SizedBox(height: 10),
              Text(
                'Rango ideal de humedad del suelo: '
                '${formatNumber(setting.soilMin)}% – ${formatNumber(setting.soilMax)}%',
                style: const TextStyle(color: LumaColors.muted),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Guardando...' : 'Guardar'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _saving ? null : _applyToAll,
                icon: const Icon(Icons.select_all),
                label: const Text('Aplicar a todas las zonas'),
              ),
            ],
          );
        },
      ),
    );
  }
}
