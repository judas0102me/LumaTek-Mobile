// Detalle de invernadero: activar/desactivar e invernaderos o zonas restringidos por el plan.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lumatek_mobile/core/api_client.dart';
import 'package:lumatek_mobile/core/json.dart';
import 'package:lumatek_mobile/screens/greenhouses/greenhouse_detail_screen.dart';

import 'helpers/session.dart';

Json fixture(String name) => jsonDecode(File('test/fixtures/$name.json').readAsStringSync()) as Json;

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  late List<http.Request> writes;
  late Json greenhouse;
  late List<Json> zones;

  setUp(() {
    writes = [];
    greenhouse = asList(fixture('greenhouses')['data']).first;
    zones = asList(fixture('zones')['data']);
  });

  Future<void> open(WidgetTester tester, {String role = 'company_admin'}) async {
    tester.view
      ..physicalSize = const Size(900, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final client = ApiClient(
      client: MockClient((request) async {
        final path = request.url.path;
        final Object body;
        if (request.method != 'GET') {
          writes.add(request);
          body = {'message': 'Estado actualizado.'};
        } else if (path.endsWith('/zones')) {
          body = {'data': zones};
        } else if (path.endsWith('/soil-moisture/history')) {
          body = fixture('soil_history');
        } else if (path.endsWith('/dashboard')) {
          body = fixture('dashboard');
        } else {
          body = {'data': greenhouse};
        }
        return http.Response.bytes(utf8.encode(jsonEncode(body)), 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }),
    );

    await tester.pumpWidget(
      withSession(client, GreenhouseDetailScreen(greenhouseId: greenhouse['id'] as int), role: role),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('desactivar el invernadero pide confirmación y envía el nuevo estado', (tester) async {
    await open(tester);

    await tester.tap(find.byTooltip('Opciones del invernadero'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Desactivar invernadero'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Desactivar'));
    await tester.pumpAndSettle();

    expect(writes.single.method, 'PATCH');
    expect(writes.single.url.path, endsWith('/greenhouses/${greenhouse['id']}/status'));
    expect(jsonDecode(writes.single.body), {'status': 'inactive'});
  });

  testWidgets('un invernadero inactivo se puede activar y no permite regar', (tester) async {
    greenhouse = {...greenhouse, 'status': 'inactive'};
    await open(tester);

    expect(find.text('Inactivo'), findsOneWidget);
    expect(find.text('Regar todo el invernadero'), findsNothing);

    await tester.tap(find.byTooltip('Opciones del invernadero'));
    await tester.pumpAndSettle();
    expect(find.text('Activar invernadero'), findsOneWidget);
  });

  testWidgets('un invernadero restringido explica el límite y no tiene acciones', (tester) async {
    greenhouse = {...greenhouse, 'plan_restricted': true};
    await open(tester);

    expect(find.textContaining('Este invernadero excede los límites de tu plan'), findsOneWidget);
    expect(find.byTooltip('Opciones del invernadero'), findsNothing);
    expect(find.byTooltip('Editar'), findsNothing);
    expect(find.text('Zona'), findsNothing);
    expect(find.text('Regar todo el invernadero'), findsNothing);
  });

  testWidgets('las zonas restringidas se marcan en la lista', (tester) async {
    zones = [{...zones.first, 'plan_restricted': true}, ...zones.skip(1)];
    await open(tester);

    expect(find.text('Restringido por el plan'), findsOneWidget);
  });

  testWidgets('un invernadero activo muestra la humedad del suelo de las últimas 24 h', (tester) async {
    await open(tester);

    expect(find.text('Humedad del suelo · últimas 24 h'), findsOneWidget);
    expect(find.text('7 lecturas'), findsOneWidget);
  });

  testWidgets('restringido o inactivo no muestra la humedad del suelo', (tester) async {
    greenhouse = {...greenhouse, 'plan_restricted': true};
    await open(tester);
    expect(find.text('Humedad del suelo · últimas 24 h'), findsNothing);
  });

  testWidgets('el empleado ve el invernadero y puede regarlo, pero no administrarlo', (tester) async {
    await open(tester, role: 'employee');

    expect(find.text('Regar todo el invernadero'), findsOneWidget);
    expect(find.byTooltip('Editar'), findsNothing);
    expect(find.byTooltip('Opciones del invernadero'), findsNothing);
    expect(find.widgetWithText(FloatingActionButton, 'Zona'), findsNothing);
  });
}
