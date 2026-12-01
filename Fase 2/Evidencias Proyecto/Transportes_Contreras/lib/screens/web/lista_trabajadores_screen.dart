import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/trabajador.dart';
import '../../theme/app_colors.dart';
import 'trabajador_form_screen.dart';
import 'modificar/trabajador_modificar_screen.dart';
import '../../utils/csv_exporter.dart';
import '../../widgets/page_hero_banner.dart';
import '../../widgets/app_alert.dart';
import '../../widgets/listas/entity_list_card.dart';
import '../../widgets/listas/list_page_widgets.dart';
import '../../widgets/detalle_dialog.dart';
import '../../widgets/documento_viewer.dart';

typedef TrabajadorItem = Map<String, dynamic>;

class ListaTrabajadoresScreen extends StatefulWidget {
  const ListaTrabajadoresScreen({super.key});

  @override
  State<ListaTrabajadoresScreen> createState() => _ListaTrabajadoresScreenState();
}

class _ListaTrabajadoresScreenState extends State<ListaTrabajadoresScreen> {
  static const String _bucketDocumentos = 'documentos_identidad';

  final int _itemsPorPagina = 12;
  int _paginaActual = 1;
  bool _ordenAscendente = true;

  // Filtro de estado: 'todos', 'activo', 'en ruta', 'inactivo'
  String _filtroEstado = 'todos';

  List<TrabajadorItem> _datosOriginales = [];
  List<TrabajadorItem> _trabajadores = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  int get _totalPaginas {
    if (_trabajadores.isEmpty) return 1;
    return (_trabajadores.length / _itemsPorPagina).ceil();
  }

  List<TrabajadorItem> get _trabajadoresPaginados {
    if (_trabajadores.isEmpty) return [];
    final int inicio = (_paginaActual - 1) * _itemsPorPagina;
    if (inicio >= _trabajadores.length) return [];
    final int fin = (inicio + _itemsPorPagina > _trabajadores.length)
        ? _trabajadores.length
        : inicio + _itemsPorPagina;
    return _trabajadores.sublist(inicio, fin);
  }

  @override
  void initState() {
    super.initState();
    _cargarTrabajadoresDesdeSupabase();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _cargarTrabajadoresDesdeSupabase() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final supabase = Supabase.instance.client;

      // 1. Obtener todos los conductores
      final List listaRemota = await supabase.from('conductores').select('*');

      // 2. Obtener viajes con Cliente y Consignatario
      List listaViajes = [];
      try {
        listaViajes = await supabase
            .from('viajes')
            .select('conductor_rut, estado, fecha_viaje, iniciado_en, finalizado_en, clientes(nombre_empresa), consignatarios(nombre_empresa)')
            .order('fecha_viaje', ascending: false);
      } catch (e) {
        debugPrint('Aviso consultando viajes para trabajadores: $e');
      }

      // 3. Obtener el historial de asistencia
      List listaAsistencias = [];
      try {
        listaAsistencias = await supabase
            .from('asistencia')
            .select('conductor_rut, tipo_evento, hora_evento')
            .order('hora_evento', ascending: false);
      } catch (e) {
        debugPrint('Aviso consultando asistencia para trabajadores: $e');
      }

      if (mounted) {
        final List<TrabajadorItem> datosMapeados = [];

        for (final t in listaRemota) {
          if (t is! Map) continue;
          final TrabajadorItem map = TrabajadorItem.from(t);
          final String rut = (map['rut'] ?? '').toString().trim();
          final String nombre = (map['nombre_completo'] ?? 'Sin Nombre').toString();

          String iniciales = 'TR';
          final partes = nombre.trim().split(' ');
          if (partes.length >= 2 && partes[0].isNotEmpty && partes[1].isNotEmpty) {
            iniciales = '${partes[0][0]}${partes[1][0]}'.toUpperCase();
          } else if (partes.isNotEmpty && partes[0].isNotEmpty) {
            iniciales = partes[0][0].toUpperCase();
          }

          // Filtrar los viajes que pertenecen a este RUT y buscar si hay uno en_curso
          final List<TrabajadorItem> viajesDelChofer = [];
          TrabajadorItem? viajeEnCurso;

          for (final itemV in listaViajes) {
            if (itemV is Map) {
              final TrabajadorItem vMap = TrabajadorItem.from(itemV);
              final String rutViaje = (vMap['conductor_rut'] ?? '').toString().trim();
              if (rutViaje == rut) {
                viajesDelChofer.add(vMap);
                final String estV = (vMap['estado'] ?? '').toString().toLowerCase().trim();
                if (viajeEnCurso == null && estV == 'en_curso') {
                  viajeEnCurso = vMap;
                }
              }
            }
          }

          // Construir el texto real de Último Viaje: "Cliente -> Consignatario"
          String ultimoViajeTexto = 'Sin viajes registrados';
          final TrabajadorItem? viajeReferencia =
              viajeEnCurso ?? (viajesDelChofer.isNotEmpty ? viajesDelChofer.first : null);

          if (viajeReferencia != null) {
            String nombreCliente = 'Origen';
            final cliData = viajeReferencia['clientes'];
            if (cliData is Map) {
              nombreCliente = (cliData['nombre_empresa'] ?? 'Origen').toString();
            }

            String nombreConsignatario = 'Destino';
            final conData = viajeReferencia['consignatarios'];
            if (conData is Map) {
              nombreConsignatario = (conData['nombre_empresa'] ?? 'Destino').toString();
            }
            ultimoViajeTexto = '$nombreCliente ➔ $nombreConsignatario';
          }

          // Determinar el Estado real del trabajador ('En Ruta', 'Activo', 'Inactivo')
          String estadoReal = (map['estado'] ?? '').toString().trim();
          if (viajeEnCurso != null) {
            estadoReal = 'En Ruta';
          } else {
            TrabajadorItem? ultimaAsistencia;
            for (final itemA in listaAsistencias) {
              if (itemA is Map) {
                final TrabajadorItem aMap = TrabajadorItem.from(itemA);
                final String rutAsist = (aMap['conductor_rut'] ?? '').toString().trim();
                if (rutAsist == rut) {
                  ultimaAsistencia = aMap;
                  break;
                }
              }
            }

            if (ultimaAsistencia != null) {
              final String tipoEv = (ultimaAsistencia['tipo_evento'] ?? '').toString().toLowerCase().trim();
              estadoReal = (tipoEv == 'entrada') ? 'Activo' : 'Inactivo';
            } else if (estadoReal.isEmpty) {
              estadoReal = 'Inactivo';
            }
          }

          datosMapeados.add({
            'rut': rut,
            'nombre_completo': nombre,
            'fecha_nacimiento': (map['fecha_nacimiento'] ?? '').toString(),
            'email': (map['email'] ?? 'sin_correo@tcontreras.cl').toString(),
            'telefono': (map['telefono'] ?? '+56 9 --------').toString(),
            'auth_id': (map['auth_id'] ?? '').toString(),
            'url_cedula_identidad': (map['url_cedula_identidad'] ?? '').toString(),
            'url_licencia_conducir': (map['url_licencia_conducir'] ?? '').toString(),
            'creado_en': (map['creado_en'] ?? '').toString(),
            'nombre': nombre,
            'iniciales': iniciales,
            'estado': estadoReal,
            'ultimo_viaje': ultimoViajeTexto,
          });
        }

        setState(() {
          _datosOriginales = datosMapeados;
          _trabajadores = List<TrabajadorItem>.from(_datosOriginales);
          _isLoading = false;
        });
        _aplicarFiltrosYOrden();
      }
    } catch (e) {
      debugPrint('Error cargando trabajadores desde Supabase: $e');
      if (mounted) {
        setState(() {
          _datosOriginales = [];
          _trabajadores = [];
          _isLoading = false;
        });
      }
    }
  }

  String? _nullSiVacio(dynamic v) {
    final texto = (v ?? '').toString();
    return texto.isEmpty ? null : texto;
  }

  Future<void> _abrirFormularioEdicion(TrabajadorItem item) async {
    final fechaTexto = (item['fecha_nacimiento'] ?? '').toString();
    final fechaNacimiento = fechaTexto.isEmpty ? null : DateTime.tryParse(fechaTexto);

    final trabajadorExistente = Trabajador(
      rut: item['rut'] as String,
      nombreCompleto: item['nombre_completo'] as String,
      fechaNacimiento: fechaNacimiento,
      correo: item['email'] as String,
      telefono: item['telefono'] as String,
      authId: _nullSiVacio(item['auth_id']),
      urlCedulaIdentidad: _nullSiVacio(item['url_cedula_identidad']),
      urlLicenciaConducir: _nullSiVacio(item['url_licencia_conducir']),
    );

    final actualizado = await Navigator.of(context).push<bool>(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => TrabajadorModificarScreen(trabajador: trabajadorExistente),
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );

    if (actualizado == true) {
      _cargarTrabajadoresDesdeSupabase();
    }
  }

  Future<void> _eliminarTrabajador(TrabajadorItem trabajador) async {
    final bool? confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red, size: 24),
            SizedBox(width: 8),
            Text('Eliminar Trabajador', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          ],
        ),
        content: Text(
          '¿Estás seguro de que deseas eliminar a "${trabajador['nombre']}" (RUT: ${trabajador['rut']})?\nEsta acción no se puede deshacer.',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Eliminar', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    try {
      final resultado = await Supabase.instance.client
          .from('conductores')
          .delete()
          .eq('rut', trabajador['rut'])
          .select();

      // Si la BD no borró ninguna fila (normalmente por RLS), no lo sacamos de la lista.
      if (resultado.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'No se eliminó: la base de datos no borró ninguna fila (revisa la política RLS de DELETE en "conductores").'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Elimina también el usuario de acceso en Supabase Auth.
      String? avisoAuth;
      final authId = (trabajador['auth_id'] ?? '').toString();
      if (authId.isNotEmpty) {
        try {
          await Supabase.instance.client.functions.invoke(
            'eliminar_conductor',
            body: {'auth_id': authId},
          );
        } on FunctionException catch (e) {
          debugPrint('eliminar_conductor: status=${e.status} details=${e.details}');
          avisoAuth = 'Se eliminó el trabajador, pero no su usuario de acceso: ${e.details ?? e.reasonPhrase}';
        } catch (e) {
          debugPrint('eliminar_conductor error: $e');
          avisoAuth = 'Se eliminó el trabajador, pero no su usuario de acceso: $e';
        }
      }

      if (mounted) {
        setState(() {
          _datosOriginales.removeWhere((t) => t['rut'] == trabajador['rut']);
          _trabajadores.removeWhere((t) => t['rut'] == trabajador['rut']);
          if (_paginaActual > _totalPaginas) {
            _paginaActual = _totalPaginas;
          }
        });

        if (avisoAuth == null) {
          AppAlert.eliminado(
            context,
            titulo: 'Trabajador eliminado',
            mensaje: 'El trabajador fue eliminado correctamente.',
          );
        } else {
          // Se borró el trabajador pero falló el usuario de acceso: aviso aparte.
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(avisoAuth), backgroundColor: Colors.orange.shade800),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        AppAlert.error(
          context,
          titulo: 'No se pudo eliminar el trabajador',
          mensaje: 'Revisa tu conexión e inténtalo de nuevo.',
        );
      }
    }
  }

  void _aplicarFiltrosYOrden() {
    final query = _searchController.text.toLowerCase().trim();
    final queryRutLimpio = query.replaceAll(RegExp(r'[.-]'), '');
    final queryTelefono = query.replaceAll(RegExp(r'[\s+-]'), '');

    final filtrados = _datosOriginales.where((t) {
      // Filtro por estado
      if (_filtroEstado != 'todos' &&
          t['estado'].toString().toLowerCase().trim() != _filtroEstado) {
        return false;
      }

      if (query.isEmpty) return true;
      final nombre = t['nombre'].toString().toLowerCase();
      final rut = t['rut'].toString().toLowerCase();
      final rutLimpio = rut.replaceAll(RegExp(r'[.-]'), '');
      final telefono = t['telefono'].toString().replaceAll(RegExp(r'[\s+-]'), '');

      final coincideNombre = nombre.contains(query);
      final coincideRut = rut.contains(query) ||
          (queryRutLimpio.isNotEmpty && rutLimpio.contains(queryRutLimpio));
      final coincideTelefono = queryTelefono.isNotEmpty && telefono.contains(queryTelefono);

      return coincideNombre || coincideRut || coincideTelefono;
    }).toList();

    filtrados.sort((a, b) {
      final nombreA = a['nombre'].toString().toLowerCase();
      final nombreB = b['nombre'].toString().toLowerCase();
      return _ordenAscendente ? nombreA.compareTo(nombreB) : nombreB.compareTo(nombreA);
    });

    setState(() {
      _trabajadores = filtrados;
      if (_paginaActual > _totalPaginas) {
        _paginaActual = _totalPaginas;
      }
    });
  }

  void _filtrarTrabajadores(String query) {
    _paginaActual = 1;
    _aplicarFiltrosYOrden();
  }

  /// Abre el visor compartido de documentos de identidad.
  Future<void> _abrirModalDocumento({
    required String tituloDocumento,
    required String nombreConductor,
    required String rutConductor,
    required String? rutaArchivo,
  }) {
    return mostrarVisorDocumento(
      context,
      titulo: tituloDocumento,
      subtitulo: '$nombreConductor • RUT: $rutConductor',
      mensajeSinArchivo:
          'El trabajador $nombreConductor no tiene una fotografía adjuntada para: $tituloDocumento.',
      rutaArchivo: rutaArchivo,
      bucket: _bucketDocumentos,
      icono: Icons.badge_outlined,
    );
  }

  Future<void> _abrirFiltros() async {
    final r = await mostrarFiltroDialog<String>(
      context,
      descripcion: 'Filtrar trabajadores por estado:',
      actual: _filtroEstado,
      valorLimpiar: 'todos',
      opciones: const <OpcionFiltro<String>>[
        OpcionFiltro(
          valor: 'todos',
          titulo: 'Todos los trabajadores',
          subtitulo: 'Muestra el personal completo sin restricción',
        ),
        OpcionFiltro(
          valor: 'activo',
          titulo: 'Activo',
          subtitulo: 'Personal con entrada registrada',
          color: AppColors.success,
        ),
        OpcionFiltro(
          valor: 'en ruta',
          titulo: 'En Ruta',
          subtitulo: 'Conductores con un viaje en curso',
          color: Color(0xFFD97706),
        ),
        OpcionFiltro(
          valor: 'inactivo',
          titulo: 'Inactivo',
          subtitulo: 'Personal sin jornada activa',
          color: Color(0xFF991B1B),
        ),
      ],
    );
    if (r == null) return;
    _filtroEstado = r;
    _paginaActual = 1;
    _aplicarFiltrosYOrden();
  }

  String? get _textoFiltroActivo {
    switch (_filtroEstado) {
      case 'activo':
        return 'Filtro: Activo';
      case 'en ruta':
        return 'Filtro: En Ruta';
      case 'inactivo':
        return 'Filtro: Inactivo';
      default:
        return null;
    }
  }

  EstadoTipo _tipoEstado(String estado) {
    switch (estado.toLowerCase().trim()) {
      case 'activo':
        return EstadoTipo.ok;
      case 'en ruta':
        return EstadoTipo.alerta;
      default:
        return EstadoTipo.peligro;
    }
  }

  void _verDetalle(TrabajadorItem item) {
    final String nombre = item['nombre'].toString();
    final String rut = item['rut'].toString();
    final String estado = (item['estado'] ?? 'Inactivo').toString();

    Widget doc({
      required IconData icono,
      required String titulo,
      required String tituloVisor,
      required String clave,
    }) {
      final String ruta = (item[clave] ?? '').toString().trim();
      final bool adjunto = ruta.isNotEmpty && ruta.toLowerCase() != 'null';
      return DetalleDocumento(
        icono: icono,
        titulo: titulo,
        estado: EstadoBadge(
          texto: adjunto ? 'Adjunto' : 'Sin adjuntar',
          tipo: adjunto ? EstadoTipo.ok : EstadoTipo.alerta,
        ),
        onVer: () => _abrirModalDocumento(
          tituloDocumento: tituloVisor,
          nombreConductor: nombre,
          rutConductor: rut,
          rutaArchivo: ruta,
        ),
      );
    }

    mostrarFichaDetalle(
      context,
      tema: DetalleTema.claro,
      icono: Icons.person,
      titulo: nombre,
      subtitulo: 'RUT: $rut',
      marcaAgua: Icons.groups,
      estado: EstadoBadge(texto: estado, tipo: _tipoEstado(estado)),
      secciones: [
        DetalleSeccion(
          icono: Icons.person,
          titulo: 'Información Personal',
          child: DetalleCampos(
            columnas: 2,
            campos: [
              DetalleCampo(icono: Icons.person_outline, label: 'Nombre Completo', valor: nombre),
              DetalleCampo(icono: Icons.badge_outlined, label: 'RUT', valor: rut),
              DetalleCampo(
                icono: Icons.calendar_today_outlined,
                label: 'Fecha de Nacimiento',
                valor: formatearFecha((item['fecha_nacimiento'] ?? '').toString()),
              ),
            ],
          ),
        ),
        DetalleSeccion(
          icono: Icons.mail_outline,
          titulo: 'Información de Contacto',
          child: DetalleCampos(
            columnas: 2,
            campos: [
              DetalleCampo(
                icono: Icons.mail_outline,
                label: 'Correo Electrónico',
                valor: item['email'].toString(),
              ),
              DetalleCampo(
                icono: Icons.call_outlined,
                label: 'Teléfono de Contacto',
                valor: item['telefono'].toString(),
              ),
            ],
          ),
        ),
        DetalleSeccion(
          icono: Icons.description_outlined,
          titulo: 'Documentación',
          child: DetalleGrid(
            columnas: 2,
            children: [
              doc(
                icono: Icons.badge_outlined,
                titulo: 'Carnet de Identidad',
                tituloVisor: 'Cédula de Identidad',
                clave: 'url_cedula_identidad',
              ),
              doc(
                icono: Icons.directions_car_outlined,
                titulo: 'Licencia de Conducir',
                tituloVisor: 'Licencia de Conducir',
                clave: 'url_licencia_conducir',
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool esPantallaPequena = MediaQuery.of(context).size.width < 750;
    final double paddingHorizontal = esPantallaPequena ? 16.0 : 32.0;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: paddingHorizontal, vertical: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHeroBanner(
            icon: Icons.groups_outlined,
            watermarkIcon: Icons.engineering,
            title: 'Lista de Trabajadores',
            subtitle: 'Gestiona el personal de la empresa y sus roles en el sistema.',
          ),
          const SizedBox(height: 20),

          ListToolbar(
            controller: _searchController,
            hint: 'Buscar por nombre, RUT o teléfono...',
            onChanged: _filtrarTrabajadores,
            onFiltros: _abrirFiltros,
            filtroActivoTexto: _textoFiltroActivo,
            labelAgregar: 'Agregar Trabajador',
            iconoAgregar: Icons.person_add_alt_1,
            onAgregar: () async {
              await Navigator.of(context).push(
                PageRouteBuilder(
                  pageBuilder: (_, __, ___) => const TrabajadorFormScreen(),
                  transitionDuration: Duration.zero,
                  reverseTransitionDuration: Duration.zero,
                ),
              );
              _cargarTrabajadoresDesdeSupabase();
            },
          ),
          const SizedBox(height: 28),

          ListSectionHeader(
            titulo: 'Total de Trabajadores',
            contador: '${_trabajadores.length}',
            orden: SortDropdown<bool>(
              etiqueta: 'Ordenar:',
              valor: _ordenAscendente,
              opciones: const {true: 'A - Z', false: 'Z - A'},
              onChanged: (v) {
                _ordenAscendente = v;
                _paginaActual = 1;
                _aplicarFiltrosYOrden();
              },
            ),
            acciones: [
              ListIconButton(
                icono: Icons.download_outlined,
                tooltip: 'Exportar CSV',
                onPressed: _exportarCsvTrabajadores,
              ),
              ListIconButton(
                icono: Icons.refresh,
                tooltip: 'Refrescar trabajadores',
                onPressed: _cargarTrabajadoresDesdeSupabase,
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40.0),
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            )
          else if (_trabajadores.isEmpty)
            const ListEmptyState(
              icono: Icons.person_off_outlined,
              titulo: 'No se encontraron trabajadores registrados',
              mensaje: 'No hay personal en la base de datos o el criterio de búsqueda no arrojó resultados.',
            )
          else
            EntityGrid(
              itemCount: _trabajadoresPaginados.length,
              anchoMinimo: 460,
              maxColumnas: 2,
              itemBuilder: (context, index) {
                final item = _trabajadoresPaginados[index];
                final String estado = (item['estado'] ?? 'Inactivo').toString();
                return EntityListCard(
                  leading: CardAvatar.iniciales(item['iniciales'].toString()),
                  titulo: item['nombre'].toString(),
                  estado: EstadoBadge(texto: estado, tipo: _tipoEstado(estado)),
                  detalles: [
                    CardInfoLine(texto: 'RUT: ${item['rut']}', destacado: true),
                    CardInfoLine(icono: Icons.call_outlined, texto: item['telefono'].toString()),
                  ],
                  tooltipVer: 'Ver trabajador',
                  onVer: () => _verDetalle(item),
                  acciones: [
                    EntityCardAction(
                      label: 'Modificar Trabajador',
                      icono: Icons.edit_outlined,
                      onTap: () => _abrirFormularioEdicion(item),
                    ),
                    EntityCardAction(
                      label: 'Eliminar Trabajador',
                      icono: Icons.delete_outline,
                      destructiva: true,
                      onTap: () => _eliminarTrabajador(item),
                    ),
                  ],
                );
              },
            ),

          const SizedBox(height: 32),
          ListPaginator(
            pagina: _paginaActual,
            total: _totalPaginas,
            onChanged: (p) => setState(() => _paginaActual = p),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  void _exportarCsvTrabajadores() {
    if (_trabajadores.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay trabajadores para exportar.')),
      );
      return;
    }

    final encabezados = [
      'RUT',
      'Nombre Completo',
      'Fecha Nacimiento',
      'Correo Electrónico',
      'Teléfono',
      'Auth ID',
      'Doc. Cédula Identidad',
      'Doc. Licencia Conducir',
      'Fecha Creación',
      'Estado',
      'Último Viaje (Cliente -> Consignatario)',
    ];

    final filas = _trabajadores.map((t) {
      return [
        t['rut'] ?? '',
        t['nombre_completo'] ?? '',
        t['fecha_nacimiento'] ?? '',
        t['email'] ?? '',
        t['telefono'] ?? '',
        t['auth_id'] ?? '',
        t['url_cedula_identidad'] ?? '',
        t['url_licencia_conducir'] ?? '',
        t['creado_en'] ?? '',
        t['estado'] ?? '',
        t['ultimo_viaje'] ?? '',
      ];
    }).toList();

    CsvExporter.descargarCsv(
      nombreArchivo: 'reporte_conductores_completo',
      encabezados: encabezados,
      filas: filas,
    );
  }
}