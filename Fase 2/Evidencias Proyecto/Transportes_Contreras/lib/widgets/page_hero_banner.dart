import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Estilos disponibles del banner de cabecera.
enum HeroBannerEstilo { navy, naranja, crear }

/// Banner de cabecera de página con decoración diagonal, ícono, título,
/// subtítulo y acciones opcionales a la derecha.
///
/// - `PageHeroBanner(...)`          → estilo oscuro (listados, dashboards).
/// - `PageHeroBanner.naranja(...)`  → estilo naranjo (formularios de modificar).
/// - `PageHeroBanner.crear(...)`    → estilo verde azulado (formularios de crear).
class PageHeroBanner extends StatelessWidget {
  final IconData icon;
  final IconData? watermarkIcon;
  final String title;
  final String subtitle;
  final List<Widget> actions;
  final HeroBannerEstilo estilo;

  const PageHeroBanner({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.watermarkIcon,
    this.actions = const [],
    this.estilo = HeroBannerEstilo.navy,
  });

  const PageHeroBanner.naranja({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.watermarkIcon,
    this.actions = const [],
  }) : estilo = HeroBannerEstilo.naranja;

  const PageHeroBanner.crear({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.watermarkIcon,
    this.actions = const [],
  }) : estilo = HeroBannerEstilo.crear;

  static const Color navy = Color(0xFF0F1B33);
  static const Color navyClaro = Color(0xFF1B2A4A);

  @override
  Widget build(BuildContext context) {
    final e = switch (estilo) {
      HeroBannerEstilo.naranja => _EstiloBanner.naranja,
      HeroBannerEstilo.crear => _EstiloBanner.crear,
      HeroBannerEstilo.navy => _EstiloBanner.navy,
    };

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: BoxConstraints(minHeight: e.minHeight),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: e.gradiente,
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool ancho = constraints.maxWidth > 800;

            // En pantallas angostas se compactan ícono y espacios, y el título
            // baja de tamaño lo justo para que ninguna palabra se parta a la mitad.
            final double hPad = ancho ? e.paddingH : 20;
            final double tamIcono = ancho ? (e.iconoEnCaja ? 56 : 52) : (e.iconoEnCaja ? 44 : 40);
            final double gapH = ancho ? 18 : 12;
            final double anchoTexto = constraints.maxWidth - hPad * 2 - tamIcono - gapH * 2 - e.separadorAncho;
            final double tamTitulo = ancho ? 28 : _tamTituloAjustado(context, title, anchoTexto, 28);

            final Widget textos = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: tamTitulo,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: e.subtituloSize, color: e.subtituloColor),
                ),
              ],
            );

            final Widget iconoPrincipal = e.iconoEnCaja
                ? Container(
                    width: tamIcono,
                    height: tamIcono,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withOpacity(0.45), width: 1.4),
                    ),
                    child: Icon(icon, size: tamIcono / 2, color: Colors.white),
                  )
                : Icon(icon, size: tamIcono, color: AppColors.primary);

            final Widget cabecera = Row(
              children: [
                iconoPrincipal,
                SizedBox(width: gapH),
                Container(width: e.separadorAncho, height: e.separadorAlto, color: e.separadorColor),
                SizedBox(width: gapH),
                Expanded(child: textos),
              ],
            );

            final Widget contenido;
            if (actions.isEmpty) {
              contenido = cabecera;
            } else if (ancho) {
              contenido = Row(
                children: [
                  Expanded(child: cabecera),
                  const SizedBox(width: 16),
                  for (int i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(width: 12),
                    actions[i],
                  ],
                ],
              );
            } else {
              contenido = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  cabecera,
                  const SizedBox(height: 16),
                  for (int i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    actions[i],
                  ],
                ],
              );
            }

            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: estilo == HeroBannerEstilo.navy
                        ? _BannerPainter()
                        : _BannerNaranjaPainter(), // mismo acabado diagonal para naranja y crear
                  ),
                ),
                if (watermarkIcon != null && ancho)
                  Positioned(
                    right: actions.isEmpty ? e.marcaAguaRight : 330,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: Icon(
                        watermarkIcon,
                        size: e.marcaAguaSize,
                        color: Colors.white.withOpacity(e.marcaAguaOpacidad),
                      ),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: hPad,
                    vertical: e.paddingV,
                  ),
                  child: contenido,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Tamaño de letra más grande (≤ [base]) con el que la palabra más larga del
/// título cabe en [maxAncho]. Así el título puede partirse entre palabras,
/// pero nunca dentro de una palabra ("Trabajadore / s").
double _tamTituloAjustado(BuildContext context, String texto, double maxAncho, double base) {
  if (maxAncho <= 0) return base;
  final TextStyle estiloBase = DefaultTextStyle.of(context).style;
  double maxPalabra = 0;
  for (final p in texto.split(RegExp(r'\s+'))) {
    final tp = TextPainter(
      text: TextSpan(text: p, style: estiloBase.merge(TextStyle(fontSize: base, fontWeight: FontWeight.w700))),
      textDirection: TextDirection.ltr,
    )..layout();
    if (tp.width > maxPalabra) maxPalabra = tp.width;
  }
  if (maxPalabra <= maxAncho || maxPalabra == 0) return base;
  final double ajustado = base * maxAncho / maxPalabra * 0.96; // margen de seguridad
  return ajustado < 14 ? 14 : ajustado;
}

/// Valores visuales de cada estilo, para no llenar el build de condicionales.
class _EstiloBanner {
  const _EstiloBanner({
    required this.gradiente,
    required this.minHeight,
    required this.paddingH,
    required this.paddingV,
    required this.subtituloColor,
    required this.subtituloSize,
    required this.separadorColor,
    required this.separadorAncho,
    required this.separadorAlto,
    required this.marcaAguaOpacidad,
    required this.marcaAguaRight,
    required this.marcaAguaSize,
    required this.iconoEnCaja,
  });

  final List<Color> gradiente;
  final double minHeight;
  final double paddingH;
  final double paddingV;
  final Color subtituloColor;
  final double subtituloSize;
  final Color separadorColor;
  final double separadorAncho;
  final double separadorAlto;
  final double marcaAguaOpacidad;
  final double marcaAguaRight;
  final double marcaAguaSize;
  final bool iconoEnCaja;

  static const navy = _EstiloBanner(
    gradiente: [PageHeroBanner.navy, PageHeroBanner.navyClaro],
    minHeight: 132,
    paddingH: 32,
    paddingV: 36,
    subtituloColor: Color(0xFFCBD5E1),
    subtituloSize: 12.5,
    separadorColor: Color(0x26FFFFFF), // blanco 15 %
    separadorAncho: 1,
    separadorAlto: 64,
    marcaAguaOpacidad: 0.06,
    marcaAguaRight: 56,
    marcaAguaSize: 120,
    iconoEnCaja: false,
  );

  static const crear = _EstiloBanner(
    gradiente: [AppColors.crearBanner, AppColors.crear],
    minHeight: 118,
    paddingH: 28,
    paddingV: 24,
    subtituloColor: Color(0xEBFFFFFF), // blanco 92 %
    subtituloSize: 13,
    separadorColor: Color(0x73FFFFFF), // blanco 45 %
    separadorAncho: 1.5,
    separadorAlto: 54,
    marcaAguaOpacidad: 0.14,
    marcaAguaRight: 88,
    marcaAguaSize: 108,
    iconoEnCaja: true,
  );

  static const naranja = _EstiloBanner(
    gradiente: [Color(0xFFD94E06), Color(0xFFF97316)],
    minHeight: 118,
    paddingH: 28,
    paddingV: 24,
    subtituloColor: Color(0xEBFFFFFF), // blanco 92 %
    subtituloSize: 13,
    separadorColor: Color(0x73FFFFFF), // blanco 45 %
    separadorAncho: 1.5,
    separadorAlto: 54,
    marcaAguaOpacidad: 0.14,
    marcaAguaRight: 88,
    marcaAguaSize: 108,
    iconoEnCaja: true,
  );
}

class _BannerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final franja = Paint()..color = Colors.white.withOpacity(0.04);
    final desplazamiento = h * 0.8;

    // Franjas diagonales translúcidas.
    for (final par in [
      [w * 0.58, w * 0.70],
      [w * 0.74, w * 0.78],
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(par[0], 0)
          ..lineTo(par[1], 0)
          ..lineTo(par[1] - desplazamiento, h)
          ..lineTo(par[0] - desplazamiento, h),
        franja,
      );
    }

    // Franja naranja en la esquina inferior derecha.
    canvas.drawPath(
      Path()
        ..moveTo(w - 80, h)
        ..lineTo(w - 52, h)
        ..lineTo(w, h - 57)
        ..lineTo(w, h - 88),
      Paint()..color = AppColors.primary,
    );

    // Detalle blanco en la esquina inferior izquierda.
    canvas.drawPath(
      Path()
        ..moveTo(0, h - 36)
        ..lineTo(0, h - 16)
        ..lineTo(20, h)
        ..lineTo(44, h),
      Paint()..color = Colors.white.withOpacity(0.9),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BannerNaranjaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final desplazamiento = h * 0.85;

    // Franja diagonal translúcida (mismo patrón que el banner oscuro).
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.64, 0)
        ..lineTo(w * 0.74, 0)
        ..lineTo(w * 0.74 - desplazamiento, h)
        ..lineTo(w * 0.64 - desplazamiento, h),
      Paint()..color = Colors.white.withOpacity(0.08),
    );

    // Acabado diagonal derecho: blanco, azul marino y gris.
    canvas.drawPath(
      Path()
        ..moveTo(w - 92, h)
        ..lineTo(w - 58, h)
        ..lineTo(w - 18, 0)
        ..lineTo(w - 44, 0),
      Paint()..color = Colors.white.withOpacity(0.92),
    );
    canvas.drawPath(
      Path()
        ..moveTo(w - 58, h)
        ..lineTo(w - 28, h)
        ..lineTo(w + 4, 0)
        ..lineTo(w - 18, 0),
      Paint()..color = PageHeroBanner.navy,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w - 28, h)
        ..lineTo(w, h)
        ..lineTo(w, 0)
        ..lineTo(w + 4, 0),
      Paint()..color = const Color(0xFFD1D5DB),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Título de sección con barra naranja a la izquierda.
class SeccionTitulo extends StatelessWidget {
  final String texto;
  final Widget? trailing;

  const SeccionTitulo(this.texto, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 10),
        Text(
          texto,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
        if (trailing != null) ...[const SizedBox(width: 10), trailing!],
      ],
    );
  }
}

/// Sombra suave reutilizable para tarjetas blancas.
const List<BoxShadow> sombraTarjeta = [
  BoxShadow(color: Color(0x120F1B33), blurRadius: 14, offset: Offset(0, 4)),
];