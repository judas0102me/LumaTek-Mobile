// El botón de Luma está disponible en el panel principal.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumatek_mobile/core/api_client.dart';
import 'package:lumatek_mobile/screens/home_shell.dart';
import 'package:lumatek_mobile/screens/luma_chat_screen.dart';
import 'package:lumatek_mobile/services/auth_service.dart';
import 'package:lumatek_mobile/services/lumatek_api.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('HomeShell muestra el botón de Luma', (tester) async {
    // Sin servidor: las pestañas muestran su error y no importa para esta prueba.
    final client = ApiClient(client: MockClient((_) async => http.Response('{}', 500)));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthService(client)),
          Provider(create: (_) => LumatekApi(client)),
        ],
        child: const MaterialApp(home: HomeShell()),
      ),
    );
    await tester.pump();

    expect(find.byTooltip('Abrir a Luma'), findsOneWidget);
  });

  // Las pestañas viven a la vez (IndexedStack): sus botones flotantes necesitan
  // etiquetas Hero distintas o cualquier navegación desde el panel falla.
  testWidgets('abrir Luma desde el panel no choca con los botones de las pestañas', (tester) async {
    final client = ApiClient(client: MockClient((_) async => http.Response('{"data":[]}', 200)));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthService(client)),
          Provider(create: (_) => LumatekApi(client)),
        ],
        child: const MaterialApp(home: HomeShell()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Abrir a Luma'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(LumaChatScreen), findsOneWidget);
  });
}
