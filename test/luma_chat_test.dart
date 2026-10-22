// Chat de Luma: modelo, envío a la API y reglas del historial (docs/chatbot.md del backend).

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lumatek_mobile/core/api_client.dart';
import 'package:lumatek_mobile/core/json.dart';
import 'package:lumatek_mobile/models/models.dart';
import 'package:lumatek_mobile/services/luma_chat_controller.dart';
import 'package:lumatek_mobile/services/lumatek_api.dart';

Json fixture(String name) =>
    jsonDecode(File('test/fixtures/$name.json').readAsStringSync()) as Json;

/// API falsa: registra lo que recibe y responde o falla según se indique.
class FakeLumaApi implements LumaChatApi {
  final calls = <({List<ChatTurn> messages, ChatImage? image})>[];
  Object? error;
  int remaining = 49;

  @override
  Future<ChatReply> chat(List<ChatTurn> messages, {ChatImage? image}) async {
    calls.add((messages: messages, image: image));
    if (error != null) throw error!;
    return ChatReply(reply: 'Respuesta ${calls.length}', remainingToday: remaining--);
  }
}

void main() {
  test('ChatReply lee la respuesta real del endpoint', () {
    final reply = ChatReply.fromJson(fixture('chat'));
    expect(reply.reply, startsWith('**Invernadero Norte**'));
    expect(reply.remainingToday, 49);
  });

  test('LumatekApi.chat envía el historial como JSON y la foto como archivo', () async {
    late http.Request sent;
    final api = LumatekApi(
      ApiClient(
        client: MockClient((request) async {
          sent = request;
          return http.Response(jsonEncode({'reply': 'ok', 'remaining_today': 3}), 200);
        }),
      ),
    );

    final reply = await api.chat(
      [const ChatTurn(role: 'user', content: 'hola')],
      image: const ChatImage(bytes: [9, 9], filename: 'hoja.jpg'),
    );

    expect(reply.remainingToday, 3);
    final body = latin1.decode(sent.bodyBytes);
    expect(body, contains('[{"role":"user","content":"hola"}]'));
    expect(body, contains('name="image"; filename="hoja.jpg"'));
  });

  group('LumaChatController', () {
    late FakeLumaApi api;
    late LumaChatController chat;

    setUp(() {
      api = FakeLumaApi();
      chat = LumaChatController(api);
    });

    test('guarda la pregunta y la respuesta, y el restante del día', () async {
      expect(await chat.send('¿Cómo están mis invernaderos?'), isTrue);

      expect(chat.messages.map((m) => m.role), ['user', 'assistant']);
      expect(chat.messages.last.content, 'Respuesta 1');
      expect(chat.remainingToday, 49);
      expect(chat.sending, isFalse);
      expect(chat.error, isNull);
    });

    test('envía el historial completo con la pregunta nueva al final', () async {
      await chat.send('hola');
      await chat.send('¿y las alertas?');

      final sent = api.calls.last.messages;
      expect(sent.map((m) => m.role), ['user', 'assistant', 'user']);
      expect(sent.last.content, '¿y las alertas?');
    });

    test('manda como máximo 20 mensajes y siempre empieza con el usuario', () async {
      for (var i = 0; i < 12; i++) {
        await chat.send('pregunta $i');
      }

      final sent = api.calls.last.messages;
      expect(sent.length, lessThanOrEqualTo(20));
      expect(sent.first.role, 'user');
      expect(sent.last.content, 'pregunta 11');
    });

    test('si falla, no guarda la pregunta y muestra el mensaje del servidor', () async {
      api.error = ApiException('Alcanzaste el límite de mensajes del asistente por hoy.', statusCode: 429);

      expect(await chat.send('hola'), isFalse);

      expect(chat.messages, isEmpty);
      expect(chat.error, 'Alcanzaste el límite de mensajes del asistente por hoy.');
      expect(chat.sending, isFalse);
    });

    test('foto sin texto usa una pregunta por defecto y marca el mensaje', () async {
      await chat.send('  ', image: const ChatImage(bytes: [1], filename: 'foto.jpg'));

      expect(api.calls.single.image, isNotNull);
      expect(chat.messages.first.content, '¿Qué plaga o problema ves en esta foto?');
      expect(chat.messages.first.hadImage, isTrue);
    });

    test('no envía mensajes vacíos', () async {
      expect(await chat.send('   '), isFalse);
      expect(api.calls, isEmpty);
    });

    test('nueva conversación limpia el historial y el error', () async {
      await chat.send('hola');
      api.error = ApiException('fallo');
      await chat.send('otra');

      chat.reset();

      expect(chat.messages, isEmpty);
      expect(chat.error, isNull);
    });
  });
}
