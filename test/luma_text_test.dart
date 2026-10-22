// Formato de las respuestas de Luma: **negritas**, listas con "- " o "* " y párrafos.

import 'package:flutter_test/flutter_test.dart';
import 'package:lumatek_mobile/widgets/luma_text.dart';

String describe(List<LumaBlock> blocks) => blocks
    .map((b) => '${b.bullet ? '•' : '¶'}${b.spans.map((s) => s.bold ? '[${s.text}]' : s.text).join()}')
    .join('|');

void main() {
  test('negritas dentro de un párrafo', () {
    expect(
      describe(parseLumaMarkdown('Temperatura **31 °C** en la **Zona A**.')),
      '¶Temperatura [31 °C] en la [Zona A].',
    );
  });

  test('listas con guion o asterisco y párrafos separados', () {
    expect(
      describe(parseLumaMarkdown('Resumen:\n- Riego: **ok**\n* 1 alerta\n\nRevisa la Zona A.')),
      '¶Resumen:|•Riego: [ok]|•1 alerta|¶Revisa la Zona A.',
    );
  });

  test('un ** sin cerrar se muestra tal cual', () {
    expect(describe(parseLumaMarkdown('5 ** 2')), '¶5 ** 2');
  });

  test('el HTML se muestra como texto', () {
    expect(describe(parseLumaMarkdown('<b>hola</b>')), '¶<b>hola</b>');
  });

  test('texto vacío no genera bloques', () {
    expect(parseLumaMarkdown('\n\n'), isEmpty);
  });
}
