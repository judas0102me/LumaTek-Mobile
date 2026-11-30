// Paridad con la web en dispositivos y sensores (integración IoT):
// - Dispositivo: ESP32 DevKit V1, Wi-Fi, intervalo de medición; el código lo genera el servidor.
// - Sensor: el modelo sale del tipo, solo pines válidos, calibración del suelo y posición.
// - Vincular / revocar la credencial del ESP32.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumatek_mobile/core/api_client.dart';
import 'package:lumatek_mobile/core/json.dart';
import 'package:lumatek_mobile/models/models.dart';
import 'package:lumatek_mobile/services/lumatek_api.dart';
import 'package:lumatek_mobile/widgets/forms.dart';

/// Abre un formulario, deja que la prueba lo llene y devuelve lo que entrega al guardar.
Future<Json?> fill(
  WidgetTester tester,
  Future<Json?> Function(BuildContext) open,
  Future<void> Function() interact, {
  String submit = 'Guardar',
}) async {
  Json? result;
  // El formulario de sensor es largo: pantalla alta como la de un teléfono.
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
  await interact();
  final button = find.widgetWithText(FilledButton, submit);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
  return result;
}

Future<void> choose(WidgetTester tester, String field, String option) async {
  final dropdown = find.ancestor(
    of: find.text(field),
    matching: find.byWidgetPredicate((w) => w is DropdownButtonFormField),
  ).first;
  await tester.ensureVisible(dropdown);
  await tester.tap(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

Future<void> type(WidgetTester tester, String label, String text) async {
  final field = find.widgetWithText(TextFormField, label);
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
}

Device legacyDevice() => Device.fromJson({
      'id': 1,
      'name': 'ESP32 viejo',
      'device_code': 'ESP32-A1',
      'device_type': 'esp32',
      'connection_type': 'simulation',
      'status': 'active',
      'sensors_count': 0,
    });

void main() {
  group('modelos', () {
    test('Device lee los datos IoT', () {
      final d = Device.fromJson({
        'id': 5,
        'name': 'ESP32 Zona A',
        'device_code': 'LT-ABC',
        'device_type': 'ESP32',
        'connection_type': 'wifi',
        'status': 'active',
        'board_model': 'esp32_devkit_v1',
        'measurement_interval': 120,
        'paired_at': '2026-11-30T12:00:00.000000Z',
        'connection_status': 'paired',
        'connection_label': 'Vinculado',
        'sensors_count': 3,
      });

      expect(d.boardModel, 'esp32_devkit_v1');
      expect(d.measurementInterval, 120);
      expect(d.pairedAt, isNotNull);
      expect(d.connectionLabel, 'Vinculado');
    });

    test('Sensor lee pin y calibración (el servidor manda números como texto)', () {
      final s = Sensor.fromJson({
        'id': 14,
        'name': 'Suelo',
        'sensor_code': 'S-1',
        'sensor_type': 'soil_humidity',
        'unit': '%',
        'status': 'active',
        'model': 'analog_soil',
        'pin': 34,
        'calibration': {'dry': '3000', 'wet': '1200'},
      });

      expect(s.pin, 34);
      expect(s.calibrationDry, 3000);
      expect(s.calibrationWet, 1200);
    });
  });

  group('formulario de dispositivo', () {
    testWidgets('alta: ESP32 DevKit V1 por Wi-Fi, sin pedir código', (tester) async {
      final data = await fill(tester, (c) => showDeviceForm(c), () async {
        expect(find.widgetWithText(TextFormField, 'Código'), findsNothing);
        expect(find.textContaining('ESP32 DevKit V1'), findsOneWidget);
        await type(tester, 'Nombre', 'ESP32 Zona B');
      });

      expect(data, {
        'name': 'ESP32 Zona B',
        'device_type': 'ESP32',
        'connection_type': 'wifi',
        'board_model': 'esp32_devkit_v1',
        'measurement_interval': 60,
      });
    });

    testWidgets('el intervalo debe estar entre 10 y 3600 segundos', (tester) async {
      final data = await fill(tester, (c) => showDeviceForm(c), () async {
        await type(tester, 'Nombre', 'ESP32');
        await type(tester, 'Intervalo de medición (segundos)', '5');
      });

      expect(data, isNull);
      expect(find.text('Entre 10 y 3600 segundos.'), findsOneWidget);
    });

    testWidgets('edición de un equipo antiguo conserva su conexión y corrige el tipo', (tester) async {
      final data = await fill(tester, (c) => showDeviceForm(c, device: legacyDevice()), () async {
        expect(find.textContaining('ESP32-A1'), findsOneWidget);
        await type(tester, 'Intervalo de medición (segundos)', '300');
      });

      expect(data, {
        'name': 'ESP32 viejo',
        'device_type': 'ESP32',
        'connection_type': 'simulation',
        'board_model': 'esp32_devkit_v1',
        'measurement_interval': 300,
      });
    });

    testWidgets('un equipo antiguo puede pasarse a Wi-Fi para vincularlo', (tester) async {
      final data = await fill(tester, (c) => showDeviceForm(c, device: legacyDevice()), () async {
        await choose(tester, 'Conexión', 'Wi-Fi');
      });

      expect(data?['connection_type'], 'wifi');
    });

    testWidgets('un equipo nuevo no ofrece elegir conexión', (tester) async {
      await fill(tester, (c) => showDeviceForm(c), () async {
        expect(find.text('Conexión'), findsNothing);
        await type(tester, 'Nombre', 'ESP32');
      });
    });
  });

  group('formulario de sensor', () {
    testWidgets('temperatura: DHT22 en GPIO4', (tester) async {
      final data = await fill(tester, (c) => showSensorForm(c), () async {
        await type(tester, 'Nombre', 'Temperatura cama 1');
        await type(tester, 'Código', 'TEMP-01');
      });

      expect(data, {
        'name': 'Temperatura cama 1',
        'sensor_code': 'TEMP-01',
        'sensor_type': 'temperature',
        'model': 'DHT22',
        'pin': 4,
        'calibration': null,
        'position_x': null,
        'position_y': null,
      });
    });

    testWidgets('humedad del suelo: analógico, pin elegido y calibración', (tester) async {
      final data = await fill(tester, (c) => showSensorForm(c), () async {
        await choose(tester, 'Tipo', 'Humedad del suelo');
        await type(tester, 'Nombre', 'Suelo cama 1');
        await type(tester, 'Código', 'SUELO-01');
        await choose(tester, 'Pin GPIO', 'GPIO35');
        await type(tester, 'Calibración seco (0–4095)', '3000');
        await type(tester, 'Calibración mojado (0–4095)', '1200');
        await type(tester, 'Posición X (%)', '25');
      });

      expect(data, {
        'name': 'Suelo cama 1',
        'sensor_code': 'SUELO-01',
        'sensor_type': 'soil_humidity',
        'model': 'analog_soil',
        'pin': 35,
        'calibration': {'dry': 3000, 'wet': 1200},
        'position_x': 25.0,
        'position_y': null,
      });
    });

    testWidgets('la calibración exige ambos valores', (tester) async {
      final data = await fill(tester, (c) => showSensorForm(c), () async {
        await choose(tester, 'Tipo', 'Humedad del suelo');
        await type(tester, 'Nombre', 'Suelo');
        await type(tester, 'Código', 'S-1');
        await type(tester, 'Calibración seco (0–4095)', '3000');
      });

      expect(data, isNull);
      expect(find.text('Completa seco y mojado, o deja ambos vacíos.'), findsWidgets);
    });

    testWidgets('seco y mojado deben ser distintos', (tester) async {
      final data = await fill(tester, (c) => showSensorForm(c), () async {
        await choose(tester, 'Tipo', 'Humedad del suelo');
        await type(tester, 'Nombre', 'Suelo');
        await type(tester, 'Código', 'S-1');
        await type(tester, 'Calibración seco (0–4095)', '3000');
        await type(tester, 'Calibración mojado (0–4095)', '3000');
      });

      expect(data, isNull);
      expect(find.text('Seco y mojado deben ser distintos.'), findsWidgets);
    });

    testWidgets('NaN no pasa y la posición acepta coma decimal', (tester) async {
      final data = await fill(tester, (c) => showSensorForm(c), () async {
        await type(tester, 'Nombre', 'Temp');
        await type(tester, 'Código', 'T-1');
        await type(tester, 'Posición X (%)', 'NaN');
        await type(tester, 'Posición Y (%)', '12,5');
      });
      expect(data, isNull);
      expect(find.text('De 0 a 100.'), findsOneWidget);

      await type(tester, 'Posición X (%)', '30');
      await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
      await tester.pumpAndSettle();
    });

    testWidgets('pasar de suelo a temperatura cambia a DHT22 en GPIO4 y quita la calibración', (tester) async {
      final sensor = Sensor.fromJson({
        'id': 14,
        'name': 'Suelo',
        'sensor_code': 'S-1',
        'sensor_type': 'soil_humidity',
        'unit': '%',
        'status': 'active',
        'model': 'analog_soil',
        'pin': 35,
        'calibration': {'dry': 3000, 'wet': 1200},
      });

      final data = await fill(tester, (c) => showSensorForm(c, sensor: sensor), () async {
        await choose(tester, 'Tipo', 'Temperatura');
      });

      expect(data?['model'], 'DHT22');
      expect(data?['pin'], 4);
      expect(data?['calibration'], isNull);
    });

    testWidgets('sensor antiguo sin modelo ni pin recibe un pin libre del dispositivo', (tester) async {
      final legacy = Sensor.fromJson({
        'id': 2,
        'name': 'Suelo viejo',
        'sensor_code': 'S-2',
        'sensor_type': 'soil_humidity',
        'unit': 'raw',
        'status': 'active',
      });
      final other = Sensor.fromJson({
        'id': 1,
        'name': 'Suelo 1',
        'sensor_code': 'S-1',
        'sensor_type': 'soil_humidity',
        'unit': 'raw',
        'status': 'active',
        'model': 'analog_soil',
        'pin': 34,
      });

      final data = await fill(tester, (c) => showSensorForm(c, sensor: legacy, siblings: [other, legacy]), () async {
        expect(find.textContaining('Se asignará'), findsOneWidget);
      });

      expect(data?['model'], 'analog_soil');
      expect(data?['pin'], 32);
    });

    testWidgets('los pines ocupados no se ofrecen; el DHT22 se comparte entre medidas distintas', (tester) async {
      final temp = Sensor.fromJson({
        'id': 1,
        'name': 'Temp',
        'sensor_code': 'T-1',
        'sensor_type': 'temperature',
        'unit': '°C',
        'status': 'active',
        'model': 'DHT22',
        'pin': 4,
      });

      // Humedad ambiental: comparte GPIO4 con la temperatura del mismo DHT22.
      final ambient = await fill(tester, (c) => showSensorForm(c, siblings: [temp]), () async {
        await choose(tester, 'Tipo', 'Humedad ambiental');
        await type(tester, 'Nombre', 'Humedad');
        await type(tester, 'Código', 'H-1');
      });
      expect(ambient?['pin'], 4);

      // Otra temperatura en el mismo dispositivo: GPIO4 ya está ocupado.
      final second = await fill(tester, (c) => showSensorForm(c, siblings: [temp]), () async {
        await type(tester, 'Nombre', 'Temp 2');
        await type(tester, 'Código', 'T-2');
        expect(find.textContaining('en uso'), findsOneWidget);
      });
      expect(second, isNull);
      expect(find.text('Ese pin ya lo usa otro sensor del dispositivo.'), findsOneWidget);
    });

    testWidgets('seco y mojado no pueden pasar de 4095', (tester) async {
      final data = await fill(tester, (c) => showSensorForm(c), () async {
        await choose(tester, 'Tipo', 'Humedad del suelo');
        await type(tester, 'Nombre', 'Suelo');
        await type(tester, 'Código', 'S-1');
        await type(tester, 'Calibración seco (0–4095)', '5000');
        await type(tester, 'Calibración mojado (0–4095)', '5000');
      });

      expect(data, isNull);
      expect(find.text('Valor de 0 a 4095.'), findsWidgets);
    });

    testWidgets('edición: llega prellenado con pin, calibración y posición', (tester) async {
      final sensor = Sensor.fromJson({
        'id': 14,
        'name': 'Suelo',
        'sensor_code': 'S-1',
        'sensor_type': 'soil_humidity',
        'unit': '%',
        'status': 'active',
        'model': 'analog_soil',
        'pin': 36,
        'calibration': {'dry': '3100', 'wet': '1300'},
        'position_x': '12.50',
        'position_y': 40,
      });

      final data = await fill(tester, (c) => showSensorForm(c, sensor: sensor), () async {});

      expect(data, {
        'name': 'Suelo',
        'sensor_code': 'S-1',
        'sensor_type': 'soil_humidity',
        'model': 'analog_soil',
        'pin': 36,
        'calibration': {'dry': 3100, 'wet': 1300},
        'position_x': 12.5,
        'position_y': 40.0,
      });
    });
  });

  group('vinculación', () {
    testWidgets('pide el ID del desafío (UUID) y la prueba privada', (tester) async {
      final data = await fill(
        tester,
        (c) => showPairingForm(c, deviceName: 'ESP32 Zona A'),
        () async {
          await type(tester, 'ID del desafío', 'no-es-uuid');
          await type(tester, 'Prueba privada', 'ABC123');
        },
        submit: 'Vincular',
      );
      expect(data, isNull);
      expect(find.text('Debe ser el ID que muestra el ESP32 (UUID).'), findsOneWidget);

      await type(tester, 'ID del desafío', '0b7f6f1e-1c1a-4c55-9a4b-2f5d6c7e8a90');
      await tester.tap(find.widgetWithText(FilledButton, 'Vincular'));
      await tester.pumpAndSettle();
      // Datos válidos: la hoja se cierra.
      expect(find.text('Vincular ESP32 Zona A'), findsNothing);
    });

    test('la API aprueba y revoca la vinculación', () async {
      final calls = <String>[];
      final api = LumatekApi(ApiClient(
        client: MockClient((request) async {
          calls.add('${request.method} ${request.url.path} ${request.body}');
          return http.Response(jsonEncode({'message': 'ok'}), 200);
        }),
      ));

      await api.approvePairing(5, pairingId: 'id-1', operatorProof: 'prueba');
      await api.revokePairing(5);

      expect(calls[0], startsWith('POST'));
      expect(calls[0], contains('/devices/5/pairing'));
      expect(jsonDecode(calls[0].split(' ').skip(2).join(' ')), {'pairing_id': 'id-1', 'operator_proof': 'prueba'});
      expect(calls[1], startsWith('DELETE'));
      expect(calls[1], contains('/devices/5/pairing'));
    });
  });
}
