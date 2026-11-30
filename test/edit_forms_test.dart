// Formularios de dispositivo y sensor en modo edición: llegan prellenados y no
// borran los datos que la app no edita (modelo y posición del sensor en el mapa web).

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumatek_mobile/core/json.dart';
import 'package:lumatek_mobile/models/models.dart';
import 'package:lumatek_mobile/widgets/forms.dart';

Json first(String fixture) =>
    asList((jsonDecode(File('test/fixtures/$fixture.json').readAsStringSync()) as Json)['data']).first;

/// Abre el formulario con un botón y devuelve lo que entrega al guardar.
Future<Json?> submit(WidgetTester tester, Future<Json?> Function(BuildContext) open, {String? newName}) async {
  Json? result;
  // Los formularios de sensor son largos: pantalla alta como la de un teléfono.
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(onPressed: () async => result = await open(context), child: const Text('abrir')),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  if (newName != null) {
    await tester.enterText(find.widgetWithText(TextFormField, 'Nombre'), newName);
  }
  final save = find.widgetWithText(FilledButton, 'Guardar');
  await tester.ensureVisible(save);
  await tester.tap(save);
  await tester.pumpAndSettle();
  return result;
}

void main() {
  testWidgets('editar dispositivo: prellenado con sus datos', (tester) async {
    final device = Device.fromJson(first('devices'));

    final data = await submit(tester, (c) => showDeviceForm(c, device: device), newName: 'ESP32 renombrado');

    // El código lo genera el servidor; el tipo se normaliza a ESP32 y se conserva la conexión.
    expect(data, {
      'name': 'ESP32 renombrado',
      'device_type': 'ESP32',
      'connection_type': device.connectionType,
      'board_model': 'esp32_devkit_v1',
      'measurement_interval': 60,
    });
  });

  testWidgets('editar sensor: conserva modelo, pin y posición', (tester) async {
    final sensor = Sensor.fromJson({...first('sensors'), 'model': 'DHT22', 'position_x': '12.50', 'position_y': 40});

    final data = await submit(tester, (c) => showSensorForm(c, sensor: sensor), newName: 'Suelo renombrado');

    expect(data, {
      'name': 'Suelo renombrado',
      'sensor_code': sensor.sensorCode,
      'sensor_type': sensor.sensorType,
      'model': 'DHT22',
      'pin': 4,
      'calibration': null,
      'position_x': 12.5,
      'position_y': 40.0,
    });
  });

  testWidgets('los formularios de alta siguen vacíos', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(onPressed: () => showSensorForm(context), child: const Text('abrir')),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Nuevo sensor'), findsOneWidget);
    expect(tester.widget<TextFormField>(find.widgetWithText(TextFormField, 'Nombre')).controller!.text, isEmpty);
  });
}
