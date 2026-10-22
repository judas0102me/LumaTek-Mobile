// Pantalla y botón de Luma con una API falsa (sin red).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumatek_mobile/core/api_client.dart';
import 'package:lumatek_mobile/models/models.dart';
import 'package:lumatek_mobile/screens/luma_chat_screen.dart';
import 'package:lumatek_mobile/services/luma_chat_controller.dart';

class FakeLumaApi implements LumaChatApi {
  Object? error;
  final questions = <String>[];

  @override
  Future<ChatReply> chat(List<ChatTurn> messages, {ChatImage? image}) async {
    questions.add(messages.last.content);
    if (error != null) throw error!;
    return ChatReply(reply: 'Tu **Invernadero Norte** está bien.', remainingToday: 49);
  }
}

void main() {
  late FakeLumaApi api;
  late LumaChatController controller;

  setUp(() {
    api = FakeLumaApi();
    controller = LumaChatController(api);
  });

  Future<void> openScreen(WidgetTester tester) => tester.pumpWidget(
        MaterialApp(home: LumaChatScreen(controller: controller)),
      );

  testWidgets('sin mensajes muestra el saludo y las sugerencias', (tester) async {
    await openScreen(tester);

    expect(find.text('Luma'), findsOneWidget);
    expect(find.text('Resumen de mis invernaderos'), findsOneWidget);
    expect(find.text('¿Qué alertas debo atender?'), findsOneWidget);
    expect(find.text('Analizar foto de una plaga'), findsOneWidget);
  });

  testWidgets('una sugerencia envía la pregunta y muestra la respuesta', (tester) async {
    await openScreen(tester);

    await tester.tap(find.text('Resumen de mis invernaderos'));
    await tester.pumpAndSettle();

    expect(api.questions, ['Dame un resumen de mis invernaderos.']);
    expect(find.text('Dame un resumen de mis invernaderos.'), findsOneWidget);
    expect(find.textContaining('Invernadero Norte', findRichText: true), findsOneWidget);
    expect(find.text('Quedan 49 hoy'), findsOneWidget);
    expect(find.text('Resumen de mis invernaderos'), findsNothing);
  });

  testWidgets('escribir y enviar limpia el campo', (tester) async {
    await openScreen(tester);

    await tester.enterText(find.byType(TextField), '¿Cómo riego tomate?');
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pumpAndSettle();

    expect(api.questions, ['¿Cómo riego tomate?']);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
  });

  testWidgets('si falla muestra el aviso y conserva lo escrito', (tester) async {
    api.error = ApiException('Alcanzaste el límite de mensajes del asistente por hoy.');
    await openScreen(tester);

    await tester.enterText(find.byType(TextField), 'hola');
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pumpAndSettle();

    expect(find.text('Alcanzaste el límite de mensajes del asistente por hoy.'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'hola');
  });

  testWidgets('nueva conversación vuelve a mostrar las sugerencias', (tester) async {
    await controller.send('hola');
    await openScreen(tester);
    expect(find.text('Resumen de mis invernaderos'), findsNothing);

    await tester.tap(find.byTooltip('Nueva conversación'));
    await tester.pumpAndSettle();

    expect(find.text('Resumen de mis invernaderos'), findsOneWidget);
  });

  testWidgets('el botón de Luma abre el chat', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(floatingActionButton: LumaButton(controller: controller)),
      ),
    );

    await tester.tap(find.byTooltip('Abrir a Luma'));
    await tester.pumpAndSettle();

    expect(find.byType(LumaChatScreen), findsOneWidget);
  });

  test('en pestañas con su propio botón, Luma sube para no taparlo', () {
    expect(lumaButtonLift(tabIndex: 0), 0);
    expect(lumaButtonLift(tabIndex: 1), greaterThan(0));
    expect(lumaButtonLift(tabIndex: 3), greaterThan(0));
  });
}
