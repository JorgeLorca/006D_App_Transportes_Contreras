import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'animated_dialog.dart';
import 'page_hero_banner.dart';

/// Tema de color de la cabecera del detalle.
///  - oscuro: azul marino (camiones)
///  - claro: gris azulado (trabajadores)
///  - naranja: durazno/naranja (clientes, consignatarios)
enum DetalleTema { oscuro, claro, naranja }

const Color _bordePanel = Color(0xFFE5EAF3);
const Color _fondoCabeceraPanel = Color(0xFFF1F4FA);
const Color _azulIcono = Color(0xFF1B2A4A);

/// Convierte una fecha ISO a dd/mm/aaaa. Si no se puede leer devuelve el texto o "—".
String formatearFecha(String iso) {
  final f = DateTime.tryParse(iso);
  if (f == null) return iso.trim().isEmpty ? '—' : iso;
  final d = f.day.toString().padLeft(2, '0');
  final m = f.month.toString().padLeft(2, '0');
  return '$d/$m/${f.year}';
}

/// Abre el pop-up de detalle de una entidad.
Future<void> mostrarFichaDetalle(
  BuildContext context, {
  required DetalleTema tema,
  required IconData icono,
  required String titulo,
  required List<Widget> secciones,
  String? etiquetaSuperior,
  String? subtitulo,
  IconData? marcaAgua,
  Widget? estado,
  bool mostrarCerrarX = true,
}) {
  return mostrarDialogoAnimado<void>(
    context: context,
    builder: (ctx) {
      final double altoMax = MediaQuery.of(ctx).size.height * 0.92;
      return Dialog(
        backgroundColor: const Color(0xFFFBFCFE),
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 880, maxHeight: altoMax),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Cabecera(
                tema: tema,
                icono: icono,
                titulo: titulo,
                etiquetaSuperior: etiquetaSuperior,
                subtitulo: subtitulo,
                marcaAgua: marcaAgua,
                estado: estado,
                mostrarX: mostrarCerrarX,
                onCerrar: () => Navigator.of(ctx).pop(),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (int i = 0; i < secciones.length; i++) ...[
                        if (i > 0) const SizedBox(height: 16),
                        AparecerAnimado(retardoMs: 120 + i * 80, child: secciones[i]),
                      ],
                    ],
                  ),
                ),
              ),
              const Divider(height: 1, color: _bordePanel),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                child: Row(
                  children: [
                    if (tema == DetalleTema.naranja)
                      Expanded(
                        child: Container(
                          height: 3,
                          margin: const EdgeInsets.only(right: 24),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      )
                    else
                      const Spacer(),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Cerrar', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _azulIcono,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFFB8C4E3)),
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

// ───────────────────────── Cabecera ─────────────────────────

class _Cabecera extends StatelessWidget {
  final DetalleTema tema;
  final IconData icono;
  final String titulo;
  final String? etiquetaSuperior;
  final String? subtitulo;
  final IconData? marcaAgua;
  final Widget? estado;
  final bool mostrarX;
  final VoidCallback onCerrar;

  const _Cabecera({
    required this.tema,
    required this.icono,
    required this.titulo,
    required this.etiquetaSuperior,
    required this.subtitulo,
    required this.marcaAgua,
    required this.estado,
    required this.mostrarX,
    required this.onCerrar,
  });

  bool get _oscuro => tema == DetalleTema.oscuro;

  List<Color> get _gradiente {
    switch (tema) {
      case DetalleTema.oscuro:
        return const [PageHeroBanner.navy, PageHeroBanner.navyClaro];
      case DetalleTema.claro:
        return const [Color(0xFFF4F6FB), Color(0xFFE3E8F4)];
      case DetalleTema.naranja:
        return const [Color(0xFFFFE6D0), Color(0xFFFFA866)];
    }
  }

  Color get _textoPrincipal => _oscuro ? Colors.white : PageHeroBanner.navy;
  Color get _textoSecundario => _oscuro ? const Color(0xFFE2E8F0) : const Color(0xFF475569);

  Color get _fondoAvatar {
    switch (tema) {
      case DetalleTema.oscuro:
        return Colors.white.withOpacity(0.12);
      case DetalleTema.claro:
        return const Color(0xFFDDE3F0);
      case DetalleTema.naranja:
        return const Color(0xFFFFC79C);
    }
  }

  Color get _colorAvatar => _oscuro ? Colors.white : (tema == DetalleTema.claro ? const Color(0xFF64748B) : PageHeroBanner.navy);

  Color get _colorMarcaAgua {
    switch (tema) {
      case DetalleTema.oscuro:
        return Colors.white.withOpacity(0.07);
      case DetalleTema.claro:
        return const Color(0xFF94A3B8).withOpacity(0.30);
      case DetalleTema.naranja:
        return AppColors.primary.withOpacity(0.40);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: _gradiente),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          final bool compacto = c.maxWidth < 560;
          final double lado = compacto ? 60 : 84;
          final bool tieneEtiqueta = etiquetaSuperior != null;

          // El nombre SIEMPRE se muestra completo: si es largo, baja el tamaño
          // de letra y el texto se reparte en varias líneas (sin "...").
          final int largo = titulo.length;
          final double tamTitulo = tieneEtiqueta
              ? (compacto ? (largo > 14 ? 22.0 : 28.0) : (largo > 22 ? 30.0 : 42.0))
              : (compacto ? (largo > 24 ? 17.0 : 20.0) : (largo > 28 ? 22.0 : 28.0));

          final Widget avatar = Container(
            width: lado,
            height: lado,
            decoration: BoxDecoration(color: _fondoAvatar, shape: BoxShape.circle),
            child: Icon(icono, size: lado * 0.5, color: _colorAvatar),
          );

          final Widget textos = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (tieneEtiqueta)
                Text(etiquetaSuperior!, style: TextStyle(fontSize: compacto ? 14 : 16, color: _textoSecundario)),
              Text(
                titulo,
                softWrap: true,
                style: TextStyle(
                  fontSize: tamTitulo,
                  fontWeight: FontWeight.w800,
                  color: _textoPrincipal,
                  height: 1.1,
                ),
              ),
              if (subtitulo != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(subtitulo!, style: TextStyle(fontSize: compacto ? 13.5 : 16, color: _textoSecundario)),
                ),
              if (compacto && estado != null) Padding(padding: const EdgeInsets.only(top: 8), child: estado!),
            ],
          );

          final double derecha = compacto ? 18 : (estado != null ? (mostrarX ? 190 : 160) : 60);

          return Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _CabeceraPainter(tema))),
              if (marcaAgua != null && !compacto)
                Positioned(
                  right: 90,
                  top: 0,
                  bottom: 0,
                  child: Center(child: Icon(marcaAgua, size: 130, color: _colorMarcaAgua)),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(compacto ? 18 : 28, compacto ? 22 : 26, derecha, compacto ? 22 : 26),
                child: Row(
                  children: [
                    avatar,
                    SizedBox(width: compacto ? 14 : 20),
                    Container(
                      width: 2,
                      height: compacto ? 48 : 64,
                      color: _oscuro ? Colors.white.withOpacity(0.35) : AppColors.primary,
                    ),
                    SizedBox(width: compacto ? 14 : 20),
                    Expanded(child: textos),
                  ],
                ),
              ),
              if (!compacto && (estado != null || mostrarX))
                Positioned(
                  top: 14,
                  right: 14,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (estado != null) estado!,
                      if (mostrarX)
                        IconButton(
                          tooltip: 'Cerrar',
                          icon: Icon(Icons.close, color: _textoPrincipal),
                          onPressed: onCerrar,
                        ),
                    ],
                  ),
                ),
              if (compacto && mostrarX)
                Positioned(
                  top: 2,
                  right: 2,
                  child: IconButton(
                    tooltip: 'Cerrar',
                    icon: Icon(Icons.close, color: _textoPrincipal),
                    onPressed: onCerrar,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CabeceraPainter extends CustomPainter {
  final DetalleTema tema;
  _CabeceraPainter(this.tema);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bool oscuro = tema == DetalleTema.oscuro;

    // Franjas diagonales translúcidas.
    final franja = Paint()..color = Colors.white.withOpacity(oscuro ? 0.04 : 0.22);
    final desp = h * 0.8;
    for (final par in [
      [w * 0.52, w * 0.66],
      [w * 0.70, w * 0.74],
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(par[0], 0)
          ..lineTo(par[1], 0)
          ..lineTo(par[1] - desp, h)
          ..lineTo(par[0] - desp, h),
        franja,
      );
    }

    // Franja secundaria + franja naranja en la esquina inferior derecha.
    canvas.drawPath(
      Path()
        ..moveTo(w - 44, h)
        ..lineTo(w - 22, h)
        ..lineTo(w, h - 24)
        ..lineTo(w, h - 48),
      Paint()..color = oscuro ? AppColors.primary.withOpacity(0.45) : PageHeroBanner.navy,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w - 80, h)
        ..lineTo(w - 52, h)
        ..lineTo(w, h - 57)
        ..lineTo(w, h - 88),
      Paint()..color = AppColors.primary,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ───────────────────────── Secciones y campos ─────────────────────────

/// Panel con barra naranja y título (Información Técnica, Documentación...).
class DetalleSeccion extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final Widget child;
  final EdgeInsetsGeometry padding;

  const DetalleSeccion({
    super.key,
    required this.icono,
    required this.titulo,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _bordePanel),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 48),
            color: _fondoCabeceraPanel,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 5, color: AppColors.primary),
                  const SizedBox(width: 14),
                  Center(child: Icon(icono, size: 21, color: PageHeroBanner.navy)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          titulo,
                          style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: PageHeroBanner.navy),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: _bordePanel),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Campo de solo lectura: ícono en círculo + etiqueta + valor.
class DetalleCampo extends StatelessWidget {
  final IconData icono;
  final String label;
  final String valor;

  const DetalleCampo({super.key, required this.icono, required this.label, required this.valor});

  @override
  Widget build(BuildContext context) {
    final String texto = valor.trim().isEmpty ? '—' : valor;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(color: Color(0xFFE8ECF7), shape: BoxShape.circle),
            child: Icon(icono, size: 19, color: _azulIcono),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: const TextStyle(fontSize: 12.5, color: Color(0xFF5B6B8C))),
                const SizedBox(height: 2),
                Text(
                  texto,
                  softWrap: true,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: PageHeroBanner.navy),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Cuadrícula de [DetalleCampo] con divisores. Baja de columnas en pantallas angostas.
class DetalleCampos extends StatelessWidget {
  final List<DetalleCampo> campos;
  final int columnas;

  /// Ancho mínimo que debe tener cada columna para mostrar los textos completos.
  final double anchoMinimo;

  const DetalleCampos({super.key, required this.campos, this.columnas = 2, this.anchoMinimo = 240});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final int cols = _columnasParaAncho(c.maxWidth, columnas, campos.length, anchoMinimo, 0);

        final filas = <List<Widget?>>[];
        for (int i = 0; i < campos.length; i += cols) {
          final fila = <Widget?>[...campos.skip(i).take(cols)];
          while (fila.length < cols) {
            fila.add(null);
          }
          filas.add(fila);
        }

        final hijos = <Widget>[];
        for (int r = 0; r < filas.length; r++) {
          if (r > 0) hijos.add(const Divider(height: 1, color: _bordePanel));
          hijos.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = 0; i < cols; i++) ...[
                    if (i > 0) const VerticalDivider(width: 1, color: _bordePanel),
                    Expanded(child: filas[r][i] ?? const SizedBox.shrink()),
                  ],
                ],
              ),
            ),
          );
        }
        return Column(children: hijos);
      },
    );
  }
}

/// Subtítulo dentro de una sección (ej. "Camión Rampla").
class DetalleSubtitulo extends StatelessWidget {
  final IconData icono;
  final String texto;

  const DetalleSubtitulo({super.key, required this.icono, required this.texto});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Color(0xFFFAFBFE),
        border: Border.symmetric(horizontal: BorderSide(color: _bordePanel)),
      ),
      child: Row(
        children: [
          Icon(icono, size: 22, color: _azulIcono),
          const SizedBox(width: 12),
          Expanded(
            child: Text(texto, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: PageHeroBanner.navy)),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta de documento: ícono + nombre completo, estado y botón "Ver Documento".
/// Distribuida en vertical para que funcione igual en 1, 2, 3 o 4 columnas.
class DetalleDocumento extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final Widget? estado;
  final VoidCallback onVer;

  const DetalleDocumento({
    super.key,
    required this.icono,
    required this.titulo,
    required this.onVer,
    this.estado,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _bordePanel),
        boxShadow: sombraTarjeta,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(color: Color(0xFFE8ECF7), shape: BoxShape.circle),
                    child: Icon(icono, size: 21, color: _azulIcono),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      titulo,
                      softWrap: true,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                        color: PageHeroBanner.navy,
                      ),
                    ),
                  ),
                ],
              ),
              if (estado != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Align(alignment: Alignment.centerLeft, child: estado!),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 42,
            child: OutlinedButton.icon(
              onPressed: onVer,
              icon: const Icon(Icons.visibility_outlined, size: 18),
              label: const FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('Ver Documento', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _azulIcono,
                backgroundColor: const Color(0xFFF8FAFF),
                side: const BorderSide(color: Color(0xFFB8C4E3)),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Calcula cuántas columnas caben respetando un ancho mínimo por columna.
/// Evita filas "huérfanas" (ej. 4 elementos en 3 columnas → mejor 2x2).
int _columnasParaAncho(double ancho, int maximo, int cantidad, double anchoMinimo, double gap) {
  int cols = ((ancho + gap) / (anchoMinimo + gap)).floor();
  if (cols > maximo) cols = maximo;
  if (cols < 1) cols = 1;
  if (cols > 2 && cantidad % cols != 0) {
    for (int k = cols - 1; k >= 2; k--) {
      if (cantidad % k == 0) {
        cols = k;
        break;
      }
    }
  }
  return cols;
}

/// Reparte widgets (ej. [DetalleDocumento]) en columnas responsivas.
/// Las tarjetas de una misma fila siempre tienen la misma altura.
class DetalleGrid extends StatelessWidget {
  final List<Widget> children;
  final int columnas;

  /// Ancho mínimo por tarjeta; si no cabe, baja el número de columnas.
  final double anchoMinimo;

  const DetalleGrid({super.key, required this.children, this.columnas = 2, this.anchoMinimo = 210});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: LayoutBuilder(
        builder: (context, c) {
          const double gap = 12;
          final int cols = _columnasParaAncho(c.maxWidth, columnas, children.length, anchoMinimo, gap);

          final filas = <Widget>[];
          for (int i = 0; i < children.length; i += cols) {
            final grupo = children.skip(i).take(cols).toList();
            filas.add(
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (int j = 0; j < cols; j++) ...[
                      if (j > 0) const SizedBox(width: gap),
                      Expanded(child: j < grupo.length ? grupo[j] : const SizedBox.shrink()),
                    ],
                  ],
                ),
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < filas.length; i++) ...[
                if (i > 0) const SizedBox(height: gap),
                filas[i],
              ],
            ],
          );
        },
      ),
    );
  }
}