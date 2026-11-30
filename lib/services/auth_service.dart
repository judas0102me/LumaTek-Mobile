import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../config.dart';
import '../core/api_client.dart';
import '../core/json.dart';
import '../models/models.dart';

/// Se lanza cuando la cuenta de Google es nueva y falta el nombre de la empresa.
class CompanyRequiredException implements Exception {
  CompanyRequiredException({required this.name, required this.email, required this.idToken});

  final String name;
  final String email;
  final String idToken;
}

enum AuthStatus { loading, signedOut, signedIn }

/// Maneja la sesión: login, registro, Google y cierre de sesión.
///
/// El JWT se guarda en almacenamiento seguro (Keychain / Keystore),
/// así la sesión sigue abierta al cerrar la app.
class AuthService extends ChangeNotifier {
  AuthService(this.client) {
    client.onUnauthorized = () {
      if (status == AuthStatus.signedIn) {
        logout(expired: true);
      }
    };
  }

  final ApiClient client;

  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'lumatek_access_token';
  static const _userKey = 'lumatek_user';

  AuthStatus status = AuthStatus.loading;
  AppUser? user;

  /// Mensaje para mostrar en el login (por ejemplo, "Tu sesión expiró").
  String? notice;

  bool _googleReady = false;

  /*
  |--------------------------------------------------------------------------
  | Restaurar sesión al abrir la app
  |--------------------------------------------------------------------------
  */

  Future<void> restore() async {
    try {
      final token = await _storage.read(key: _tokenKey);
      final userJson = await _storage.read(key: _userKey);

      if (token != null && userJson != null) {
        client.token = token;
        user = AppUser.fromJson(asMap(jsonDecode(userJson)));
        status = AuthStatus.signedIn;
      } else {
        status = AuthStatus.signedOut;
      }
    } catch (_) {
      status = AuthStatus.signedOut;
    }
    notifyListeners();
  }

  /*
  |--------------------------------------------------------------------------
  | Correo y contraseña
  |--------------------------------------------------------------------------
  */

  Future<void> login(String email, String password) async {
    final json = await client.post('/login', {
      'email': email.trim(),
      'password': password,
    });
    await _saveSession(json);
  }

  Future<String> register({
    required String companyName,
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required bool termsAccepted,
  }) async {
    final json = await client.post('/register', {
      'company_name': companyName.trim(),
      'name': name.trim(),
      'email': email.trim(),
      'password': password,
      'password_confirmation': passwordConfirmation,
      'terms_accepted': termsAccepted,
    });
    return asString(json['message']) ?? 'Registro realizado. Revisa tu correo para verificar tu cuenta.';
  }

  Future<String> forgotPassword(String email) async {
    final json = await client.post('/forgot-password', {'email': email.trim()});
    return asString(json['message']) ??
        'Si el correo está registrado, recibirás un enlace para restablecer tu contraseña.';
  }

  /*
  |--------------------------------------------------------------------------
  | Google
  |--------------------------------------------------------------------------
  */

  Future<void> _ensureGoogle() async {
    if (_googleReady) return;
    await GoogleSignIn.instance.initialize(
      clientId: AppConfig.googleIosClientId.isEmpty ? null : AppConfig.googleIosClientId,
      serverClientId: AppConfig.googleServerClientId,
    );
    _googleReady = true;
  }

  /// Devuelve false si el usuario cerró la ventana de Google.
  /// Lanza [CompanyRequiredException] si la cuenta es nueva.
  Future<bool> loginWithGoogle() async {
    await _ensureGoogle();

    final GoogleSignInAccount account;
    try {
      account = await GoogleSignIn.instance.authenticate();
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return false;
      throw ApiException('No fue posible iniciar sesión con Google (${error.code.name}).');
    }

    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw ApiException('Google no devolvió un token válido. Revisa GOOGLE_SERVER_CLIENT_ID.');
    }

    await _sendGoogleToken(idToken);
    return true;
  }

  /// Segundo paso para cuentas nuevas: crea la empresa y entra.
  Future<void> completeGoogleSignup(String idToken, String companyName) =>
      _sendGoogleToken(idToken, companyName: companyName.trim(), termsAccepted: true);

  Future<void> _sendGoogleToken(String idToken, {String? companyName, bool termsAccepted = false}) async {
    try {
      final json = await client.post('/auth/google', {
        'id_token': idToken,
        'company_name': companyName,
        // Solo al crear la cuenta; el inicio de sesión normal no lo manda.
        if (termsAccepted) 'terms_accepted': true,
      });
      await _saveSession(json);
    } on ApiException catch (error) {
      if (error.body['code'] == 'company_required') {
        throw CompanyRequiredException(
          name: asString(error.body['name']) ?? '',
          email: asString(error.body['email']) ?? '',
          idToken: idToken,
        );
      }
      rethrow;
    }
  }

  /*
  |--------------------------------------------------------------------------
  | Sesión
  |--------------------------------------------------------------------------
  */

  Future<void> _saveSession(Json json) async {
    final token = asString(json['access_token']);
    if (token == null) {
      throw ApiException('El servidor no devolvió el token de acceso.');
    }

    client.token = token;
    user = AppUser.fromJson(asMap(json['user']));
    notice = null;

    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _userKey, value: jsonEncode(user!.toJson()));

    status = AuthStatus.signedIn;
    notifyListeners();
  }

  Future<void> logout({bool expired = false}) async {
    client.token = null;
    user = null;
    notice = expired ? 'Tu sesión expiró. Inicia sesión nuevamente.' : null;

    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userKey);

    if (_googleReady) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // No importa si falla: la sesión de LumaTek ya se cerró.
      }
    }

    status = AuthStatus.signedOut;
    notifyListeners();
  }
}
