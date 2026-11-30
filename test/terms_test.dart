// Términos y Condiciones: la app exige aceptarlos al crear la cuenta
// y manda terms_accepted al servidor (que también lo valida).

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumatek_mobile/config.dart';
import 'package:lumatek_mobile/core/api_client.dart';
import 'package:lumatek_mobile/models/models.dart';
import 'package:lumatek_mobile/screens/auth/register_screen.dart';
import 'package:lumatek_mobile/screens/more_screen.dart';
import 'package:lumatek_mobile/services/auth_service.dart';
import 'package:provider/provider.dart';

const termsError = 'Debes aceptar los Términos y Condiciones.';

void main() {
  group('termsUrlFrom', () {
    test('quita /api y agrega /terminos', () {
      expect(AppConfig.termsUrlFrom('http://10.0.2.2:8000/api'), 'http://10.0.2.2:8000/terminos');
    });

    test('tolera la barra final', () {
      expect(AppConfig.termsUrlFrom('https://app.lumatek.site/api/'), 'https://app.lumatek.site/terminos');
    });
  });

  test('register manda terms_accepted', () async {
    late Map<String, dynamic> body;
    final auth = AuthService(ApiClient(
      client: MockClient((request) async {
        body = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(jsonEncode({'message': 'Cuenta creada.'}), 201);
      }),
    ));

    await auth.register(
      companyName: 'Empresa',
      name: 'Ana',
      email: 'ana@example.com',
      password: 'Valid-123!',
      passwordConfirmation: 'Valid-123!',
      termsAccepted: true,
    );

    expect(body['terms_accepted'], true);
  });

  test('completeGoogleSignup manda terms_accepted', () async {
    late Map<String, dynamic> body;
    final auth = AuthService(ApiClient(
      client: MockClient((request) async {
        body = jsonDecode(request.body) as Map<String, dynamic>;
        // Respuesta de error para no tocar el almacenamiento seguro en la prueba.
        return http.Response(jsonEncode({'message': 'Error de prueba.'}), 500);
      }),
    ));

    await expectLater(auth.completeGoogleSignup('token', 'Empresa'), throwsA(isA<ApiException>()));

    expect(body['company_name'], 'Empresa');
    expect(body['terms_accepted'], true);
  });

  testWidgets('RegisterScreen sin casilla no envía', (tester) async {
    var requests = 0;
    final auth = AuthService(ApiClient(
      client: MockClient((_) async {
        requests++;
        return http.Response('{}', 201);
      }),
    ));

    await tester.pumpWidget(
      ChangeNotifierProvider.value(value: auth, child: const MaterialApp(home: RegisterScreen())),
    );

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Empresa');
    await tester.enterText(fields.at(1), 'Ana');
    await tester.enterText(fields.at(2), 'ana@example.com');
    await tester.enterText(fields.at(3), 'Valid-123!');
    await tester.enterText(fields.at(4), 'Valid-123!');

    final button = find.widgetWithText(FilledButton, 'Crear cuenta');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();

    expect(find.text(termsError), findsOneWidget);
    expect(requests, 0);
  });

  for (final role in ['employee', 'company_admin']) {
    testWidgets('Más muestra Términos y Condiciones a $role', (tester) async {
      final auth = AuthService(ApiClient())
        ..user = AppUser(id: 1, name: 'Ana', email: 'ana@example.com', companyId: 1, role: role);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(value: auth, child: const MaterialApp(home: MoreScreen())),
      );

      final entry = find.text('Términos y Condiciones');
      await tester.scrollUntilVisible(entry, 200);
      expect(entry, findsOneWidget);
    });
  }
}
