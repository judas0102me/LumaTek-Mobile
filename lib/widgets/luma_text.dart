import 'package:flutter/material.dart';

/// Fragmento de texto, en negrita o normal.
class LumaSpan {
  const LumaSpan(this.text, {this.bold = false});

  final String text;
  final bool bold;
}

/// Párrafo o elemento de lista.
class LumaBlock {
  const LumaBlock(this.spans, {this.bullet = false});

  final List<LumaSpan> spans;
  final bool bullet;
}

final _bulletPattern = RegExp(r'^\s*[-*]\s+(.*)$');
final _boldPattern = RegExp(r'\*\*(.+?)\*\*');

/// Convierte el markdown sencillo de Luma (negritas, listas y párrafos) en bloques.
/// Todo lo demás se muestra como texto tal cual.
List<LumaBlock> parseLumaMarkdown(String text) {
  final blocks = <LumaBlock>[];

  for (final rawLine in text.split('\n')) {
    final line = rawLine.trimRight();

    if (line.trim().isEmpty) {
      continue;
    }

    final bullet = _bulletPattern.firstMatch(line);

    blocks.add(
      LumaBlock(
        _spans(bullet != null ? bullet.group(1)! : line),
        bullet: bullet != null,
      ),
    );
  }

  return blocks;
}

List<LumaSpan> _spans(String line) {
  final spans = <LumaSpan>[];
  var start = 0;

  for (final match in _boldPattern.allMatches(line)) {
    if (match.start > start) {
      spans.add(LumaSpan(line.substring(start, match.start)));
    }

    spans.add(LumaSpan(match.group(1)!, bold: true));
    start = match.end;
  }

  if (start < line.length) {
    spans.add(LumaSpan(line.substring(start)));
  }

  return spans;
}

/// Muestra una respuesta de Luma con su formato.
class LumaText extends StatelessWidget {
  const LumaText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final base = style ?? DefaultTextStyle.of(context).style;
    final blocks = parseLumaMarkdown(text);

    TextSpan rich(LumaBlock block) => TextSpan(
          style: base,
          children: [
            for (final span in block.spans)
              TextSpan(
                text: span.text,
                style: span.bold ? const TextStyle(fontWeight: FontWeight.w700) : null,
              ),
          ],
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < blocks.length; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : (blocks[i].bullet ? 3 : 8)),
            child: blocks[i].bullet
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('•  ', style: base),
                      Expanded(child: Text.rich(rich(blocks[i]))),
                    ],
                  )
                : Text.rich(rich(blocks[i])),
          ),
      ],
    );
  }
}
