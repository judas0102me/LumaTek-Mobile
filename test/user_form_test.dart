// Nuevo usuario: el servidor exige password_confirmation (regla "confirmed"),
// igual que el formulario web. Sin ella, crear usuarios desde la app fallaba.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumatek_mobile/core/api_client.dart';
import 'package:lumatek_mobile/screens/users_screen.dart';
import 'package:lumatek_mobile/services/lumatek_api.dart';
import 'package:provider/provider.dart';

/// Abre "Nuevo usuario" y devuelve los cuerpos de los POST enviados.
Future<List<Map<String, dynamic>>> openNewUser(WidgetTester tester) async {
  final posts = <Map<String, dynamic>>[];
  final users = File('test/fixtures/users.json').readAsStringSync();
  final client = ApiClient(
    client: MockClient((request) async {
      if (request.method == 'POST') {
        posts.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response(jsonEncode({'message': 'Empleado registrado correctamente.'}), 201);
      }
      return http.Response.bytes(utf8.encode(users), 200, headers: {'content-type': 'application/json; charset=utf-8'});
    }),
  );

  await tester.pumpWidget(
    Provider(create: (_) => LumatekApi(client), child: const MaterialApp(home: UsersScreen())),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Nuevo'));
  await tester.pumpAndSettle();

  await tester.enterText(find.widgetWithText(TextFormField, 'Nombre'), 'Empleado Nuevo');
  await tester.enterText(find.widgetWithText(TextFormField, 'Correo'), 'nuevo@example.test');
  await tester.enterText(find.widgetWithText(TextFormField, 'Contraseña temporal'), 'Temporal-123!');
  return posts;
}

Future<void> save(WidgetTester tester) async {
  final button = find.widgetWithText(FilledButton, 'Guardar');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('envía la confirmación de la contraseña', (tester) async {
    final posts = await openNewUser(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Confirmar contraseña'), 'Temporal-123!');

    await save(tester);

    expect(posts, hasLength(1));
    expect(posts.single['password'], 'Temporal-123!');
    expect(posts.single['password_confirmation'], 'Temporal-123!');
  });

  testWidgets('si no coinciden avisa y no envía nada', (tester) async {
    final posts = await openNewUser(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Confirmar contraseña'), 'Otra-123!');

    await save(tester);

    expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);
    expect(posts, isEmpty);
  });
}
