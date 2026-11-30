import 'package:flutter/material.dart';

import '../core/json.dart';
import '../models/models.dart';

/*
|--------------------------------------------------------------------------
| Formularios en hoja inferior
|--------------------------------------------------------------------------
|
| Cada función abre una hoja con el formulario y devuelve los datos
| listos para la API, o null si el usuario canceló.
|
*/

Future<T?> _sheet<T>(BuildContext context, Widget child) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(child: child),
    ),
  );
}

class _SheetForm extends StatefulWidget {
  const _SheetForm({
    required this.title,
    this.subtitle,
    required this.fields,
    required this.onSubmit,
    this.submitLabel = 'Guardar',
  });

  final String title;
  final String? subtitle;
  final List<Widget> Function(void Function(VoidCallback) setState) fields;
  final Object? Function() onSubmit;
  final String submitLabel;

  @override
  State<_SheetForm> createState() => _SheetFormState();
}

class _SheetFormState extends State<_SheetForm> {
  final _key = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
          if (widget.subtitle != null) ...[
            const SizedBox(height: 6),
            Text(widget.subtitle!),
          ],
          const SizedBox(height: 16),
          ...widget.fields(setState).expand((w) => [w, const SizedBox(height: 14)]),
          const SizedBox(height: 6),
          FilledButton(
            onPressed: () {
              if (!_key.currentState!.validate()) return;
              Navigator.of(context).pop(widget.onSubmit());
            },
            child: Text(widget.submitLabel),
          ),
        ],
      ),
    );
  }
}

String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Campo obligatorio.' : null;

String? _optionalNumber(String? v) {
  if (v == null || v.trim().isEmpty) return null;
  final n = double.tryParse(v);
  return (n == null || n < 0) ? 'Ingresa un número válido.' : null;
}

/// Zona: nombre y descripción.
Future<Json?> showZoneForm(BuildContext context, {String? name, String? description}) {
  final nameCtrl = TextEditingController(text: name);
  final descCtrl = TextEditingController(text: description);

  return _sheet<Json>(
    context,
    _SheetForm(
      title: name == null ? 'Nueva zona' : 'Editar zona',
      fields: (_) => [
        TextFormField(
          controller: nameCtrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nombre', hintText: 'Ej. Zona A'),
          validator: _required,
        ),
        TextFormField(
          controller: descCtrl,
          decoration: const InputDecoration(labelText: 'Descripción (opcional)'),
        ),
      ],
      onSubmit: () => {
        'name': nameCtrl.text.trim(),
        'description': descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
      },
    ),
  );
}

/// Placa compatible con el firmware de LumaTek (igual que en la web).
const boardModel = 'esp32_devkit_v1';

/// Dispositivo ESP32. Con [device] edita uno existente.
///
/// Igual que la web: placa ESP32 DevKit V1 por Wi-Fi y el código lo genera
/// el servidor. Al editar un equipo antiguo se conserva su conexión.
Future<Json?> showDeviceForm(BuildContext context, {Device? device}) {
  final nameCtrl = TextEditingController(text: device?.name);
  final intervalCtrl = TextEditingController(text: '${device?.measurementInterval ?? 60}');
  final legacy = device == null || device.connectionType.isEmpty ? 'wifi' : device.connectionType;
  var connection = legacy;

  return _sheet<Json>(
    context,
    _SheetForm(
      title: device == null ? 'Nuevo dispositivo' : 'Editar dispositivo',
      subtitle: device == null
          ? 'ESP32 DevKit V1 · Wi-Fi. LumaTek genera su código al guardarlo.'
          : 'ESP32 DevKit V1 · Código ${device.deviceCode}',
      fields: (setState) => [
        TextFormField(
          controller: nameCtrl,
          autofocus: device == null,
          decoration: const InputDecoration(labelText: 'Nombre', hintText: 'Ej. ESP32 Zona A'),
          validator: _required,
        ),
        TextFormField(
          controller: intervalCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Intervalo de medición (segundos)',
            helperText: 'Cada cuánto mide el ESP32.',
          ),
          validator: (v) {
            final n = int.tryParse(v?.trim() ?? '');
            return (n == null || n < 10 || n > 3600) ? 'Entre 10 y 3600 segundos.' : null;
          },
        ),
        // Un equipo antiguo (Ethernet, LoRa, simulación) puede conservar su conexión
        // o pasarse a Wi-Fi, que es la única que se puede vincular.
        if (legacy != 'wifi')
          DropdownButtonFormField<String>(
            initialValue: connection,
            decoration: const InputDecoration(
              labelText: 'Conexión',
              helperText: 'Solo los equipos Wi-Fi se pueden vincular.',
            ),
            items: [
              DropdownMenuItem(value: legacy, child: Text(connectionName(legacy))),
              const DropdownMenuItem(value: 'wifi', child: Text('Wi-Fi')),
            ],
            onChanged: (v) => setState(() => connection = v ?? connection),
          ),
      ],
      onSubmit: () => {
        'name': nameCtrl.text.trim(),
        'device_type': 'ESP32',
        'connection_type': connection,
        'board_model': boardModel,
        'measurement_interval': int.parse(intervalCtrl.text.trim()),
      },
    ),
  );
}

String connectionName(String type) => switch (type) {
      'wifi' => 'Wi-Fi',
      'ethernet' => 'Ethernet',
      'lora' => 'LoRa',
      'simulation' => 'Simulación',
      _ => type,
    };

/// Hardware de cada medición y sus pines válidos (mismas reglas que el servidor).
String sensorModelFor(String type) => type == 'soil_humidity' ? 'analog_soil' : 'DHT22';

List<int> sensorPinsFor(String model) => model == 'analog_soil' ? const [32, 33, 34, 35, 36, 39] : const [4];

int defaultPinFor(String model) => model == 'analog_soil' ? 34 : 4;

String sensorModelName(String model) => model == 'analog_soil' ? 'Humedad del suelo analógica' : 'DHT22';

/// ¿Ese pin ya lo usa otro sensor del dispositivo? Mismas reglas que el servidor:
/// solo un DHT22 puede compartir GPIO4 entre temperatura y humedad ambiental.
bool pinTaken(int pin, String model, String type, List<Sensor> others) => others.any(
      (o) => o.pin == pin && !(model == 'DHT22' && o.model == 'DHT22' && o.sensorType != type),
    );

/// Número escrito por el usuario (acepta coma decimal); null si no es un número finito.
double? parseNumber(String? text) {
  final n = double.tryParse((text ?? '').trim().replaceAll(',', '.'));
  return n != null && n.isFinite ? n : null;
}

/// Sensor de temperatura, humedad del suelo o humedad ambiental.
/// Con [sensor] edita uno existente. [siblings] son los sensores del mismo
/// dispositivo, para no ofrecer pines que ya están en uso.
///
/// El modelo sale del tipo (DHT22 o suelo analógico) y solo se ofrecen los
/// pines que acepta el servidor. El suelo admite calibración seco/mojado.
Future<Json?> showSensorForm(BuildContext context, {Sensor? sensor, List<Sensor> siblings = const []}) {
  final nameCtrl = TextEditingController(text: sensor?.name);
  final codeCtrl = TextEditingController(text: sensor?.sensorCode);
  final dryCtrl = TextEditingController(text: _plain(sensor?.calibrationDry));
  final wetCtrl = TextEditingController(text: _plain(sensor?.calibrationWet));
  final xCtrl = TextEditingController(text: _plain(sensor?.positionX));
  final yCtrl = TextEditingController(text: _plain(sensor?.positionY));
  final others = siblings.where((o) => o.id != sensor?.id && o.pin != null).toList();
  // Un sensor antiguo sin pin recibe uno al guardarse.
  final assignsPin = sensor != null && sensor.pin == null;
  var type = sensor?.sensorType ?? 'temperature';

  int pickPin(int? current) {
    final model = sensorModelFor(type);
    final pins = sensorPinsFor(model);
    if (current != null && pins.contains(current) && !pinTaken(current, model, type, others)) return current;
    return pins.firstWhere((p) => !pinTaken(p, model, type, others), orElse: () => defaultPinFor(model));
  }

  var pin = pickPin(sensor?.pin);

  String? adc(String? v) {
    final dry = dryCtrl.text.trim();
    final wet = wetCtrl.text.trim();
    if (dry.isEmpty && wet.isEmpty) return null;
    if (dry.isEmpty || wet.isEmpty) return 'Completa seco y mojado, o deja ambos vacíos.';
    final n = parseNumber(v);
    if (n == null || n < 0 || n > 4095) return 'Valor de 0 a 4095.';
    if (parseNumber(dry) == parseNumber(wet)) return 'Seco y mojado deben ser distintos.';
    return null;
  }

  String? position(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final n = parseNumber(v);
    return (n == null || n < 0 || n > 100) ? 'De 0 a 100.' : null;
  }

  return _sheet<Json>(
    context,
    _SheetForm(
      title: sensor == null ? 'Nuevo sensor' : 'Editar sensor',
      subtitle: assignsPin ? 'Este sensor no tenía pin. Se asignará el que elijas abajo.' : null,
      fields: (setState) {
        final model = sensorModelFor(type);
        return [
          DropdownButtonFormField<String>(
            initialValue: type,
            decoration: const InputDecoration(labelText: 'Tipo'),
            items: const [
              DropdownMenuItem(value: 'temperature', child: Text('Temperatura')),
              DropdownMenuItem(value: 'soil_humidity', child: Text('Humedad del suelo')),
              DropdownMenuItem(value: 'ambient_humidity', child: Text('Humedad ambiental')),
            ],
            onChanged: (v) => setState(() {
              type = v ?? type;
              pin = pickPin(pin);
            }),
          ),
          TextFormField(
            controller: nameCtrl,
            decoration: const InputDecoration(labelText: 'Nombre', hintText: 'Ej. Temperatura cama 1'),
            validator: _required,
          ),
          TextFormField(
            controller: codeCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(labelText: 'Código', hintText: 'Ej. TEMP-01'),
            validator: _required,
          ),
          InputDecorator(
            decoration: const InputDecoration(labelText: 'Modelo'),
            child: Text(sensorModelName(model)),
          ),
          DropdownButtonFormField<int>(
            key: ValueKey('pin-$model-$type'),
            initialValue: pin,
            decoration: InputDecoration(
              labelText: 'Pin GPIO',
              helperText: model == 'DHT22' ? 'El DHT22 mide temperatura y humedad en GPIO4.' : null,
            ),
            items: [
              for (final p in sensorPinsFor(model))
                DropdownMenuItem(
                  value: p,
                  enabled: !pinTaken(p, model, type, others),
                  child: Text(pinTaken(p, model, type, others) ? 'GPIO$p (en uso)' : 'GPIO$p'),
                ),
            ],
            validator: (p) =>
                p != null && pinTaken(p, model, type, others) ? 'Ese pin ya lo usa otro sensor del dispositivo.' : null,
            onChanged: (v) => setState(() => pin = v ?? pin),
          ),
          if (model == 'analog_soil') ...[
            TextFormField(
              controller: dryCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Calibración seco (0–4095)',
                helperText: 'Deja ambos vacíos para medir en RAW; completa ambos para porcentajes.',
                helperMaxLines: 2,
              ),
              validator: adc,
            ),
            TextFormField(
              controller: wetCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Calibración mojado (0–4095)'),
              validator: adc,
            ),
          ],
          TextFormField(
            controller: xCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Posición X (%)', hintText: 'Opcional, mapa del invernadero'),
            validator: position,
          ),
          TextFormField(
            controller: yCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Posición Y (%)', hintText: 'Opcional'),
            validator: position,
          ),
        ];
      },
      onSubmit: () {
        final model = sensorModelFor(type);
        final calibrated =
            model == 'analog_soil' && dryCtrl.text.trim().isNotEmpty && wetCtrl.text.trim().isNotEmpty;
        return {
          'name': nameCtrl.text.trim(),
          'sensor_code': codeCtrl.text.trim(),
          'sensor_type': type,
          'model': model,
          'pin': pin,
          'calibration': calibrated
              ? {'dry': _number(dryCtrl.text), 'wet': _number(wetCtrl.text)}
              : null,
          'position_x': parseNumber(xCtrl.text),
          'position_y': parseNumber(yCtrl.text),
        };
      },
    ),
  );
}

/// Texto para un campo numérico: sin ".0" en enteros.
String _plain(double? v) => v == null ? '' : (v == v.roundToDouble() ? v.toInt().toString() : '$v');

num _number(String text) {
  final n = parseNumber(text)!;
  return n == n.roundToDouble() ? n.toInt() : n;
}

final _uuid = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');

/// Vincular / renovar: datos que muestra el ESP32 en la red local (igual que la web).
Future<Json?> showPairingForm(BuildContext context, {required String deviceName}) {
  final idCtrl = TextEditingController();
  final proofCtrl = TextEditingController();

  return _sheet<Json>(
    context,
    _SheetForm(
      title: 'Vincular $deviceName',
      subtitle: 'Escribe el ID del desafío y la prueba privada que muestra el ESP32 en su red local. '
          'No uses su código público.',
      submitLabel: 'Vincular',
      fields: (_) => [
        TextFormField(
          controller: idCtrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'ID del desafío'),
          validator: (v) => _uuid.hasMatch(v?.trim() ?? '') ? null : 'Debe ser el ID que muestra el ESP32 (UUID).',
        ),
        TextFormField(
          controller: proofCtrl,
          decoration: const InputDecoration(labelText: 'Prueba privada'),
          validator: (v) {
            final text = v?.trim() ?? '';
            if (text.isEmpty) return 'Campo obligatorio.';
            return text.length > 100 ? 'Máximo 100 caracteres.' : null;
          },
        ),
      ],
      onSubmit: () => {
        'pairing_id': idCtrl.text.trim(),
        'operator_proof': proofCtrl.text.trim(),
      },
    ),
  );
}

class IrrigationFormData {
  IrrigationFormData(this.waterLiters, this.notes);

  final double? waterLiters;
  final String? notes;
}

/// Litros (opcional) y notas, para iniciar o finalizar un riego.
Future<IrrigationFormData?> showIrrigationForm(
  BuildContext context, {
  required String title,
  String? subtitle,
  String submitLabel = 'Iniciar riego',
  bool askWater = true,
}) {
  final waterCtrl = TextEditingController();
  final notesCtrl = TextEditingController();

  return _sheet<IrrigationFormData>(
    context,
    _SheetForm(
      title: title,
      subtitle: subtitle,
      submitLabel: submitLabel,
      fields: (_) => [
        if (askWater)
          TextFormField(
            controller: waterCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Litros de agua (opcional)'),
            validator: _optionalNumber,
          ),
        TextFormField(
          controller: notesCtrl,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Notas (opcional)'),
        ),
      ],
      onSubmit: () => IrrigationFormData(
        double.tryParse(waterCtrl.text),
        notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
      ),
    ),
  );
}
