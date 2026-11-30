import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config.dart';
import 'json.dart';

/// Error devuelto por la API, con el mensaje listo para mostrar.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.body = const {}});

  final String message;
  final int? statusCode;
  final Json body;

  /// Errores de validación de Laravel: {"campo": ["mensaje"]}.
  Map<String, List<String>> get fieldErrors {
    final errors = asMap(body['errors']);
    return errors.map(
      (key, value) => MapEntry(
        key,
        value is List ? value.map((e) => e.toString()).toList() : [value.toString()],
      ),
    );
  }

  @override
  String toString() => message;
}

/// Archivo para enviar en una petición multipart.
class MultipartUpload {
  const MultipartUpload({
    required this.field,
    required this.bytes,
    required this.filename,
  });

  final String field;
  final List<int> bytes;
  final String filename;
}

/// Cliente HTTP con el JWT de la sesión.
class ApiClient {
  ApiClient({http.Client? client}) : _http = client ?? http.Client();

  final http.Client _http;

  String? token;

  /// Se llama cuando la API responde 401 (token vencido o inválido).
  void Function()? onUnauthorized;

  static const _timeout = Duration(seconds: 20);

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final cleanQuery = <String, String>{};
    query?.forEach((key, value) {
      if (value != null && value.toString().isNotEmpty) {
        cleanQuery[key] = value.toString();
      }
    });

    final uri = Uri.parse('${AppConfig.apiUrl}$path');
    return cleanQuery.isEmpty ? uri : uri.replace(queryParameters: cleanQuery);
  }

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Future<Json> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _http.get(_uri(path, query), headers: _headers));

  Future<Json> post(String path, [Json? body]) => _send(
        () => _http.post(_uri(path), headers: _headers, body: jsonEncode(body ?? {})),
      );

  Future<Json> put(String path, [Json? body]) => _send(
        () => _http.put(_uri(path), headers: _headers, body: jsonEncode(body ?? {})),
      );

  Future<Json> patch(String path, [Json? body]) => _send(
        () => _http.patch(_uri(path), headers: _headers, body: jsonEncode(body ?? {})),
      );

  Future<Json> delete(String path) => _send(() => _http.delete(_uri(path), headers: _headers));

  /// Envía un formulario multipart (por ejemplo, el chat de Luma con una foto).
  Future<Json> postMultipart(
    String path, {
    Map<String, String> fields = const {},
    MultipartUpload? file,
    Duration timeout = _timeout,
  }) {
    return _send(() async {
      final request = http.MultipartRequest('POST', _uri(path))
        ..headers.addAll({
          'Accept': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        })
        ..fields.addAll(fields);

      if (file != null) {
        request.files.add(
          http.MultipartFile.fromBytes(file.field, file.bytes, filename: file.filename),
        );
      }

      return http.Response.fromStream(await _http.send(request));
    }, timeout: timeout);
  }

  /// Descarga un archivo (por ejemplo, el PDF de reportes).
  Future<List<int>> download(String path, {Map<String, dynamic>? query}) async {
    final response = await _guard(
      () => _http.get(
        _uri(path, query),
        headers: {..._headers, 'Accept': 'application/pdf'},
      ),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.bodyBytes;
    }

    throw _toException(response);
  }

  Future<Json> _send(
    Future<http.Response> Function() request, {
    Duration timeout = _timeout,
  }) async {
    final response = await _guard(request, timeout: timeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return {};
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return decoded is Map ? Map<String, dynamic>.from(decoded) : {'data': decoded};
    }

    throw _toException(response);
  }

  Future<http.Response> _guard(
    Future<http.Response> Function() request, {
    Duration timeout = _timeout,
  }) async {
    try {
      return await request().timeout(timeout);
    } on SocketException {
      throw ApiException(
        'No fue posible conectar con el servidor. Revisa que Laravel esté encendido y la URL de la API.',
      );
    } on TimeoutException {
      throw ApiException('El servidor tardó demasiado en responder.');
    } on http.ClientException {
      throw ApiException('No fue posible conectar con el servidor.');
    }
  }

  ApiException _toException(http.Response response) {
    Json body = {};
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map) body = Map<String, dynamic>.from(decoded);
    } catch (_) {
      // La respuesta no es JSON (por ejemplo, una página de error de Laravel).
    }

    if (response.statusCode == 401 && token != null) {
      onUnauthorized?.call();
    }

    final message = asString(body['message']) ??
        switch (response.statusCode) {
          401 => 'Tu sesión expiró. Inicia sesión nuevamente.',
          403 => 'No tienes permiso para realizar esta acción.',
          404 => 'No se encontró la información solicitada.',
          429 => 'Demasiadas solicitudes. Intenta más tarde.',
          _ => 'Ocurrió un error en el servidor (${response.statusCode}).',
        };

    return ApiException(message, statusCode: response.statusCode, body: body);
  }
}
