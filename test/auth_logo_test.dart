// El logo de las pantallas de acceso es el mismo de la web: 220 px de ancho,
// alineado a la izquierda y, en modo oscuro, sobre una tarjeta blanca.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumatek_mobile/screens/auth/auth_layout.dart';
import 'package:lumatek_mobile/widgets/brand_logo.dart';

Future<void> pumpLayout(WidgetTester tester, Brightness brightness) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(brightness: brightness),
      home: const AuthLayout(title: 'Bienvenido', subtitle: 'Prueba', child: SizedBox()),
    ),
  );
  // El cambio de tema se anima; esperar a que termine.
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('usa el logo de la web a 220 px, alineado a la izquierda', (tester) async {
    await pumpLayout(tester, Brightness.light);

    final image = tester.widget<Image>(find.descendant(of: find.byType(BrandLogo), matching: find.byType(Image)));
    expect((image.image as AssetImage).assetName, 'assets/images/lumatek-logo.png');
    expect(image.width, 220);

    final logoLeft = tester.getTopLeft(find.byType(BrandLogo)).dx;
    final titleLeft = tester.getTopLeft(find.text('Bienvenido')).dx;
    expect(logoLeft, titleLeft);
  });

  testWidgets('en modo claro no lleva tarjeta; en modo oscuro sí', (tester) async {
    await pumpLayout(tester, Brightness.light);
    expect(find.byKey(BrandLogo.darkCardKey), findsNothing);

    await pumpLayout(tester, Brightness.dark);
    expect(find.byKey(BrandLogo.darkCardKey), findsOneWidget);
  });
}
