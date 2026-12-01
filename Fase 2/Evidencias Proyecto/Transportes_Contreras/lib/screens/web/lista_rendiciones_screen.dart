import 'package:flutter/material.dart';

import '../../models/planilla_mensual.dart';
import '../../repositories/planillas_repository.dart';
import '../../repositories/repository_exception.dart';
import '../../theme/app_colors.dart';
import '../../widgets/admin_shell.dart';
import '../../widgets/animated_dialog.dart';
import '../../widgets/app_alert.dart';
import '../../widgets/cartola_rendiciones_tab.dart';
import '../../widgets/detalle_planilla_dialog.dart';
import '../../widgets/listas/entity_list_card.dart' show EstadoTipo;
import '../../widgets/listas/lista_controles.dart';
import '../../widgets/listas/metrica_card.dart';
import '../../widgets/listas/page_tabs.dart';
import '../../widgets/listas/paginacion_tabla.dart';
import '../../widgets/listas/selector_ciclo_dialog.dart';
import '../../widgets/listas/tabla_lista.dart';
import '../../widgets/page_hero_banner.dart';

/// Rendiciones: una fila por conductor y ciclo (del 21 al 20) con sus vueltas
/// y pallets. El admin abre el detalle con GESTIONAR, revisa los viajes y
/// aprueba la planilla (en_revision → aprobada).
///
/// Se traen todas las planillas de una vez; la búsqueda, el filtro de ciclo,
/// el filtro de estado y la paginación (10 por página) se aplican en pantalla.
class ListaRendicionesScreen extends StatefulWidget {
  const ListaRendicionesScreen({super.key});

  @override
  State<ListaRendicionesScreen> createState() => _ListaRendicionesScreenState();
}

class _ListaRendicionesScreenState extends State<ListaRendicionesScreen> {
  /// 17 = Rendiciones > Planillas de Conductores (ver AdminShell/AppSidebar).
  static const _indiceSidebar = 17;

  static const _planillasPorPagina = 10;

  static const _meses = ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'];

  static const _columnas = [
    TablaColumna('TRABAJADOR', flex: 4),
    TablaColumna('RUT', flex: 3),
    TablaColumna('CICLO', flex: 3),
    TablaColumna('VUELTAS', flex: 2),
    TablaColumna('PALLETS', flex: 2),
    TablaColumna('ESTADO', flex: 2),
    TablaColumna('ACCIÓN', flex: 3),
  ];

  final _repo = PlanillasRepository();

  List<PlanillaMensual> _planillas = [];

  /// Viajes completados (todos los conductores) del ciclo en curso.
  int _viajesCicloActual = 0;
  bool _cargando = true;
  String? _error;

  String _busqueda = '';
  String? _estadoFiltro; // null = todos
  DateTime? _cicloFiltro; // inicio del ciclo elegido; null = todos los ciclos (por defecto)

  int _pagina = 0;

  int _tabActual = 0; // 0 = Planillas de conductores, 1 = Cartola histórica

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  // ---------------------------------------------------------------- datos

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final ciclo = _Ciclo.de(DateTime.now());
      final resultados = await Future.wait<Object>([
        _repo.obtenerTodas(),
        _repo.contarViajesCompletados(desde: ciclo.inicio, hasta: ciclo.fin),
      ]);
      if (!mounted) return;
      setState(() {
        _planillas = resultados[0] as List<PlanillaMensual>;
        _viajesCicloActual = resultados[1] as int;
        _cargando = false;
      });
    } on RepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = e.mensaje;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = 'No se pudieron cargar las planillas. Revisa tu conexión e inténtalo de nuevo.';
      });
    }
  }

  /// Ciclos distintos que existen en los datos, del más reciente al más antiguo.
  List<PlanillaMensual> get _ciclosDisponibles {
    final vistos = <DateTime>{};
    final lista = <PlanillaMensual>[];
    for (final p in _planillas) {
      if (vistos.add(p.inicioCiclo)) lista.add(p);
    }
    return lista;
  }

  List<PlanillaMensual> get _filtradas {
    final texto = _normalizar(_busqueda.trim());
    final textoRut = texto.replaceAll('.', '').replaceAll('-', '');
    return _planillas.where((p) {
      if (_cicloFiltro != null && p.inicioCiclo != _cicloFiltro) return false;
      if (_estadoFiltro != null && p.estado != _estadoFiltro) return false;
      if (texto.isNotEmpty) {
        final nombre = _normalizar(p.conductorNombre);
        final rut = p.conductorRut.toLowerCase().replaceAll('.', '').replaceAll('-', '');
        if (!nombre.contains(texto) && !(textoRut.isNotEmpty && rut.contains(textoRut))) return false;
      }
      return true;
    }).toList();
  }

  List<String> get _estadosDisponibles => (_planillas.map((p) => p.estado).toSet().toList()..sort());

  static String _normalizar(String s) => s
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ñ', 'n');

  // ------------------------------------------------------------- formatos

  static String _fechaCorta(DateTime d) => '${d.day.toString().padLeft(2, '0')} ${_meses[d.month - 1]}';

  /// "21 Oct – 20 Nov"
  static String _rangoCorto(DateTime inicio, DateTime fin) => '${_fechaCorta(inicio)} – ${_fechaCorta(fin)}';

  /// "21 Oct – 20 Nov 2026"
  static String _rotuloCiclo(DateTime inicio, DateTime fin) => '${_fechaCorta(inicio)} – ${_fechaCorta(fin)} ${fin.year}';

  String get _rotuloSelectorCiclo {
    final c = _cicloFiltro;
    if (c == null) return 'Todos los ciclos';
    final p = _planillas.firstWhere((p) => p.inicioCiclo == c, orElse: () => _planillas.first);
    return 'Ciclo: ${_rotuloCiclo(p.inicioCiclo, p.finCiclo)}';
  }

  // -------------------------------------------------------------- acciones

  Future<void> _abrirFiltroEstado() async {
    const todos = '__todos__';
    final seleccion = await mostrarDialogoAnimado<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text(
          'Filtrar por estado',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        children: [
          _opcionFiltro(ctx, todos, 'Todos'),
          for (final estado in _estadosDisponibles) _opcionFiltro(ctx, estado, _etiquetaEstado(estado)),
        ],
      ),
    );
    if (seleccion == null) return;
    setState(() {
      _estadoFiltro = seleccion == todos ? null : seleccion;
      _pagina = 0;
    });
  }

  Widget _opcionFiltro(BuildContext ctx, String valor, String etiqueta) {
    final activo = (_estadoFiltro ?? '__todos__') == valor;
    return SimpleDialogOption(
      onPressed: () => Navigator.pop(ctx, valor),
      child: Row(
        children: [
          Icon(
            activo ? Icons.radio_button_checked : Icons.radio_button_unchecked,
            size: 18,
            color: activo ? AppColors.primary : AppColors.textSecondary,
          ),
          const SizedBox(width: 10),
          Text(etiqueta, style: const TextStyle(fontSize: 14, color: AppColors.textPrimary)),
        ],
      ),
    );
  }

  Future<void> _gestionar(PlanillaMensual p) async {
    final resultado = await mostrarDialogoDetallePlanilla(
      context,
      planilla: p,
      repo: _repo,
    );
    if (resultado == null || !mounted) return;
    AppAlert.exito(
      context,
      titulo: 'Planilla aprobada exitosamente',
      mensaje: 'La planilla del conductor quedó aprobada.',
    );
    await _cargar();
  }

  Widget _botonGestionar(PlanillaMensual p, {bool completo = false}) {
    final boton = ElevatedButton.icon(
      onPressed: () => _gestionar(p),
      icon: const Icon(Icons.settings_outlined, size: 16),
      label: const Text('Gestionar', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
    return completo ? SizedBox(width: double.infinity, child: boton) : boton;
  }

  // ----------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final filtradas = _filtradas;
    final pag = paginar(filtradas, _pagina, _planillasPorPagina);
    final bool pantallaPequena = MediaQuery.of(context).size.width < 750;

    return AdminShell(
      selectedIndex: _indiceSidebar,
      title: 'Planillas de Conductores',
      subtitle: 'Revise las planillas del ciclo (21 al 20) y apruebe los viajes reportados por los conductores.',
      eyebrow: 'RENDICIONES',
      eyebrowIcon: Icons.receipt_long_outlined,
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: pantallaPequena ? 16 : 32, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PageHeroBanner(
              icon: Icons.receipt_long_outlined,
              watermarkIcon: Icons.receipt_long_rounded,
              title: 'Planillas de Conductores',
              subtitle: 'Revise las planillas del ciclo (21 al 20) y apruebe los viajes reportados por los conductores.',
            ),
            const SizedBox(height: 20),
            PageTabs(
              items: const [
                PageTabItem(label: 'Planillas de conductores', icon: Icons.receipt_long_outlined),
                PageTabItem(label: 'Cartola histórica', icon: Icons.history),
              ],
              selected: _tabActual,
              onChanged: (i) => setState(() => _tabActual = i),
            ),
            const SizedBox(height: 22),
            if (_tabActual == 0) ...[
              BarraFiltrosLista(
                periodo: _buildSelectorCiclo(),
                hintBusqueda: 'Buscar por nombre o RUT...',
                onBusqueda: (v) => setState(() {
                  _busqueda = v;
                  _pagina = 0;
                }),
                onFiltros: _abrirFiltroEstado,
                filtrosActivos: _estadoFiltro != null ? 1 : 0,
              ),
              if (_estadoFiltro != null) ...[
                const SizedBox(height: 12),
                _buildChipFiltroActivo(),
              ],
              const SizedBox(height: 22),
              _buildMetricas(),
              const SizedBox(height: 22),
              _buildTabla(pag, filtradas.length),
            ] else
              CartolaRendicionesTab(
                planillas: _planillas,
                repo: _repo,
                cargando: _cargando,
                error: _error,
              ),
          ],
        ),
      ),
    );
  }

  /// Selector de ciclo (21 al 20). Abre un diálogo con navegación por año,
  /// así sigue siendo cómodo aunque haya muchos años de historial.
  Widget _buildSelectorCiclo() {
    return SelectorPeriodo(
      rotulo: _cargando ? 'Cargando...' : _rotuloSelectorCiclo,
      onTap: _planillas.isEmpty ? null : _abrirSelectorCiclo,
      activo: _cicloFiltro != null,
      onLimpiar: () => setState(() {
        _cicloFiltro = null;
        _pagina = 0;
      }),
    );
  }

  Future<void> _abrirSelectorCiclo() async {
    final conteo = <DateTime, int>{};
    for (final p in _planillas) {
      conteo[p.inicioCiclo] = (conteo[p.inicioCiclo] ?? 0) + 1;
    }
    final opciones = [
      for (final c in _ciclosDisponibles)
        CicloOpcion(inicio: c.inicioCiclo, fin: c.finCiclo, cantidad: conteo[c.inicioCiclo] ?? 0),
    ];

    final resultado = await mostrarSelectorCiclo(context, ciclos: opciones, seleccionado: _cicloFiltro);
    if (resultado == null) return; // cerró el diálogo sin elegir
    setState(() {
      _cicloFiltro = resultado.inicio; // null = todos los ciclos
      _pagina = 0;
    });
  }

  Widget _buildChipFiltroActivo() {
    return Row(
      children: [
        InputChip(
          label: Text(
            'Estado: ${_etiquetaEstado(_estadoFiltro!)}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          ),
          backgroundColor: Colors.white,
          side: const BorderSide(color: AppColors.border),
          onDeleted: () => setState(() {
            _estadoFiltro = null;
            _pagina = 0;
          }),
          deleteIconColor: AppColors.textSecondary,
        ),
      ],
    );
  }

  /// Indicadores del encabezado. El admin revisa un ciclo recién cuando
  /// termina (día 20), por eso el total de viajes es del ciclo en curso y las
  /// otras dos tarjetas miran las planillas del ciclo anterior.
  Widget _buildMetricas() {
    final actual = _Ciclo.de(DateTime.now());
    final anterior = actual.anterior;
    final delAnterior = _planillas.where((p) => anterior.coincide(p.inicioCiclo)).toList();
    final aprobadas = delAnterior.where((p) => p.aprobada).length;
    final porRevisar = delAnterior.length - aprobadas;

    final listo = !_cargando && _error == null;
    final rangoAnterior = _rangoCorto(anterior.inicio, anterior.fin);

    return MetricasFila(
      children: [
        MetricaCard(
          label: 'Total viajes del ciclo actual (${_rangoCorto(actual.inicio, actual.fin)})',
          value: listo ? '$_viajesCicloActual' : '—',
          icon: Icons.receipt_long_outlined,
          color: AppColors.primary,
        ),
        MetricaCard(
          label: 'Planillas por revisar (ciclo $rangoAnterior)',
          value: listo ? '$porRevisar' : '—',
          icon: Icons.pending_actions_outlined,
          color: AppColors.warning,
        ),
        MetricaCard(
          label: 'Planillas aprobadas (ciclo $rangoAnterior)',
          value: listo ? (delAnterior.isEmpty ? '0' : '$aprobadas de ${delAnterior.length}') : '—',
          icon: Icons.check_circle_outline,
          color: AppColors.success,
        ),
      ],
    );
  }

  Widget _buildTabla(PaginaResultado<PlanillaMensual> pag, int total) {
    return TablaLista<PlanillaMensual>(
      titulo: 'Listado de Trabajadores y Planillas',
      icono: Icons.list_alt_outlined,
      conteo: '$total ${total == 1 ? 'planilla' : 'planillas'}',
      columnas: _columnas,
      anchoMinimo: 980,
      filas: pag.visibles,
      cargando: _cargando,
      error: _error,
      onReintentar: _cargando ? null : _cargar,
      acciones: [
        IconButton(
          tooltip: 'Refrescar planillas',
          icon: const Icon(Icons.refresh, size: 20, color: AppColors.textSecondary),
          onPressed: _cargando ? null : _cargar,
        ),
      ],
      vacio: _buildVacio(hayPlanillas: _planillas.isNotEmpty),
      pie: PaginacionTabla(
        total: total,
        pagina: pag.pagina,
        porPagina: _planillasPorPagina,
        onCambiarPagina: (p) => setState(() => _pagina = p),
      ),
      celdas: (p) => [
        _buildTrabajador(p.conductorNombre),
        Text(p.conductorRut, style: EstiloTabla.dato),
        Text(_rotuloCiclo(p.inicioCiclo, p.finCiclo), style: EstiloTabla.dato),
        Text('${p.viajesCompletados}', style: EstiloTabla.dato),
        Text('${p.palletsMovidos}', style: EstiloTabla.dato),
        EstadoPill.tipo(_etiquetaEstado(p.estado), _tipoEstado(p.estado)),
        _botonGestionar(p),
      ],
      tarjetaAngosta: _buildTarjetaAngosta,
    );
  }

  Widget _buildVacio({required bool hayPlanillas}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
      child: Center(
        child: Column(
          children: [
            Icon(
              hayPlanillas ? Icons.search_off_outlined : Icons.receipt_long_outlined,
              size: 32,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 10),
            Text(
              hayPlanillas ? 'No hay planillas con los filtros seleccionados.' : 'Aún no hay planillas.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  /// Versión para pantallas angostas: cada planilla es un bloque apilado.
  Widget _buildTarjetaAngosta(PlanillaMensual p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTrabajador(p.conductorNombre),
        const SizedBox(height: 8),
        EstadoPill.tipo(_etiquetaEstado(p.estado), _tipoEstado(p.estado)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [
            _datoCompacto(Icons.badge_outlined, p.conductorRut),
            _datoCompacto(Icons.calendar_today_outlined, _rotuloCiclo(p.inicioCiclo, p.finCiclo)),
            _datoCompacto(Icons.route_outlined, '${p.viajesCompletados} vueltas'),
            _datoCompacto(Icons.inventory_2_outlined, '${p.palletsMovidos} pallets'),
          ],
        ),
        const SizedBox(height: 12),
        _botonGestionar(p, completo: true),
      ],
    );
  }

  Widget _datoCompacto(IconData icono, String texto) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 14, color: AppColors.textSecondary),
        const SizedBox(width: 5),
        Text(texto, style: const TextStyle(fontSize: 12.5, color: AppColors.textPrimary)),
      ],
    );
  }

  /// Avatar + nombre completo (si es largo baja a otra línea, nunca se corta).
  Widget _buildTrabajador(String nombre) {
    return Row(
      children: [
        AvatarIniciales(nombre),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            nombre,
            softWrap: true,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
        ),
      ],
    );
  }
}

/// Ciclo de rendición: del 21 de un mes al 20 del siguiente.
class _Ciclo {
  const _Ciclo(this.inicio, this.fin);

  static const _diaCierre = 20;

  final DateTime inicio;
  final DateTime fin;

  /// Ciclo que contiene el día [d] (el 20 todavía pertenece al ciclo que cierra).
  factory _Ciclo.de(DateTime d) {
    final inicio = d.day > _diaCierre ? DateTime(d.year, d.month, _diaCierre + 1) : DateTime(d.year, d.month - 1, _diaCierre + 1);
    return _Ciclo(inicio, DateTime(inicio.year, inicio.month + 1, _diaCierre));
  }

  _Ciclo get anterior {
    final ini = DateTime(inicio.year, inicio.month - 1, _diaCierre + 1);
    return _Ciclo(ini, DateTime(inicio.year, inicio.month, _diaCierre));
  }

  /// true si [otroInicio] es el inicio de este ciclo (compara solo la fecha).
  bool coincide(DateTime otroInicio) =>
      otroInicio.year == inicio.year && otroInicio.month == inicio.month && otroInicio.day == inicio.day;
}

/// "en_revision" -> "En revisión", "aprobada" -> "Aprobada".
String _etiquetaEstado(String estado) {
  final e = estado.trim().toLowerCase();
  if (e.isEmpty) return 'Sin estado';
  if (e == PlanillaMensual.estadoEnRevision) return 'En revisión';
  final limpio = e.replaceAll('_', ' ');
  return limpio[0].toUpperCase() + limpio.substring(1);
}

/// Color de la pastilla según el estado de la planilla.
EstadoTipo _tipoEstado(String estado) {
  switch (estado.trim().toLowerCase()) {
    case PlanillaMensual.estadoEnRevision:
      return EstadoTipo.alerta;
    case PlanillaMensual.estadoAprobada:
      return EstadoTipo.ok;
    default:
      return EstadoTipo.neutro;
  }
}