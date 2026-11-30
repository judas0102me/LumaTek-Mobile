// Detalle de zona: editar dispositivos y sensores, y elementos restringidos por el plan.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lumatek_mobile/core/api_client.dart';
import 'package:lumatek_mobile/core/json.dart';
import 'package:lumatek_mobile/models/models.dart';
import 'package:lumatek_mobile/screens/greenhouses/zone_detail_screen.dart';

import 'helpers/session.dart';

Json fixture(String name) => jsonDecode(File('test/fixtures/$name.json').readAsStringSync()) as Json;

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  late List<http.Request> writes;
  late Json sensors;
  late Json devices;

  setUp(() {
    writes = [];
    sensors = fixture('sensors');
    devices = fixture('devices');
  });

  Future<void> open(WidgetTester tester, {bool restrictedZone = false, String role = 'company_admin'}) async {
    tester.view
      ..physicalSize = const Size(900, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final client = ApiClient(
      client: MockClient((request) async {
        if (request.method != 'GET') {
          writes.add(request);
          return http.Response(jsonEncode({'message': 'Guardado.'}), 200);
        }
        final body = request.url.path.endsWith('/sensors') ? sensors : devices;
        // UTF-8 como Laravel (los fixtures reales tienen acentos y símbolos).
        return http.Response.bytes(utf8.encode(jsonEncode(body)), 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }),
    );
    final zone = Zone.fromJson({...asList(fixture('zones')['data']).first, 'plan_restricted': restrictedZone});

    await tester.pumpWidget(
      withSession(client, ZoneDetailScreen(zone: zone, greenhouseName: 'Invernadero Norte'), role: role),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('editar un dispositivo envía PUT con el formulario prellenado', (tester) async {
    await open(tester);

    await tester.tap(find.byTooltip('Opciones del dispositivo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar dispositivo'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await tester.pumpAndSettle();

    expect(writes.single.method, 'PUT');
    expect(writes.single.url.path, endsWith('/devices/1'));
    final body = jsonDecode(writes.single.body);
    expect(body['device_type'], 'ESP32');
    expect(body['board_model'], 'esp32_devkit_v1');
    expect(body.containsKey('device_code'), isFalse);
  });

  testWidgets('editar un sensor envía PUT a ese sensor', (tester) async {
    await open(tester);

    await tester.tap(find.byTooltip('Opciones del sensor').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar sensor'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await tester.pumpAndSettle();

    expect(writes.single.method, 'PUT');
    expect(writes.single.url.path, endsWith('/sensors/3'));
  });

  testWidgets('un sensor restringido se marca y no tiene acciones', (tester) async {
    final list = asList(sensors['data']);
    sensors = {'data': [{...list.first, 'plan_restricted': true}, ...list.skip(1)]};
    await open(tester);

    expect(find.text('Restringido por el plan'), findsOneWidget);
    expect(find.byTooltip('Opciones del sensor'), findsNWidgets(list.length - 1));
  });

  testWidgets('una zona restringida explica el límite y oculta las acciones', (tester) async {
    await open(tester, restrictedZone: true);

    expect(find.textContaining('excede los límites de tu plan'), findsOneWidget);
    expect(find.text('Dispositivo'), findsNothing);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Regar')).onPressed, isNull);
    expect(find.byTooltip('Opciones del dispositivo'), findsNothing);
  });

  testWidgets('la tarjeta muestra el estado de conexión y el intervalo, como la web', (tester) async {
    final device = asList(devices['data']).first;
    devices = {
      'data': [
        {...device, 'connection_label': 'Pendiente de vinculación', 'measurement_interval': 120},
      ],
    };
    await open(tester);

    expect(find.textContaining('Pendiente de vinculación'), findsOneWidget);
    expect(find.textContaining('cada 120 s'), findsOneWidget);
  });

  void wifiDevice() {
    final device = asList(devices['data']).first;
    devices = {
      'data': [
        {...device, 'connection_type': 'wifi', 'device_type': 'ESP32', 'board_model': 'esp32_devkit_v1'},
      ],
    };
  }

  testWidgets('un equipo que no es Wi-Fi no ofrece vincular y explica por qué', (tester) async {
    await open(tester);

    await tester.tap(find.byTooltip('Opciones del dispositivo'));
    await tester.pumpAndSettle();

    expect(find.text('Vincular / renovar'), findsNothing);
    expect(find.text('Para vincular, cámbialo a Wi-Fi'), findsOneWidget);
  });

  testWidgets('vincular envía el desafío del ESP32', (tester) async {
    wifiDevice();
    await open(tester);

    await tester.tap(find.byTooltip('Opciones del dispositivo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vincular / renovar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'ID del desafío'), '0b7f6f1e-1c1a-4c55-9a4b-2f5d6c7e8a90');
    await tester.enterText(find.widgetWithText(TextFormField, 'Prueba privada'), 'PRUEBA-LOCAL');
    await tester.tap(find.widgetWithText(FilledButton, 'Vincular'));
    await tester.pumpAndSettle();

    expect(writes.single.method, 'POST');
    expect(writes.single.url.path, endsWith('/devices/1/pairing'));
    expect(jsonDecode(writes.single.body), {
      'pairing_id': '0b7f6f1e-1c1a-4c55-9a4b-2f5d6c7e8a90',
      'operator_proof': 'PRUEBA-LOCAL',
    });
  });

  testWidgets('revocar pide confirmación y envía DELETE', (tester) async {
    await open(tester);

    await tester.tap(find.byTooltip('Opciones del dispositivo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Revocar vinculación'));
    await tester.pumpAndSettle();
    expect(writes, isEmpty);
    await tester.tap(find.widgetWithText(FilledButton, 'Revocar'));
    await tester.pumpAndSettle();

    expect(writes.single.method, 'DELETE');
    expect(writes.single.url.path, endsWith('/devices/1/pairing'));
  });

  testWidgets('el empleado consulta y riega, pero no administra', (tester) async {
    await open(tester, role: 'employee');

    expect(find.widgetWithText(FilledButton, 'Regar'), findsOneWidget);
    expect(find.text('Riego auto.'), findsNothing);
    expect(find.text('Dispositivo'), findsNothing);
    expect(find.byTooltip('Opciones del dispositivo'), findsNothing);
    expect(find.byTooltip('Opciones del sensor'), findsNothing);
    expect(find.byType(PopupMenuButton<String>), findsNothing);
  });
}
