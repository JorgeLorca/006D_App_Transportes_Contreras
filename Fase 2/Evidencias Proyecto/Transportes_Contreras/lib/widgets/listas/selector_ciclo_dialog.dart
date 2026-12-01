import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../animated_dialog.dart';
import '../page_hero_banner.dart' show PageHeroBanner;

/// Un ciclo (del 21 de un mes al 20 del siguiente) que se puede elegir.
class CicloOpcion {
  const CicloOpcion({required this.inicio, required this.fin, required this.cantidad});

  final DateTime inicio;
  final DateTime fin;

  /// Cuántos registros tiene ese ciclo (se muestra bajo la fecha).
  final int cantidad;
}

/// Resultado de [mostrarSelectorCiclo]. [inicio] null significa "Todos los ciclos".
/// (Si el usuario cierra el diálogo sin elegir, la función devuelve null.)
class SeleccionCiclo {
  const SeleccionCiclo(this.inicio);

  final DateTime? inicio;
}

/// Selector de ciclo con navegación por año: en vez de una lista larga, se
/// elige el año con las flechas y se ven solo los ciclos de ese año.
/// Escala bien aunque haya muchos años de historial.
Future<SeleccionCiclo?> mostrarSelectorCiclo(
  BuildContext context, {
  required List<CicloOpcion> ciclos,
  DateTime? seleccionado,
}) {
  return mostrarDialogoAnimado<SeleccionCiclo>(
    context: context,
    builder: (_) => _SelectorCicloDialog(ciclos: ciclos, seleccionado: seleccionado),
  );
}

const _meses = ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'];

String _dos(int n) => n.toString().padLeft(2, '0');

String _rotulo(CicloOpcion c) =>
    '${_dos(c.inicio.day)} ${_meses[c.inicio.month - 1]} – ${_dos(c.fin.day)} ${_meses[c.fin.month - 1]}';

bool _mismoDia(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Fin del ciclo (día 20) al que pertenece la fecha [d].
DateTime _finDeCicloDe(DateTime d) => d.day > 20 ? DateTime(d.year, d.month + 1, 20) : DateTime(d.year, d.month, 20);

class _SelectorCicloDialog extends StatefulWidget {
  const _SelectorCicloDialog({required this.ciclos, required this.seleccionado});

  final List<CicloOpcion> ciclos;
  final DateTime? seleccionado;

  @override
  State<_SelectorCicloDialog> createState() => _SelectorCicloDialogState();
}

class _SelectorCicloDialogState extends State<_SelectorCicloDialog> {
  late final List<int> _anios; // ascendente; el año de un ciclo es el de su fecha de fin
  late int _indiceAnio;
  CicloOpcion? _actual;

  @override
  void initState() {
    super.initState();
    _anios = (widget.ciclos.map((c) => c.fin.year).toSet().toList()..sort());

    final finActual = _finDeCicloDe(DateTime.now());
    for (final c in widget.ciclos) {
      if (_mismoDia(c.fin, finActual)) _actual = c;
    }

    // Año inicial: el del ciclo elegido; si no hay, el del ciclo actual; si no, el más reciente.
    int? anio;
    final sel = widget.seleccionado;
    if (sel != null) {
      for (final c in widget.ciclos) {
        if (_mismoDia(c.inicio, sel)) anio = c.fin.year;
      }
    }
    anio ??= _actual?.fin.year;
    final idx = anio == null ? -1 : _anios.indexOf(anio);
    _indiceAnio = idx >= 0 ? idx : (_anios.isEmpty ? 0 : _anios.length - 1);
  }

  List<CicloOpcion> get _delAnio {
    if (_anios.isEmpty) return const [];
    final anio = _anios[_indiceAnio];
    return widget.ciclos.where((c) => c.fin.year == anio).toList()..sort((a, b) => a.fin.compareTo(b.fin));
  }

  void _elegir(DateTime? inicio) => Navigator.of(context).pop(SeleccionCiclo(inicio));

  @override
  Widget build(BuildContext context) {
    final compacto = MediaQuery.sizeOf(context).width < 520;
    final delAnio = _delAnio;

    return Dialog(
      backgroundColor: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      insetPadding: EdgeInsets.symmetric(horizontal: compacto ? 12 : 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildEncabezado(),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildNavegadorAnio(),
                    const SizedBox(height: 14),
                    if (delAnio.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text('No hay ciclos con datos.', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                        ),
                      )
                    else
                      _buildGrilla(delAnio),
                  ],
                ),
              ),
            ),
            _buildPie(),
          ],
        ),
      ),
    );
  }

  Widget _buildEncabezado() {
    return Container(
      color: PageHeroBanner.navyClaro,
      padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
      child: Row(
        children: [
          const Icon(Icons.calendar_month_outlined, color: Colors.white, size: 24),
          const SizedBox(width: 12),
          Container(width: 2, height: 28, color: AppColors.primary),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Elegir ciclo', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white)),
                SizedBox(height: 2),
                Text('Cada ciclo va del 21 de un mes al 20 del siguiente.',
                    style: TextStyle(fontSize: 12, color: Color(0xFFCBD5E1))),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Cerrar',
            icon: const Icon(Icons.close, color: Colors.white, size: 22),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  /// ‹  2026  ›  — recorre solo los años que tienen datos.
  Widget _buildNavegadorAnio() {
    final hayAnios = _anios.isNotEmpty;
    final puedeAtras = hayAnios && _indiceAnio > 0;
    final puedeAdelante = hayAnios && _indiceAnio < _anios.length - 1;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Año anterior',
            onPressed: puedeAtras ? () => setState(() => _indiceAnio--) : null,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  hayAnios ? '${_anios[_indiceAnio]}' : '—',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                ),
                if (hayAnios)
                  Text(
                    '${_indiceAnio + 1} de ${_anios.length} ${_anios.length == 1 ? 'año' : 'años'}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Año siguiente',
            onPressed: puedeAdelante ? () => setState(() => _indiceAnio++) : null,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }

  Widget _buildGrilla(List<CicloOpcion> ciclos) {
    return LayoutBuilder(
      builder: (context, c) {
        const gap = 10.0;
        final columnas = c.maxWidth >= 300 ? 2 : 1;
        final ancho = (c.maxWidth - gap * (columnas - 1)) / columnas;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final ciclo in ciclos)
              SizedBox(
                width: ancho,
                child: _ChipCiclo(
                  opcion: ciclo,
                  seleccionado: widget.seleccionado != null && _mismoDia(ciclo.inicio, widget.seleccionado!),
                  actual: _actual != null && _mismoDia(ciclo.inicio, _actual!.inicio),
                  onTap: () => _elegir(ciclo.inicio),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildPie() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.end,
        children: [
          if (_actual != null)
            TextButton.icon(
              onPressed: () => _elegir(_actual!.inicio),
              icon: const Icon(Icons.today_outlined, size: 16),
              label: const Text('Ciclo actual', style: TextStyle(fontWeight: FontWeight.w700)),
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            ),
          OutlinedButton.icon(
            onPressed: () => _elegir(null),
            icon: const Icon(Icons.all_inclusive, size: 16),
            label: const Text('Todos los ciclos', style: TextStyle(fontWeight: FontWeight.w700)),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textPrimary,
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipCiclo extends StatelessWidget {
  const _ChipCiclo({
    required this.opcion,
    required this.seleccionado,
    required this.actual,
    required this.onTap,
  });

  final CicloOpcion opcion;
  final bool seleccionado;
  final bool actual;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: seleccionado ? AppColors.primary.withOpacity(0.10) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: seleccionado ? AppColors.primary : AppColors.border,
            width: seleccionado ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _rotulo(opcion),
                    softWrap: true,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                  ),
                ),
                if (seleccionado) const Icon(Icons.check_circle, size: 16, color: AppColors.primary),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${opcion.cantidad} ${opcion.cantidad == 1 ? 'planilla' : 'planillas'}',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                ),
                if (actual)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'ACTUAL',
                      style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, letterSpacing: 0.4, color: AppColors.warning),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}