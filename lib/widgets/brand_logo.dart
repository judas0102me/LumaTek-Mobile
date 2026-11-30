import 'package:flutter/material.dart';

/// Logo de LumaTek, el mismo de la web (public/images/lumatek-logo.png).
///
/// Es verde sobre fondo transparente: en modo oscuro va sobre una tarjeta
/// blanca para que se lea, igual que en el pie de la portada web.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.width = 220});

  /// Ancho del logo en pantallas angostas de la web (auth.css).
  final double width;

  static const darkCardKey = Key('brand-logo-dark-card');

  @override
  Widget build(BuildContext context) {
    final logo = Image.asset(
      'assets/images/lumatek-logo.png',
      width: width,
      semanticLabel: 'LumaTek',
    );

    if (Theme.of(context).brightness != Brightness.dark) return logo;

    return Container(
      key: darkCardKey,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: logo,
    );
  }
}
