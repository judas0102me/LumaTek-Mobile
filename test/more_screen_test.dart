// La entrada "Mi suscripción" en "Más" (como en la web, para administradores).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumatek_mobile/core/api_client.dart';
import 'package:lumatek_mobile/models/models.dart';
import 'package:lumatek_mobile/screens/more_screen.dart';
import 'package:lumatek_mobile/services/auth_service.dart';
import 'package:provider/provider.dart';

Future<void> openAs(WidgetTester tester, String role) async {
  final auth = AuthService(ApiClient())
    ..user = AppUser(id: 1, name: 'Ana', email: 'ana@example.com', companyId: 1, role: role);

  await tester.pumpWidget(
    ChangeNotifierProvider.value(value: auth, child: const MaterialApp(home: MoreScreen())),
  );
}

void main() {
  testWidgets('el administrador ve Mi suscripción', (tester) async {
    await openAs(tester, 'company_admin');

    expect(find.text('Mi suscripción'), findsOneWidget);
  });

  testWidgets('el empleado no ve Mi suscripción', (tester) async {
    await openAs(tester, 'employee');

    expect(find.text('Mi suscripción'), findsNothing);
  });
}
