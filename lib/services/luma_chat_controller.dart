import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/models.dart';

/// Lo que necesita el chat de Luma de la API (permite usar una API falsa en pruebas).
abstract interface class LumaChatApi {
  Future<ChatReply> chat(List<ChatTurn> messages, {ChatImage? image});
}

/// Conversación con Luma.
///
/// El historial vive solo en memoria: se pierde al cerrar sesión o la app,
/// igual que en la web. Cada envío manda el historial completo (docs/chatbot.md).
class LumaChatController extends ChangeNotifier {
  LumaChatController(this._api);

  final LumaChatApi _api;

  /// Máximo de mensajes que acepta el backend.
  static const maxMessages = 20;

  static const photoQuestion = '¿Qué plaga o problema ves en esta foto?';

  final List<ChatTurn> _messages = [];

  List<ChatTurn> get messages => List.unmodifiable(_messages);

  bool sending = false;
  String? error;
  int? remainingToday;

  /// Envía una pregunta. Devuelve false si no se envió o falló;
  /// en ese caso la pregunta no se guarda para que los roles sigan alternándose.
  Future<bool> send(String text, {ChatImage? image}) async {
    var question = text.trim();

    if (question.isEmpty && image != null) {
      question = photoQuestion;
    }

    if (question.isEmpty || sending) {
      return false;
    }

    sending = true;
    error = null;
    notifyListeners();

    try {
      final reply = await _api.chat(_payload(question), image: image);

      _messages
        ..add(ChatTurn(role: 'user', content: question, hadImage: image != null))
        ..add(ChatTurn(role: 'assistant', content: reply.reply));
      remainingToday = reply.remainingToday ?? remainingToday;

      return true;
    } on ApiException catch (e) {
      error = e.message;

      return false;
    } catch (_) {
      error = 'No fue posible obtener respuesta. Intenta de nuevo.';

      return false;
    } finally {
      sending = false;
      notifyListeners();
    }
  }

  /// Nueva conversación.
  void reset() {
    _messages.clear();
    error = null;
    notifyListeners();
  }

  /// Últimos mensajes con la pregunta nueva al final, empezando siempre por el usuario.
  List<ChatTurn> _payload(String question) {
    final all = [..._messages, ChatTurn(role: 'user', content: question)];
    final recent = all.length > maxMessages ? all.sublist(all.length - maxMessages) : all;

    return recent.skipWhile((m) => m.role != 'user').toList();
  }
}
