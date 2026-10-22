import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/models.dart';
import '../services/luma_chat_controller.dart';
import '../theme.dart';
import '../widgets/luma_text.dart';

/// Elige una foto (cámara o galería). Se puede reemplazar en pruebas.
typedef LumaImagePicker = Future<ChatImage?> Function(ImageSource source);

/// Cuánto sube el botón de Luma en las pestañas que ya tienen su propio botón
/// flotante (Invernaderos y Riego), para no taparlo.
double lumaButtonLift({required int tabIndex}) =>
    const {1, 3}.contains(tabIndex) ? 72 : 0;

/// Botón flotante que abre el chat de Luma.
class LumaButton extends StatelessWidget {
  const LumaButton({super.key, required this.controller, this.lift = 0});

  final LumaChatController controller;
  final double lift;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: lift),
      child: FloatingActionButton(
        // Las pestañas tienen sus propios botones flotantes: evita choques de Hero.
        heroTag: 'luma-button',
        tooltip: 'Abrir a Luma',
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => LumaChatScreen(controller: controller)),
        ),
        child: const Icon(Icons.forum_rounded),
      ),
    );
  }
}

/// Chat con Luma, el asistente de LumaTek.
class LumaChatScreen extends StatefulWidget {
  const LumaChatScreen({super.key, required this.controller, this.pickImage});

  final LumaChatController controller;
  final LumaImagePicker? pickImage;

  @override
  State<LumaChatScreen> createState() => _LumaChatScreenState();
}

class _LumaChatScreenState extends State<LumaChatScreen> {
  static const _suggestions = [
    ('Resumen de mis invernaderos', 'Dame un resumen de mis invernaderos.', false),
    ('¿Qué alertas debo atender?', '¿Qué alertas debo atender primero?', false),
    ('Analizar foto de una plaga', LumaChatController.photoQuestion, true),
  ];

  final _input = TextEditingController();
  final _scroll = ScrollController();

  ChatImage? _image;

  LumaChatController get _chat => widget.controller;

  @override
  void initState() {
    super.initState();
    _chat.addListener(_scrollToEnd);
  }

  @override
  void dispose() {
    _chat.removeListener(_scrollToEnd);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send([String? text]) async {
    final sent = await _chat.send(text ?? _input.text, image: _image);

    if (sent && mounted) {
      setState(() {
        _input.clear();
        _image = null;
      });
    }
  }

  Future<ChatImage?> _defaultPicker(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1568,
      maxHeight: 1568,
      imageQuality: 85,
    );

    if (file == null) return null;

    return ChatImage(bytes: await file.readAsBytes(), filename: file.name);
  }

  Future<void> _attachPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tomar foto'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Elegir de la galería'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    final image = await (widget.pickImage ?? _defaultPicker)(source);

    if (image != null && mounted) {
      setState(() => _image = image);
    }
  }

  void _useSuggestion(String question, bool photo) {
    if (photo) {
      _input.text = question;
      _attachPhoto();

      return;
    }

    _send(question);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: _chat,
      builder: (context, _) {
        final messages = _chat.messages;

        return Scaffold(
          appBar: AppBar(
            title: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Luma'),
                Text(
                  'Asistente de LumaTek',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
                ),
              ],
            ),
            actions: [
              if (_chat.remainingToday != null)
                Center(
                  child: Text(
                    'Quedan ${_chat.remainingToday} hoy',
                    style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                  ),
                ),
              IconButton(
                tooltip: 'Nueva conversación',
                icon: const Icon(Icons.refresh),
                onPressed: _chat.sending ? null : _chat.reset,
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: messages.isEmpty && !_chat.sending
                      ? _EmptyChat(
                          suggestions: _suggestions,
                          onTap: _useSuggestion,
                        )
                      : ListView(
                          controller: _scroll,
                          padding: const EdgeInsets.all(16),
                          children: [
                            for (final message in messages) _Bubble(message: message),
                            if (_chat.sending)
                              const _Bubble(
                                message: ChatTurn(role: 'assistant', content: 'Luma está pensando…'),
                                pending: true,
                              ),
                          ],
                        ),
                ),
                if (_chat.error != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: LumaColors.warningBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _chat.error!,
                      style: const TextStyle(color: LumaColors.warning, fontSize: 13),
                    ),
                  ),
                _Composer(
                  input: _input,
                  image: _image,
                  sending: _chat.sending,
                  onAttach: _attachPhoto,
                  onRemoveImage: () => setState(() => _image = null),
                  onSend: _send,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat({required this.suggestions, required this.onTap});

  final List<(String, String, bool)> suggestions;
  final void Function(String question, bool photo) onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 24),
        CircleAvatar(
          radius: 28,
          backgroundColor: scheme.primary,
          child: Icon(Icons.forum_rounded, color: scheme.onPrimary),
        ),
        const SizedBox(height: 16),
        Text(
          'Hola, soy Luma',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(
          'Conozco el estado de tus invernaderos, te doy consejos agronómicos '
          'y reviso fotos de posibles plagas.',
          textAlign: TextAlign.center,
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        for (final (label, question, photo) in suggestions)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton(
              onPressed: () => onTap(question, photo),
              child: Text(label),
            ),
          ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, this.pending = false});

  final ChatTurn message;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isUser = message.role == 'user';
    final color = isUser ? scheme.onPrimary : scheme.onSurface;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.82),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isUser ? scheme.primary : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(isUser ? 14 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 14),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.hadImage)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '📷 imagen enviada',
                  style: TextStyle(fontSize: 11, color: color.withValues(alpha: .8)),
                ),
              ),
            if (isUser || pending)
              Text(
                message.content,
                style: TextStyle(
                  color: color,
                  fontStyle: pending ? FontStyle.italic : null,
                ),
              )
            else
              LumaText(message.content, style: TextStyle(color: color, fontSize: 14, height: 1.4)),
          ],
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.input,
    required this.image,
    required this.sending,
    required this.onAttach,
    required this.onRemoveImage,
    required this.onSend,
  });

  final TextEditingController input;
  final ChatImage? image;
  final bool sending;
  final VoidCallback onAttach;
  final VoidCallback onRemoveImage;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (image != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8, left: 8),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      Uint8List.fromList(image!.bytes),
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(image!.filename, overflow: TextOverflow.ellipsis)),
                  IconButton(
                    tooltip: 'Quitar foto',
                    icon: const Icon(Icons.close),
                    onPressed: sending ? null : onRemoveImage,
                  ),
                ],
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                tooltip: 'Adjuntar foto',
                icon: const Icon(Icons.add_a_photo_outlined),
                onPressed: sending ? null : onAttach,
              ),
              Expanded(
                child: TextField(
                  controller: input,
                  enabled: !sending,
                  minLines: 1,
                  maxLines: 5,
                  maxLength: 4000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Pregúntale a Luma…',
                    counterText: '',
                  ),
                ),
              ),
              IconButton.filled(
                tooltip: 'Enviar',
                icon: sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded),
                onPressed: sending ? null : onSend,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
