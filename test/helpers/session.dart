import 'package:flutter/material.dart';
import 'package:lumatek_mobile/core/api_client.dart';
import 'package:lumatek_mobile/models/models.dart';
import 'package:lumatek_mobile/services/auth_service.dart';
import 'package:lumatek_mobile/services/lumatek_api.dart';
import 'package:provider/provider.dart';

/// Pantalla con la API simulada y una sesión iniciada (administrador por defecto).
Widget withSession(ApiClient client, Widget home, {String role = 'company_admin'}) {
  final auth = AuthService(client)
    ..user = AppUser(id: 1, name: 'Ana', email: 'ana@example.com', companyId: 1, role: role);

  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: auth),
      Provider(create: (_) => LumatekApi(client)),
    ],
    child: MaterialApp(home: home),
  );
}
