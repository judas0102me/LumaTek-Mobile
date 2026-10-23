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

/// Dispositivo (ESP32, etc.). Con [device] edita uno existente.
Future<Json?> showDeviceForm(BuildContext context, {Device? device}) {
  final nameCtrl = TextEditingController(text: device?.name);
  final codeCtrl = TextEditingController(text: device?.deviceCode);
  final typeCtrl = TextEditingController(text: device?.deviceType ?? 'esp32');
  var connection = device?.connectionType ?? 'wifi';

  return _sheet<Json>(
    context,
    _SheetForm(
      title: device == null ? 'Nuevo dispositivo' : 'Editar dispositivo',
      fields: (setState) => [
        TextFormField(
          controller: nameCtrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nombre', hintText: 'Ej. ESP32 Zona A'),
          validator: _required,
        ),
        TextFormField(
          controller: codeCtrl,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(labelText: 'Código', hintText: 'Ej. ESP32-A1'),
          validator: _required,
        ),
        TextFormField(
          controller: typeCtrl,
          decoration: const InputDecoration(labelText: 'Tipo de dispositivo'),
          validator: _required,
        ),
        DropdownButtonFormField<String>(
          initialValue: connection,
          decoration: const InputDecoration(labelText: 'Conexión'),
          items: const [
            DropdownMenuItem(value: 'wifi', child: Text('Wi-Fi')),
            DropdownMenuItem(value: 'ethernet', child: Text('Ethernet')),
            DropdownMenuItem(value: 'lora', child: Text('LoRa')),
            DropdownMenuItem(value: 'simulation', child: Text('Simulación')),
          ],
          onChanged: (v) => setState(() => connection = v ?? connection),
        ),
      ],
      onSubmit: () => {
        'name': nameCtrl.text.trim(),
        'device_code': codeCtrl.text.trim(),
        'device_type': typeCtrl.text.trim(),
        'connection_type': connection,
      },
    ),
  );
}

/// Sensor de temperatura, humedad del suelo o humedad ambiental.
/// Con [sensor] edita uno existente y conserva su modelo y posición.
Future<Json?> showSensorForm(BuildContext context, {Sensor? sensor}) {
  final nameCtrl = TextEditingController(text: sensor?.name);
  final codeCtrl = TextEditingController(text: sensor?.sensorCode);
  var type = sensor?.sensorType ?? 'temperature';

  return _sheet<Json>(
    context,
    _SheetForm(
      title: sensor == null ? 'Nuevo sensor' : 'Editar sensor',
      fields: (setState) => [
        DropdownButtonFormField<String>(
          initialValue: type,
          decoration: const InputDecoration(labelText: 'Tipo'),
          items: const [
            DropdownMenuItem(value: 'temperature', child: Text('Temperatura')),
            DropdownMenuItem(value: 'soil_humidity', child: Text('Humedad del suelo')),
            DropdownMenuItem(value: 'ambient_humidity', child: Text('Humedad ambiental')),
          ],
          onChanged: (v) => setState(() => type = v ?? type),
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
      ],
      onSubmit: () => {
        'name': nameCtrl.text.trim(),
        'sensor_code': codeCtrl.text.trim(),
        'sensor_type': type,
        // El backend borra estos datos si no se envían.
        if (sensor != null) ...{
          'model': sensor.model,
          'position_x': sensor.positionX,
          'position_y': sensor.positionY,
        },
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
