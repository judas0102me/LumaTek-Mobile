// El superadmin no tiene empresa: la app le indica usar la web en lugar de
// mostrar un panel donde todo responde 403.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumatek_mobile/core/api_client.dart';
import 'package:lumatek_mobile/main.dart';
import 'package:lumatek_mobile/models/models.dart';
import 'package:lumatek_mobile/screens/home_shell.dart';
import 'package:lumatek_mobile/screens/platform_only_screen.dart';
import 'package:lumatek_mobile/services/auth_service.dart';
import 'package:lumatek_mobile/services/lumatek_api.dart';
import 'package:provider/provider.dart';

Future<void> signInAs(WidgetTester tester, String role, {int? companyId}) async {
  final client = ApiClient(client: MockClient((_) async => http.Response('{"data":[]}', 200)));
  final auth = AuthService(client)
    ..status = AuthStatus.signedIn
    ..user = AppUser(id: 1, name: 'Ana', email: 'ana@example.com', companyId: companyId, role: role);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        Provider(create: (_) => LumatekApi(client)),
      ],
      child: const MaterialApp(home: AuthGate()),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('el superadmin ve el aviso de usar la versión web', (tester) async {
    await signInAs(tester, 'superadmin');

    expect(find.byType(PlatformOnlyScreen), findsOneWidget);
    expect(find.textContaining('solo está disponible en la versión web'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Cerrar sesión'), findsOneWidget);
    expect(find.byType(HomeShell), findsNothing);
  });

  testWidgets('un usuario de empresa entra al panel', (tester) async {
    await signInAs(tester, 'company_admin', companyId: 3);

    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.byType(PlatformOnlyScreen), findsNothing);
  });
}
