import 'package:flutter/material.dart';

import '../../models/registro_combustible.dart';
import '../../repositories/registros_combustible_repository.dart';
import '../../repositories/repository_exception.dart';
import '../../theme/app_colors.dart';
import '../../utils/formato.dart';
import '../../widgets/admin_shell.dart';
import '../../widgets/animated_dialog.dart';
import '../../widgets/app_alert.dart';
import '../../widgets/cartola_historica_tab.dart';
import '../../widgets/listas/entity_list_card.dart' show EstadoTipo;
import '../../widgets/listas/lista_controles.dart';
import '../../widgets/listas/metrica_card.dart';
import '../../widgets/page_hero_banner.dart';
import '../../widgets/listas/page_tabs.dart';
import '../../widgets/listas/paginacion_tabla.dart';
import '../../widgets/revision_combustible_dialog.dart';
import '../../widgets/listas/tabla_lista.dart';

/// Lista de registros de combustible que llenan los conductores en terreno
/// (desde la app móvil), para que la administración los revise.
///
/// Los datos salen de [RegistrosCombustibleRepository]. Se traen todos de una
/// vez y la búsqueda por conductor, el filtro por período, el filtro por
/// estado y la paginación (10 por página) se aplican en pantalla, por eso las
/// tarjetas de arriba reflejan todos los resultados filtrados y no solo la
/// página visible.
///
/// El diseño se arma con widgets compartidos ([PageTabs], [BarraFiltrosLista],
/// [MetricasFila], [TablaLista], [PaginacionTabla]) para que otras pantallas
/// de listado (ej. planillas) se vean y se comporten igual.
class ListaRegistrosCombustibleScreen extends StatefulWidget {
  const ListaRegistrosCombustibleScreen({super.key});

  @override
  State<ListaRegistrosCombustibleScreen> createState() => _ListaRegistrosCombustibleScreenState();
}

class _ListaRegistrosCombustibleScreenState extends State<ListaRegistrosCombustibleScreen> {
  static const _estadoPendiente = 'pendiente';

  /// Cuántos registros se muestran por página.
  static const _registrosPorPagina = 10;

  static const _meses = ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'];

  static const _columnas = [
    TablaColumna('CONDUCTOR', flex: 4),
    TablaColumna('ODÓMETRO', flex: 2),
    TablaColumna('LITROS', flex: 2),
    TablaColumna('COSTO TOTAL', flex: 2),
    TablaColumna('FECHA Y HORA', flex: 3),
    TablaColumna('ESTADO', flex: 2),
    TablaColumna('ACCIÓN', flex: 2),
  ];

  final _repo = RegistrosCombustibleRepository();

  List<RegistroCombustible> _registros = [];
  bool _cargando = true;
  String? _error;

  String _busqueda = '';
  String? _estadoFiltro; // null = todos
  DateTimeRange? _rango; // null = todo el período
  int _pagina = 0; // página actual (empieza en 0)
  int _tabActual = 0; // 0 = Registros de combustible, 1 = Cartola histórica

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
      final registros = await _repo.obtenerTodos();
      if (!mounted) return;
      setState(() {
        _registros = registros;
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
        _error = 'No se pudieron cargar los registros. Revisa tu conexión e inténtalo de nuevo.';
      });
    }
  }

  List<RegistroCombustible> get _filtrados {
    final texto = _normalizar(_busqueda.trim());
    final rango = _rango;
    return _registros.where((r) {
      if (texto.isNotEmpty && !_normalizar(r.conductorEtiqueta).contains(texto)) return false;
      if (_estadoFiltro != null && r.estadoRevision != _estadoFiltro) return false;
      if (rango != null) {
        final d = r.registradoEn;
        final fecha = DateTime(d.year, d.month, d.day, d.hour, d.minute, d.second);
        final fin = DateTime(rango.end.year, rango.end.month, rango.end.day, 23, 59, 59);
        if (fecha.isBefore(rango.start) || fecha.isAfter(fin)) return false;
      }
      return true;
    }).toList(); // ya vienen ordenados del más reciente al más antiguo
  }

  /// Estados que existen en los datos cargados (para el filtro).
  List<String> get _estadosDisponibles => (_registros.map((r) => r.estadoRevision).toSet().toList()..sort());

  static String _normalizar(String s) => s
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ñ', 'n');

  // ------------------------------------------------------------- formatos

  static String _miles(num n) =>
      n.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.');

  static String _litros(double l) => l == l.roundToDouble() ? _miles(l) : l.toStringAsFixed(1).replaceAll('.', ',');

  static String _dos(int n) => n.toString().padLeft(2, '0');

  static String _fechaCorta(DateTime d) => '${_dos(d.day)} ${_meses[d.month - 1]} ${d.year}';

  static String _hora(DateTime d) => '${_dos(d.hour)}:${_dos(d.minute)}';

  String get _rotuloRango {
    final r = _rango;
    if (r == null) return 'Todo el período';
    return '${_fechaCorta(r.start)} – ${_fechaCorta(r.end)}';
  }

  // -------------------------------------------------------------- acciones

  Future<void> _seleccionarRango() async {
    final ahora = DateTime.now();
    final elegido = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: DateTime(ahora.year + 1, 12, 31),
      initialDateRange: _rango,
      helpText: 'Período de los registros',
      cancelText: 'CANCELAR',
      confirmText: 'ACEPTAR',
      saveText: 'ACEPTAR',
      locale: const Locale('es', 'CL'),
    );
    if (elegido != null) {
      setState(() {
        _rango = elegido;
        _pagina = 0;
      });
    }
  }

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
    if (seleccion == null) return; // cerró el diálogo sin elegir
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

  /// Abre el pop up para aprobar o rechazar un registro (también uno ya
  /// revisado, para corregirlo) y, si se actualizó, vuelve a cargar la lista.
  Future<void> _gestionar(RegistroCombustible r) async {
    final resultado = await mostrarDialogoRevisionCombustible(context, registro: r, repo: _repo);
    if (resultado == null || !mounted) return;
    final aprobado = resultado == 'aprobado';
    if (aprobado) {
      AppAlert.exito(
        context,
        titulo: 'Registro aprobado exitosamente',
        mensaje: 'El registro de combustible quedó aprobado.',
      );
    } else {
      AppAlert.eliminado(
        context,
        titulo: 'Registro rechazado exitosamente',
        mensaje: 'El registro de combustible quedó rechazado.',
      );
    }
    await _cargar();
  }

  // ----------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final filtrados = _filtrados;
    final totalLitros = filtrados.fold<double>(0, (suma, r) => suma + r.litros);
    final pendientes = filtrados.where((r) => r.estadoRevision.toLowerCase() == _estadoPendiente).length;
    final pag = paginar(filtrados, _pagina, _registrosPorPagina);
    final bool pantallaPequena = MediaQuery.of(context).size.width < 750;

    return AdminShell(
      selectedIndex: 15, // "Gestión Administrativa > Registros de Combustible"
      title: 'Registros de Combustible',
      subtitle: 'Revise las cargas de combustible reportadas por los conductores.',
      eyebrowIcon: Icons.local_gas_station_outlined,
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: pantallaPequena ? 16 : 32, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PageHeroBanner(
              icon: Icons.local_gas_station_outlined,
              watermarkIcon: Icons.local_shipping_rounded,
              title: 'Registros de Combustible',
              subtitle: 'Control y seguimiento de carga de combustible.',
            ),
            const SizedBox(height: 20),
            PageTabs(
              items: const [
                PageTabItem(label: 'Registros de combustible', icon: Icons.local_gas_station_outlined),
                PageTabItem(label: 'Cartola histórica', icon: Icons.history),
              ],
              selected: _tabActual,
              onChanged: (i) => setState(() => _tabActual = i),
            ),
            const SizedBox(height: 22),
            if (_tabActual == 0) ...[
              BarraFiltrosLista(
                periodo: SelectorPeriodo(
                  rotulo: _rotuloRango,
                  onTap: _seleccionarRango,
                  activo: _rango != null,
                  onLimpiar: () => setState(() {
                    _rango = null;
                    _pagina = 0;
                  }),
                ),
                hintBusqueda: 'Buscar conductor...',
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
              MetricasFila(
                children: [
                  MetricaCard(
                    label: 'Total registros',
                    value: '${filtrados.length}',
                    icon: Icons.local_gas_station_outlined,
                    color: AppColors.primary,
                  ),
                  MetricaCard(
                    label: 'Litros totales',
                    value: '${_litros(totalLitros)} L',
                    icon: Icons.water_drop_outlined,
                    color: PageHeroBanner.navyClaro,
                  ),
                  MetricaCard(
                    label: 'Pendientes de revisión',
                    value: '$pendientes',
                    icon: Icons.pending_actions_outlined,
                    color: AppColors.warning,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              _buildTabla(pag, filtrados.length),
              const SizedBox(height: 24),
              _buildAvisoRevision(),
            ] else
              CartolaHistoricaTab(registros: _registros, cargando: _cargando, error: _error),
          ],
        ),
      ),
    );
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

  Widget _buildTabla(PaginaResultado<RegistroCombustible> pag, int total) {
    return TablaLista<RegistroCombustible>(
      titulo: 'Listado de Registros',
      icono: Icons.list_alt_outlined,
      conteo: '$total ${total == 1 ? 'registro' : 'registros'}',
      columnas: _columnas,
      filas: pag.visibles,
      cargando: _cargando,
      error: _error,
      onReintentar: _cargando ? null : _cargar,
      acciones: [
        IconButton(
          tooltip: 'Refrescar registros',
          icon: const Icon(Icons.refresh, size: 20, color: AppColors.textSecondary),
          onPressed: _cargando ? null : _cargar,
        ),
      ],
      vacio: _buildVacio(hayRegistros: _registros.isNotEmpty),
      pie: PaginacionTabla(
        total: total,
        pagina: pag.pagina,
        porPagina: _registrosPorPagina,
        onCambiarPagina: (p) => setState(() => _pagina = p),
      ),
      celdas: (r) => [
        _buildConductor(r.conductorEtiqueta),
        Text('${_miles(r.odometro)} km', style: EstiloTabla.dato),
        Text('${_litros(r.litros)} L', style: EstiloTabla.dato),
        Text(formatearClp(r.costoTotal), style: EstiloTabla.datoFuerte),
        _buildFecha(r.registradoEn),
        EstadoPill.tipo(_etiquetaEstado(r.estadoRevision), _tipoEstado(r.estadoRevision)),
        _botonGestionar(r),
      ],
      tarjetaAngosta: _buildTarjetaAngosta,
    );
  }

  Widget _buildVacio({required bool hayRegistros}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
      child: Center(
        child: Column(
          children: [
            Icon(
              hayRegistros ? Icons.search_off_outlined : Icons.local_gas_station_outlined,
              size: 32,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 10),
            Text(
              hayRegistros
                  ? 'No hay registros con los filtros seleccionados.'
                  : 'Aún no hay registros de combustible.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  /// Avatar + nombre completo (si es largo baja a otra línea, nunca se corta).
  Widget _buildConductor(String nombre) {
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

  /// Fecha en una línea y hora en la siguiente, con ícono de calendario.
  Widget _buildFecha(DateTime d) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.calendar_today_outlined, size: 17, color: AppColors.textSecondary),
        const SizedBox(width: 9),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_fechaCorta(d), style: EstiloTabla.datoFuerte),
            Text(_hora(d), style: EstiloTabla.datoSecundario),
          ],
        ),
      ],
    );
  }

  Widget _botonGestionar(RegistroCombustible r, {bool completo = false}) {
    final boton = ElevatedButton.icon(
      onPressed: () => _gestionar(r),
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

  /// Versión para pantallas angostas: cada registro es un bloque apilado.
  Widget _buildTarjetaAngosta(RegistroCombustible r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildConductor(r.conductorEtiqueta),
        const SizedBox(height: 8),
        EstadoPill.tipo(_etiquetaEstado(r.estadoRevision), _tipoEstado(r.estadoRevision)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [
            _datoCompacto(Icons.speed_outlined, '${_miles(r.odometro)} km'),
            _datoCompacto(Icons.local_gas_station_outlined, '${_litros(r.litros)} L'),
            _datoCompacto(Icons.payments_outlined, formatearClp(r.costoTotal)),
            _datoCompacto(Icons.schedule, '${_fechaCorta(r.registradoEn)}, ${_hora(r.registradoEn)}'),
          ],
        ),
        const SizedBox(height: 12),
        _botonGestionar(r, completo: true),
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

  Widget _buildAvisoRevision() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.infoBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.infoBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(8)),
            alignment: Alignment.center,
            child: const Icon(Icons.fact_check_outlined, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Revisión de registros',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary),
                ),
                SizedBox(height: 4),
                Text(
                  'Los registros en estado Pendiente aún no han sido revisados. Verifique la foto del '
                  'voucher y la del tablero antes de aprobarlos u observarlos.',
                  style: TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "pendiente" -> "Pendiente". Se muestra el valor real de la base, así que
/// cualquier estado nuevo aparece sin tocar el código.
String _etiquetaEstado(String estado) {
  final e = estado.trim();
  if (e.isEmpty) return 'Sin estado';
  return e[0].toUpperCase() + e.substring(1).toLowerCase();
}

/// Color de la pastilla según el estado de revisión.
EstadoTipo _tipoEstado(String estado) {
  switch (estado.trim().toLowerCase()) {
    case 'pendiente':
      return EstadoTipo.alerta;
    case 'aprobado':
    case 'aprobada':
      return EstadoTipo.ok;
    case 'observado':
    case 'observada':
    case 'rechazado':
    case 'rechazada':
      return EstadoTipo.peligro;
    default: // estado que todavía no tiene color propio
      return EstadoTipo.neutro;
  }
}