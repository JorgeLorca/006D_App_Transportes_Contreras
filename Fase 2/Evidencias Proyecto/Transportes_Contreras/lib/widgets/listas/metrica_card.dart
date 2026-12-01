import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../page_hero_banner.dart' show sombraTarjeta;

/// Tarjeta de métrica (ej. "TOTAL REGISTROS 23") con ícono en círculo y una
/// onda suave del mismo color en la esquina inferior derecha.
class MetricaCard extends StatelessWidget {
  const MetricaCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;

  /// Color del ícono y de la onda (usar colores de la paleta de la organización).
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: sombraTarjeta,
      ),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _OndaPainter(color))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(color: color.withOpacity(0.13), shape: BoxShape.circle),
                  child: Icon(icon, size: 26, color: color),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label.toUpperCase(),
                        softWrap: true,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        value,
                        style: const TextStyle(fontSize: 26, height: 1.1, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OndaPainter extends CustomPainter {
  _OndaPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final shader = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [color.withOpacity(0.0), color.withOpacity(0.18)],
    ).createShader(Rect.fromLTWH(w * 0.7, 0, w * 0.3, h));

    final path = Path()
      ..moveTo(w * 0.78, h)
      ..cubicTo(w * 0.9, h * 0.75, w * 0.93, h * 0.3, w, 0)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(path, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _OndaPainter old) => old.color != color;
}

/// Reparte tarjetas de métrica en una fila (3 columnas en pantallas anchas,
/// 2 en medianas y 1 en celulares).
class MetricasFila extends StatelessWidget {
  const MetricasFila({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        const double gap = 16;
        int cols = c.maxWidth >= 900 ? children.length : (c.maxWidth >= 560 ? 2 : 1);
        if (cols > children.length) cols = children.length;
        if (cols < 1) cols = 1;
        final double ancho = (c.maxWidth - gap * (cols - 1)) / cols;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (final h in children) SizedBox(width: ancho, child: h)],
        );
      },
    );
  }
}