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
import 'package:lumatek_mobile/services/lumatek_api.dart';
import 'package:provider/provider.dart';

Json fixture(String name) => jsonDecode(File('test/fixtures/$name.json').readAsStringSync()) as Json;

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  late List<http.Request> writes;
  late Json sensors;

  setUp(() {
    writes = [];
    sensors = fixture('sensors');
  });

  Future<void> open(WidgetTester tester, {bool restrictedZone = false}) async {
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
        final body = request.url.path.endsWith('/sensors') ? sensors : fixture('devices');
        // UTF-8 como Laravel (los fixtures reales tienen acentos y símbolos).
        return http.Response.bytes(utf8.encode(jsonEncode(body)), 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }),
    );
    final zone = Zone.fromJson({...asList(fixture('zones')['data']).first, 'plan_restricted': restrictedZone});

    await tester.pumpWidget(
      Provider(
        create: (_) => LumatekApi(client),
        child: MaterialApp(home: ZoneDetailScreen(zone: zone, greenhouseName: 'Invernadero Norte')),
      ),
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
    expect(jsonDecode(writes.single.body)['device_code'], Device.fromJson(asList(fixture('devices')['data']).first).deviceCode);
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
}
