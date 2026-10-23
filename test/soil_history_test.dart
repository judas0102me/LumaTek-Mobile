// Humedad del suelo de las últimas 24 h (GET /greenhouses/{id}/soil-moisture/history),
// mostrada como lista igual que en la web.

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
import 'package:lumatek_mobile/services/lumatek_api.dart';
import 'package:lumatek_mobile/widgets/soil_history_card.dart';
import 'package:provider/provider.dart';

Json fixture(String name) => jsonDecode(File('test/fixtures/$name.json').readAsStringSync()) as Json;

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  test('SoilHistory lee la respuesta y ordena de la más reciente a la más antigua', () {
    final history = SoilHistory.fromJson(fixture('soil_history'));

    expect(history.hasSensor, isTrue);
    expect(history.sensorName, 'soil_humidity 1');
    expect(history.totalReadings, 7);
    expect(history.newestFirst.first.humidity, 38.6);
    expect(history.newestFirst.last.humidity, 62.0);
    expect(history.newestFirst.first.recordedAt, DateTime(2026, 10, 23, 20));
  });

  test('sin sensor de humedad del suelo', () {
    final history = SoilHistory.fromJson(fixture('soil_history_no_sensor'));

    expect(history.hasSensor, isFalse);
    expect(history.newestFirst, isEmpty);
  });

  test('SoilHistory lee el formato de la API con lecturas IoT (lista por lectura, sin sensor_id global)', () {
    final history = SoilHistory.fromJson(fixture('soil_history_iot'));

    expect(history.hasSensor, isTrue);
    expect(history.sensorName, 'HW-390 humedad del suelo');
    expect(history.totalReadings, 3);
    expect(history.newestFirst.first.humidity, 2.4);
    expect(history.newestFirst.last.humidity, 2.2);
  });

  test('formato con IoT sin lecturas: no afirma que falte el sensor (igual que la web)', () {
    final history = SoilHistory.fromJson({
      'data': {'greenhouse_id': 4, 'period_hours': 24, 'total_readings': 0, 'readings': [], 'pagination': {'total': 0}},
    });

    expect(history.hasSensor, isTrue);
    expect(history.newestFirst, isEmpty);
  });

  test('LumatekApi.soilHistory consulta el invernadero indicado', () async {
    late http.Request sent;
    final api = LumatekApi(
      ApiClient(
        client: MockClient((request) async {
          sent = request;
          return http.Response(jsonEncode(fixture('soil_history')), 200);
        }),
      ),
    );

    final history = await api.soilHistory(4);

    expect(sent.method, 'GET');
    expect(sent.url.path, endsWith('/greenhouses/4/soil-moisture/history'));
    expect(history.totalReadings, 7);
  });

  group('SoilHistoryCard', () {
    late int requests;

    Future<void> open(WidgetTester tester, {String? fixtureName, int status = 200}) async {
      requests = 0;
      tester.view
        ..physicalSize = const Size(900, 2400)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final client = ApiClient(
        client: MockClient((_) async {
          requests++;
          final body = status == 200 ? fixture(fixtureName!) : {'message': 'Error del servidor.'};
          return http.Response.bytes(utf8.encode(jsonEncode(body)), status,
              headers: {'content-type': 'application/json; charset=utf-8'});
        }),
      );
      await tester.pumpWidget(
        Provider(
          create: (_) => LumatekApi(client),
          child: const MaterialApp(home: Scaffold(body: SingleChildScrollView(child: SoilHistoryCard(greenhouseId: 1)))),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('muestra el contador y las 5 lecturas más recientes', (tester) async {
      await open(tester, fixtureName: 'soil_history');

      expect(find.text('Humedad del suelo · últimas 24 h'), findsOneWidget);
      expect(find.text('7 lecturas'), findsOneWidget);
      expect(find.text('38.6 %'), findsOneWidget);
      expect(find.text('51.2 %'), findsOneWidget);
      expect(find.text('60.4 %'), findsNothing);
      expect(find.text('Ver todas (7)'), findsOneWidget);
    });

    testWidgets('"Ver todas" muestra la lista completa', (tester) async {
      await open(tester, fixtureName: 'soil_history');

      await tester.tap(find.text('Ver todas (7)'));
      await tester.pumpAndSettle();

      expect(find.text('62.0 %'), findsOneWidget);
      expect(find.text('Ver menos'), findsOneWidget);
    });

    testWidgets('con el formato IoT muestra las lecturas reales', (tester) async {
      await open(tester, fixtureName: 'soil_history_iot');

      expect(find.text('3 lecturas'), findsOneWidget);
      expect(find.text('2.4 %'), findsOneWidget);
      expect(find.text('Este invernadero no tiene sensor de humedad del suelo.'), findsNothing);
    });

    testWidgets('sin lecturas muestra el mismo mensaje que la web', (tester) async {
      await open(tester, fixtureName: 'soil_history_empty');

      expect(find.text('No hay lecturas registradas en las últimas 24 horas.'), findsOneWidget);
      expect(find.text('0 lecturas'), findsOneWidget);
    });

    testWidgets('sin sensor lo indica', (tester) async {
      await open(tester, fixtureName: 'soil_history_no_sensor');

      expect(find.text('Este invernadero no tiene sensor de humedad del suelo.'), findsOneWidget);
    });

    testWidgets('si falla muestra el error y permite reintentar', (tester) async {
      await open(tester, status: 500);

      expect(find.text('Error del servidor.'), findsOneWidget);
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();
      expect(requests, 2);
    });
  });
}
