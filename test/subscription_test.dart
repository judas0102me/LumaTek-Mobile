// Mi suscripción: modelo (GET /api/company/subscription), solicitud de Pro y pantalla.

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
import 'package:lumatek_mobile/screens/subscription_screen.dart';
import 'package:lumatek_mobile/services/lumatek_api.dart';

Json fixture(String name) =>
    jsonDecode(File('test/fixtures/$name.json').readAsStringSync()) as Json;

class FakeSubscriptionApi implements SubscriptionApi {
  FakeSubscriptionApi(this.info);

  SubscriptionInfo info;
  Object? readError;
  Object? requestError;
  final requests = <({String period, String key})>[];

  @override
  Future<SubscriptionInfo> subscription() async {
    if (readError != null) throw readError!;
    return info;
  }

  @override
  Future<int> requestProQuote(String billingPeriod, String requestKey) async {
    requests.add((period: billingPeriod, key: requestKey));
    if (requestError != null) throw requestError!;
    return 10;
  }
}

void main() {
  // Igual que main.dart: las fechas se muestran en español.
  setUpAll(() => initializeDateFormatting('es'));

  test('SubscriptionInfo lee la respuesta del endpoint', () {
    final s = SubscriptionInfo.fromJson(fixture('subscription'));

    expect(s.plan!.name, 'Pro');
    expect(s.plan!.limits['max_users'], 47);
    expect(s.current!.billingPeriod, 'monthly');
    expect(s.current!.amount, '199.50');
    expect(s.current!.startsAt, DateTime.utc(2026, 10, 1, 18).toLocal());
    expect(s.renewals.single.billingPeriod, 'yearly');
    expect(s.pro.available, isTrue);
    expect(s.pro.priceMonthly, '199.50');
    expect(s.pro.priceYearly, isNull);
    expect(s.quotes.map((q) => q.status), ['pending', 'expired', 'confirmed']);
    expect(s.quotes.first.contactUrl, startsWith('mailto:'));
    expect(s.quotes.last.contractStartsAt, isNotNull);
  });

  test('LumatekApi consulta la suscripción y solicita Pro con su llave', () async {
    final sent = <http.Request>[];
    final api = LumatekApi(
      ApiClient(
        client: MockClient((request) async {
          sent.add(request);
          return request.method == 'GET'
              ? http.Response(jsonEncode(fixture('subscription')), 200)
              : http.Response(jsonEncode({'quote': {'id': 12}}), 200);
        }),
      ),
    );

    final info = await api.subscription();
    final id = await api.requestProQuote('yearly', 'mobile-abc');

    expect(info.plan!.slug, 'pro');
    expect(sent.first.url.path, endsWith('/company/subscription'));
    expect(id, 12);
    expect(sent.last.url.path, endsWith('/company/pro/quotes'));
    expect(jsonDecode(sent.last.body), {'billing_period': 'yearly', 'request_key': 'mobile-abc'});
  });

  group('SubscriptionScreen', () {
    late FakeSubscriptionApi api;
    final opened = <String>[];

    setUp(() {
      api = FakeSubscriptionApi(SubscriptionInfo.fromJson(fixture('subscription')));
      opened.clear();
    });

    Future<void> open(WidgetTester tester) async {
      // Pantalla alta para que la lista construya todas las tarjetas.
      tester.view
        ..physicalSize = const Size(800, 3000)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: SubscriptionScreen(
            api: api,
            openUrl: (url) async {
              opened.add(url);
              return true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('muestra plan, periodo, renovaciones y cotizaciones', (tester) async {
      await open(tester);

      expect(find.text('Plan Pro'), findsOneWidget);
      expect(find.text('Hasta 47 usuarios'), findsOneWidget);
      expect(find.textContaining('Mensual · 199.50 MXN'), findsOneWidget);
      expect(find.text('Renovaciones programadas'), findsOneWidget);
      expect(find.text('Pendiente'), findsOneWidget);
      expect(find.text('Vencida'), findsOneWidget);
      expect(find.text('Confirmada'), findsOneWidget);
    });

    testWidgets('el propietario abre el correo para pedir instrucciones de pago', (tester) async {
      await open(tester);

      await tester.tap(find.text('Pedir instrucciones de pago'));
      await tester.pumpAndSettle();

      expect(opened, ['mailto:administracion@example.com?subject=LumaTek']);
      expect(find.text('Pedir instrucciones de pago'), findsOneWidget);
    });

    testWidgets('solicitar Pro mensual; el anual sin precio no se puede elegir', (tester) async {
      await open(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Solicitar Pro'));
      await tester.pumpAndSettle();

      expect(find.text('Anual · Sin configurar'), findsOneWidget);
      await tester.tap(find.text('Mensual · 199.50 MXN'));
      await tester.pumpAndSettle();

      expect(api.requests.single.period, 'monthly');
      expect(api.requests.single.key, isNotEmpty);
      expect(find.textContaining('Cotización #10'), findsOneWidget);
    });

    testWidgets('si la solicitud falla, reintentar usa la misma llave', (tester) async {
      api.requestError = ApiException('Sin conexión');
      await open(tester);

      for (var i = 0; i < 2; i++) {
        await tester.tap(find.widgetWithText(FilledButton, 'Solicitar Pro'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Mensual · 199.50 MXN'));
        await tester.pumpAndSettle();
      }

      expect(api.requests.length, 2);
      expect(api.requests.first.key, api.requests.last.key);
    });

    testWidgets('con Pro desactivado no se puede solicitar', (tester) async {
      final json = fixture('subscription');
      json['pro'] = {'available': false, 'price_monthly': '199.50', 'price_yearly': null, 'currency': 'MXN'};
      api.info = SubscriptionInfo.fromJson(json);
      await open(tester);

      expect(find.text('Pro no está disponible para nuevas solicitudes.'), findsOneWidget);
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Solicitar Pro')).onPressed, isNull);
    });

    testWidgets('si no es el propietario explica quién puede verla', (tester) async {
      api.readError = ApiException('No tienes permiso para realizar esta acción.', statusCode: 403);
      await open(tester);

      expect(find.text('Solo el propietario de la empresa puede gestionar la suscripción.'), findsOneWidget);
    });
  });
}
