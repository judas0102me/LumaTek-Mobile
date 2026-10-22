// Verifica el envío multipart (usado por el chat de Luma) sin red real.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumatek_mobile/core/api_client.dart';

void main() {
  test('postMultipart envía campos, archivo y token', () async {
    late http.Request sent;
    final client = ApiClient(
      client: MockClient((request) async {
        sent = request;
        return http.Response(jsonEncode({'reply': 'Hola'}), 200);
      }),
    )..token = 'jwt-123';

    final json = await client.postMultipart(
      '/chat',
      fields: {'messages': '[{"role":"user","content":"hola"}]'},
      file: MultipartUpload(field: 'image', bytes: [1, 2, 3], filename: 'foto.jpg'),
    );

    expect(json['reply'], 'Hola');
    expect(sent.method, 'POST');
    expect(sent.url.path, endsWith('/chat'));
    expect(sent.headers['Authorization'], 'Bearer jwt-123');
    expect(sent.headers['Accept'], 'application/json');
    expect(sent.headers['Content-Type'], startsWith('multipart/form-data'));

    final body = latin1.decode(sent.bodyBytes);
    expect(body, contains('name="messages"'));
    expect(body, contains('[{"role":"user","content":"hola"}]'));
    expect(body, contains('name="image"; filename="foto.jpg"'));
  });

  test('postMultipart convierte el error de Laravel en ApiException', () async {
    final client = ApiClient(
      client: MockClient(
        (_) async => http.Response.bytes(
          utf8.encode(
            jsonEncode({'code': 'chat_limit_reached', 'message': 'Alcanzaste el límite.'}),
          ),
          429,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );

    expect(
      () => client.postMultipart('/chat', fields: {'messages': '[]'}),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 429)
            .having((e) => e.message, 'message', 'Alcanzaste el límite.')
            .having((e) => e.body['code'], 'code', 'chat_limit_reached'),
      ),
    );
  });
}
