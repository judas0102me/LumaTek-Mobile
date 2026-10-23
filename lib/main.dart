import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/api_client.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home_shell.dart';
import 'screens/platform_only_screen.dart';
import 'services/auth_service.dart';
import 'services/lumatek_api.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');

  final client = ApiClient();
  final auth = AuthService(client);
  await auth.restore();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        Provider(create: (_) => LumatekApi(client)),
      ],
      child: const LumatekApp(),
    ),
  );
}

class LumatekApp extends StatelessWidget {
  const LumatekApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LumaTek',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      locale: const Locale('es'),
      supportedLocales: const [Locale('es'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const AuthGate(),
    );
  }
}

/// Muestra el login o el panel según la sesión.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();

    return switch (auth.status) {
      AuthStatus.loading => const Scaffold(body: Center(child: CircularProgressIndicator())),
      AuthStatus.signedOut => const LoginScreen(),
      // El superadmin no tiene empresa: todas las pantallas del panel le responderían 403.
      AuthStatus.signedIn when auth.user?.role == 'superadmin' => const PlatformOnlyScreen(),
      AuthStatus.signedIn => const HomeShell(),
    };
  }
}
