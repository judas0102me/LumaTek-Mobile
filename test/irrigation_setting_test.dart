// Riego automático: "Aplicar a todas las zonas" (como en la web) usa la
// configuración del formulario para todo el invernadero.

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
import 'package:lumatek_mobile/screens/greenhouses/irrigation_setting_screen.dart';
import 'package:lumatek_mobile/services/lumatek_api.dart';
import 'package:provider/provider.dart';

Json fixture(String name) => jsonDecode(File('test/fixtures/$name.json').readAsStringSync()) as Json;

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  late List<http.Request> writes;

  Future<void> open(WidgetTester tester) async {
    writes = [];
    tester.view
      ..physicalSize = const Size(900, 2000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final client = ApiClient(
      client: MockClient((request) async {
        if (request.method != 'GET') writes.add(request);
        final body = request.method == 'GET' ? fixture('irrigation_setting') : {'message': 'Configuración aplicada.'};
        return http.Response.bytes(utf8.encode(jsonEncode(body)), 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }),
    );
    final zone = Zone.fromJson(asList(fixture('zones')['data']).first);

    await tester.pumpWidget(
      Provider(
        create: (_) => LumatekApi(client),
        child: MaterialApp(home: IrrigationSettingScreen(zone: zone)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('aplicar a todas las zonas pide confirmación y usa el formulario', (tester) async {
    await open(tester);

    await tester.tap(find.byType(Switch));
    await tester.enterText(find.widgetWithText(TextField, 'Duración del riego (minutos)'), '15');
    await tester.tap(find.text('Aplicar a todas las zonas'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Aplicar'));
    await tester.pumpAndSettle();

    expect(writes.single.method, 'PUT');
    expect(writes.single.url.path, endsWith('/greenhouses/1/irrigation-setting'));
    expect(jsonDecode(writes.single.body), {
      'automatic_enabled': true,
      'duration_minutes': 15,
      'cooldown_minutes': 60,
      'water_liters': null,
    });
  });

  testWidgets('con datos inválidos no envía nada', (tester) async {
    await open(tester);

    await tester.enterText(find.widgetWithText(TextField, 'Duración del riego (minutos)'), '0');
    await tester.tap(find.text('Aplicar a todas las zonas'));
    await tester.pumpAndSettle();

    expect(find.text('La duración debe ser de 1 a 1440 minutos.'), findsOneWidget);
    expect(writes, isEmpty);
  });
}
