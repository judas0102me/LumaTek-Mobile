// Regresión: recargar después de una acción no debe fallar en modo debug
// (setState no puede devolver un Future).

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

  testWidgets('activar o desactivar un dispositivo recarga la zona sin errores', (tester) async {
    tester.view
      ..physicalSize = const Size(900, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final client = ApiClient(
      client: MockClient((request) async {
        final body = request.method != 'GET'
            ? {'message': 'Listo.'}
            : request.url.path.endsWith('/sensors')
                ? fixture('sensors')
                : fixture('devices');
        return http.Response.bytes(utf8.encode(jsonEncode(body)), 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }),
    );
    final zone = Zone.fromJson(asList(fixture('zones')['data']).first);
    await tester.pumpWidget(
      Provider(
        create: (_) => LumatekApi(client),
        child: MaterialApp(home: ZoneDetailScreen(zone: zone, greenhouseName: 'Invernadero Norte')),
      ),
    );
    await tester.pumpAndSettle();

    final device = asList(fixture('devices')['data']).first['name'] as String;
    await tester.tap(find.descendant(
      of: find.widgetWithText(ListTile, device),
      matching: find.byType(PopupMenuButton<String>),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining(RegExp(r'ctivar dispositivo')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
