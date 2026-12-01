import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../page_hero_banner.dart' show sombraTarjeta;

/// Botón de período ("Todo el período ⌄" / "01 Nov 2026 – 30 Nov 2026 ✕").
/// Si hay un período elegido ([activo]) muestra una X para quitarlo.
class SelectorPeriodo extends StatelessWidget {
  const SelectorPeriodo({
    super.key,
    required this.rotulo,
    this.onTap,
    this.activo = false,
    this.onLimpiar,
  });

  final String rotulo;

  /// Si es null el selector es solo visual (ej. dentro de un PopupMenuButton, que maneja el toque).
  final VoidCallback? onTap;
  final bool activo;
  final VoidCallback? onLimpiar;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: sombraTarjeta,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: EdgeInsets.only(left: 14, right: activo && onLimpiar != null ? 6 : 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.calendar_today_outlined, size: 17, color: AppColors.primary),
                  const SizedBox(width: 9),
                  Text(
                    rotulo,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                  if (!(activo && onLimpiar != null)) ...[
                    const SizedBox(width: 6),
                    const Icon(Icons.keyboard_arrow_down, size: 18, color: AppColors.textPrimary),
                  ],
                ],
              ),
            ),
          ),
          if (activo && onLimpiar != null)
            InkWell(
              onTap: onLimpiar,
              borderRadius: BorderRadius.circular(10),
              child: const Padding(
                padding: EdgeInsets.only(right: 12, left: 4),
                child: Icon(Icons.close, size: 16, color: AppColors.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}

/// Barra de controles de un listado: [periodo] (opcional) + buscador + botón
/// de filtros. En pantallas angostas se apila y el botón de filtros queda
/// solo con el ícono para que el buscador tenga espacio.
class BarraFiltrosLista extends StatelessWidget {
  const BarraFiltrosLista({
    super.key,
    required this.hintBusqueda,
    required this.onBusqueda,
    this.periodo,
    this.onFiltros,
    this.etiquetaFiltros = 'Filtros Avanzados',
    this.filtrosActivos = 0,
  });

  final String hintBusqueda;
  final ValueChanged<String> onBusqueda;
  final Widget? periodo;
  final VoidCallback? onFiltros;
  final String etiquetaFiltros;

  /// Cuántos filtros hay aplicados (se muestra como un número en el botón).
  final int filtrosActivos;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final bool ancho = c.maxWidth >= 760;
        final Widget busqueda = _campoBusqueda();
        final Widget? filtros = onFiltros == null ? null : _botonFiltros(conEtiqueta: c.maxWidth >= 460);

        if (ancho) {
          return Row(
            children: [
              if (periodo != null) ...[periodo!, const SizedBox(width: 12)],
              Expanded(child: busqueda),
              if (filtros != null) ...[const SizedBox(width: 12), filtros],
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (periodo != null) ...[
              Align(alignment: Alignment.centerLeft, child: periodo!),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(child: busqueda),
                if (filtros != null) ...[const SizedBox(width: 10), filtros],
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _campoBusqueda() {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: sombraTarjeta,
      ),
      child: TextField(
        onChanged: onBusqueda,
        textAlignVertical: TextAlignVertical.center,
        style: const TextStyle(fontSize: 13.5, color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: hintBusqueda,
          hintStyle: const TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
          prefixIcon: const Icon(Icons.search, size: 19, color: AppColors.textSecondary),
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _botonFiltros({required bool conEtiqueta}) {
    final Widget contador = filtrosActivos > 0
        ? Container(
            margin: const EdgeInsets.only(left: 8),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
            child: Text(
              '$filtrosActivos',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white),
            ),
          )
        : const SizedBox.shrink();

    return Tooltip(
      message: etiquetaFiltros,
      child: InkWell(
        onTap: onFiltros,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 44,
          constraints: const BoxConstraints(minWidth: 44),
          padding: EdgeInsets.symmetric(horizontal: conEtiqueta ? 16 : 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: sombraTarjeta,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.tune, size: 18, color: AppColors.textPrimary),
              if (conEtiqueta) ...[
                const SizedBox(width: 8),
                Text(
                  etiquetaFiltros,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
              ],
              contador,
            ],
          ),
        ),
      ),
    );
  }
}