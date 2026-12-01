import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import 'entity_list_card.dart' show EstadoTipo;
import '../page_hero_banner.dart' show PageHeroBanner, sombraTarjeta;

/// Estilos de texto comunes para las celdas de las tablas.
class EstiloTabla {
  EstiloTabla._();

  static const dato = TextStyle(fontSize: 13.5, color: AppColors.textPrimary);
  static const datoFuerte = TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary);
  static const datoSecundario = TextStyle(fontSize: 12, color: AppColors.textSecondary);
}

/// Definición de una columna de [TablaLista].
class TablaColumna {
  const TablaColumna(this.titulo, {this.flex = 1, this.alineacion = Alignment.centerLeft});

  final String titulo;

  /// Ancho relativo de la columna.
  final int flex;
  final Alignment alineacion;
}

/// Tabla de listado del panel admin (registros de combustible, planillas,
/// cartolas...). Todas las pantallas de listado comparten este diseño:
///
///  - Tarjeta blanca con título, contador y acciones (ej. refrescar).
///  - Cabecera azul marino, filas alternadas con marca naranja y resaltado
///    al pasar el mouse.
///  - En pantallas angostas cada fila pasa a ser un bloque ([tarjetaAngosta]).
///  - Estados de carga, error y vacío, y un [pie] opcional (paginación).
///
/// La pantalla solo define las [columnas] y qué widget va en cada celda.
class TablaLista<T> extends StatelessWidget {
  const TablaLista({
    super.key,
    required this.titulo,
    required this.icono,
    required this.conteo,
    required this.columnas,
    required this.filas,
    required this.celdas,
    required this.tarjetaAngosta,
    this.cargando = false,
    this.error,
    this.onReintentar,
    this.vacio,
    this.pie,
    this.acciones = const [],
    this.anchoMinimo = 820,
  });

  final String titulo;
  final IconData icono;

  /// Texto del contador junto al título (ej. "23 registros").
  final String conteo;

  final List<TablaColumna> columnas;

  /// Elementos a mostrar (ya filtrados y paginados).
  final List<T> filas;

  /// Un widget por columna, en el mismo orden que [columnas].
  final List<Widget> Function(T item) celdas;

  /// Cómo se ve una fila cuando no cabe la tabla.
  final Widget Function(T item) tarjetaAngosta;

  final bool cargando;
  final String? error;
  final VoidCallback? onReintentar;

  /// Se muestra cuando [filas] está vacía.
  final Widget? vacio;

  /// Pie de la tarjeta (normalmente un [PaginacionTabla]).
  final Widget? pie;

  /// Botones a la derecha del título.
  final List<Widget> acciones;

  /// Ancho mínimo para mostrar la tabla; menos que esto se usan bloques.
  final double anchoMinimo;

  @override
  Widget build(BuildContext context) {
    final bool hayDatos = !cargando && error == null && filas.isNotEmpty;

    final Widget cuerpo;
    if (cargando) {
      cuerpo = const Padding(
        padding: EdgeInsets.symmetric(vertical: 56),
        child: Center(child: CircularProgressIndicator(strokeWidth: 3)),
      );
    } else if (error != null) {
      cuerpo = _buildError();
    } else if (filas.isEmpty) {
      cuerpo = vacio ?? const SizedBox.shrink();
    } else {
      cuerpo = LayoutBuilder(
        builder: (context, c) => c.maxWidth >= anchoMinimo ? _buildAncha() : _buildAngosta(),
      );
    }

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: sombraTarjeta,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTitulo(),
          cuerpo,
          if (hayDatos && pie != null) pie!,
        ],
      ),
    );
  }

  /// Azul claro de la barra del título (para cambiar el color, editar solo este valor).
  static const Color _fondoTitulo = Color(0xFFE6EDF8);
  static const Color _bordeTitulo = Color(0xFFC9D6EC);

  Widget _buildTitulo() {
    return Container(
      color: _fondoTitulo,
      padding: const EdgeInsets.fromLTRB(24, 14, 16, 14),
      child: Row(
        children: [
          Icon(icono, size: 21, color: PageHeroBanner.navy),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              titulo,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: PageHeroBanner.navy),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _bordeTitulo),
            ),
            child: Text(
              conteo,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF475A7A)),
            ),
          ),
          const Spacer(),
          ...acciones,
        ],
      ),
    );
  }

  Widget _buildAncha() {
    return Column(
      children: [
        // Cabecera azul marino. El margen izquierdo (40) deja alineados los
        // títulos con el contenido de las filas (marca naranja + espacio).
        Container(
          color: PageHeroBanner.navyClaro,
          padding: const EdgeInsets.fromLTRB(40, 13, 24, 13),
          child: Row(
            children: [
              for (final col in columnas)
                Expanded(
                  flex: col.flex,
                  child: Align(
                    alignment: col.alineacion,
                    child: Text(
                      col.titulo,
                      softWrap: true,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        for (int i = 0; i < filas.length; i++)
          _FilaTabla(
            indice: i,
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 26,
                  margin: const EdgeInsets.only(right: 16),
                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2)),
                ),
                Expanded(child: _filaDeCeldas(filas[i])),
              ],
            ),
          ),
      ],
    );
  }

  Widget _filaDeCeldas(T item) {
    final widgets = celdas(item);
    return Row(
      children: [
        for (int j = 0; j < columnas.length; j++)
          Expanded(
            flex: columnas[j].flex,
            child: Align(
              alignment: columnas[j].alineacion,
              child: j < widgets.length ? widgets[j] : const SizedBox.shrink(),
            ),
          ),
      ],
    );
  }

  Widget _buildAngosta() {
    return Column(
      children: [
        for (int i = 0; i < filas.length; i++)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: i.isEven ? Colors.white : const Color(0xFFF8FAFC),
              border: const Border(
                left: BorderSide(color: AppColors.primary, width: 4),
                bottom: BorderSide(color: Color(0xFFEEF1F7)),
              ),
            ),
            child: tarjetaAngosta(filas[i]),
          ),
      ],
    );
  }

  Widget _buildError() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(error!, style: TextStyle(color: Colors.red.shade700, fontSize: 13))),
            if (onReintentar != null) TextButton(onPressed: onReintentar, child: const Text('REINTENTAR')),
          ],
        ),
      ),
    );
  }
}

/// Fila con color alterno y resaltado al pasar el mouse.
class _FilaTabla extends StatefulWidget {
  const _FilaTabla({required this.indice, required this.child});

  final int indice;
  final Widget child;

  @override
  State<_FilaTabla> createState() => _FilaTablaState();
}

class _FilaTablaState extends State<_FilaTabla> {
  bool _encima = false;

  @override
  Widget build(BuildContext context) {
    final Color base = widget.indice.isEven ? Colors.white : const Color(0xFFF8FAFC);
    return MouseRegion(
      onEnter: (_) => setState(() => _encima = true),
      onExit: (_) => setState(() => _encima = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.fromLTRB(20, 11, 24, 11),
        decoration: BoxDecoration(
          color: _encima ? const Color(0xFFFFF5EB) : base,
          border: const Border(bottom: BorderSide(color: Color(0xFFEEF1F7))),
        ),
        child: widget.child,
      ),
    );
  }
}

/// Pastilla de estado compacta (punto + texto en mayúsculas).
class EstadoPill extends StatelessWidget {
  const EstadoPill(this.texto, {super.key, required this.fondo, required this.color});

  /// Pastilla con los colores estándar de [EstadoTipo].
  factory EstadoPill.tipo(String texto, EstadoTipo tipo, {Key? key}) {
    switch (tipo) {
      case EstadoTipo.ok:
        return EstadoPill(texto, key: key, fondo: AppColors.successBg, color: AppColors.success);
      case EstadoTipo.peligro:
        return EstadoPill(texto, key: key, fondo: const Color(0xFFFEE2E2), color: const Color(0xFFDC2626));
      case EstadoTipo.alerta:
        return EstadoPill(texto, key: key, fondo: const Color(0xFFFEF3C7), color: const Color(0xFFD97706));
      case EstadoTipo.neutro:
        return EstadoPill(texto, key: key, fondo: const Color(0xFFF1F5F9), color: const Color(0xFF64748B));
    }
  }

  final String texto;
  final Color fondo;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(
            texto.toUpperCase(),
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 0.4, color: color),
          ),
        ],
      ),
    );
  }
}

/// Círculo con las iniciales de una persona.
class AvatarIniciales extends StatelessWidget {
  const AvatarIniciales(this.nombre, {super.key, this.radio = 17});

  final String nombre;
  final double radio;

  /// "Jorge Lorca" -> "JL".
  static String iniciales(String nombre) {
    final partes = nombre.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (partes.isEmpty) return '?';
    if (partes.length == 1) return partes.first[0].toUpperCase();
    return (partes[0][0] + partes[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radio,
      backgroundColor: const Color(0xFFEAEFF5),
      child: Text(
        iniciales(nombre),
        style: TextStyle(fontSize: radio * 0.65, fontWeight: FontWeight.w800, color: const Color(0xFF334155)),
      ),
    );
  }
}