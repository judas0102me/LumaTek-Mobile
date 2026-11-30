// Las listas de invernaderos y usuarios marcan lo restringido por el plan.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lumatek_mobile/core/api_client.dart';
import 'package:lumatek_mobile/core/json.dart';
import 'package:lumatek_mobile/screens/greenhouses/greenhouses_screen.dart';
import 'package:lumatek_mobile/screens/users_screen.dart';

import 'helpers/session.dart';

Json fixture(String name) => jsonDecode(File('test/fixtures/$name.json').readAsStringSync()) as Json;

Json restrictFirst(String name) {
  final list = asList(fixture(name)['data']);
  return {'data': [{...list.first, 'plan_restricted': true}, ...list.skip(1)]};
}

Future<void> open(WidgetTester tester, Widget screen, Json body, {String role = 'company_admin'}) async {
  final client = ApiClient(
    client: MockClient((_) async => http.Response.bytes(utf8.encode(jsonEncode(body)), 200,
        headers: {'content-type': 'application/json; charset=utf-8'})),
  );
  await tester.pumpWidget(withSession(client, screen, role: role));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  testWidgets('invernadero restringido en la lista', (tester) async {
    await open(tester, const GreenhousesScreen(), restrictFirst('greenhouses'));

    expect(find.text('Restringido por el plan'), findsOneWidget);
  });

  testWidgets('usuario restringido en la lista', (tester) async {
    await open(tester, const UsersScreen(), restrictFirst('users'));

    expect(find.textContaining('Restringido por el plan'), findsOneWidget);
  });

  testWidgets('sin restricciones no aparece la etiqueta', (tester) async {
    await open(tester, const GreenhousesScreen(), fixture('greenhouses'));

    expect(find.text('Restringido por el plan'), findsNothing);
  });

  testWidgets('el empleado no ve "Nuevo" invernadero', (tester) async {
    await open(tester, const GreenhousesScreen(), fixture('greenhouses'), role: 'employee');

    expect(find.text('Nuevo'), findsNothing);
  });

  testWidgets('el administrador sí ve "Nuevo" invernadero', (tester) async {
    await open(tester, const GreenhousesScreen(), fixture('greenhouses'));

    expect(find.text('Nuevo'), findsOneWidget);
  });
}
