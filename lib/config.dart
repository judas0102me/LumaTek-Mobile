import 'dart:io';

/// Configuración de la app.
///
/// Los valores se pueden cambiar al ejecutar con --dart-define, por ejemplo:
///   flutter run --dart-define=API_URL=http://192.168.1.50:8000/api
class AppConfig {
  AppConfig._();

  static const String _apiUrlOverride = String.fromEnvironment('API_URL');

  /// URL base de la API de Laravel.
  ///
  /// - Emulador de Android: 10.0.2.2 apunta al localhost de la Mac.
  /// - Simulador de iOS: localhost funciona directo.
  /// - Celular físico: usa API_URL con la IP de la Mac en tu red.
  static String get apiUrl {
    if (_apiUrlOverride.isNotEmpty) {
      return _apiUrlOverride;
    }

    return Platform.isAndroid
        ? 'http://10.0.2.2:8000/api'
        : 'http://localhost:8000/api';
  }

  /// ID de cliente WEB de Google (el mismo GOOGLE_CLIENT_ID del .env de Laravel).
  /// Google lo usa como "audiencia" del id_token que validamos en el backend.
  static const String googleServerClientId =
      String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

  /// ID de cliente de iOS (solo se necesita para iniciar sesión con Google en iPhone).
  static const String googleIosClientId =
      String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

  static bool get googleEnabled => googleServerClientId.isNotEmpty;

  /// Página pública de Términos y Condiciones (la sirve Laravel, fuera de /api).
  static String get termsUrl => termsUrlFrom(apiUrl);

  static String termsUrlFrom(String apiUrl) {
    var base = apiUrl.endsWith('/') ? apiUrl.substring(0, apiUrl.length - 1) : apiUrl;
    if (base.endsWith('/api')) base = base.substring(0, base.length - 4);
    return '$base/terminos';
  }
}
