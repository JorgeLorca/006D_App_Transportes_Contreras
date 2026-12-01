import 'package:flutter/material.dart';

import '../../models/comuna.dart';
import '../../models/consignatario.dart';
import '../../models/region.dart';
import '../../repositories/consignatarios_repository.dart';
import '../../repositories/repository_exception.dart';
import '../../repositories/ubicaciones_repository.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_alert.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/form_section_card.dart';
import '../../widgets/modificar_form_layout.dart';

import '../../utils/formato.dart';

/// Formulario de alta de un consignatario (empresa receptora de la
/// mercancía) para el panel admin web de Transportes Contreras.
class ConsignatarioFormScreen extends StatefulWidget {
  const ConsignatarioFormScreen({super.key, this.onGuardar});

  final ValueChanged<Consignatario>? onGuardar;

  @override
  State<ConsignatarioFormScreen> createState() => _ConsignatarioFormScreenState();
}

class _ConsignatarioFormScreenState extends State<ConsignatarioFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nombreEmpresaCtrl = TextEditingController();
  final _direccionCtrl = TextEditingController();

  final _repo = ConsignatariosRepository();
  final _ubicacionesRepo = UbicacionesRepository();

  // Datos cargados desde Supabase.
  List<Region> _regiones = [];
  List<Comuna> _comunas = [];

  // Valores seleccionados de los Dropdowns (ids, no texto).
  String? _selectedRegionId;
  String? _selectedComunaId;

  bool _cargandoRegiones = true;
  bool _cargandoComunas = false;
  String? _errorRegiones;

  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _cargarRegiones();
  }

  @override
  void dispose() {
    _nombreEmpresaCtrl.dispose();
    _direccionCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarRegiones() async {
    setState(() {
      _cargandoRegiones = true;
      _errorRegiones = null;
    });
    try {
      final regiones = await _ubicacionesRepo.obtenerRegiones();
      if (!mounted) return;
      setState(() {
        _regiones = regiones;
        _cargandoRegiones = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cargandoRegiones = false;
        _errorRegiones = 'No se pudieron cargar las regiones. Revisa tu conexión e inténtalo de nuevo.';
      });
    }
  }

  Future<void> _cargarComunas(String regionId) async {
    setState(() => _cargandoComunas = true);
    try {
      final comunas = await _ubicacionesRepo.obtenerComunasPorRegion(regionId);
      if (!mounted) return;
      setState(() {
        _comunas = comunas;
        _cargandoComunas = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _cargandoComunas = false);
      _mostrarMensaje('No se pudieron cargar las comunas de esa región.', Colors.red.shade700);
    }
  }

  void _onRegionChanged(String? regionId) {
    setState(() {
      _selectedRegionId = regionId;
      _selectedComunaId = null;
      _comunas = [];
    });
    if (regionId != null) _cargarComunas(regionId);
  }

  String? _requerido(String? v, String mensaje) {
    if (v == null || v.trim().isEmpty) return mensaje;
    return null;
  }

  void _mostrarMensaje(String texto, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto), backgroundColor: color),
    );
  }

  void _limpiarFormulario() {
    _formKey.currentState?.reset();
    _nombreEmpresaCtrl.clear();
    _direccionCtrl.clear();
    setState(() {
      _selectedRegionId = null;
      _selectedComunaId = null;
      _comunas = [];
    });
  }

  /// Campos obligatorios vacíos, en el orden en que aparecen en el formulario.
  List<String> _camposFaltantes() {
    final faltantes = <String>[];
    if (_nombreEmpresaCtrl.text.trim().isEmpty) faltantes.add('Nombre de la empresa');
    if (_direccionCtrl.text.trim().isEmpty) faltantes.add('Dirección');
    if (_selectedRegionId == null) faltantes.add('Región');
    if (_selectedComunaId == null) faltantes.add('Comuna');
    return faltantes;
  }

  Future<void> _guardar() async {
    if (_guardando) return;

    final faltantes = _camposFaltantes();
    if (faltantes.isNotEmpty) {
      _formKey.currentState!.validate(); // marca en rojo los campos vacíos
      await AppAlert.faltanDatos(context, campos: faltantes);
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final consignatario = Consignatario(
      nombreEmpresa: capitalizarTexto(_nombreEmpresaCtrl.text),
      direccion: capitalizarTexto(_direccionCtrl.text),
      comunaId: _selectedComunaId!,
      regionId: _selectedRegionId!,
    );

    final regionNombre = _regiones
        .firstWhere((r) => r.id == _selectedRegionId, orElse: () => const Region(id: '', nombre: '—'))
        .nombre;
    final comunaNombre = _comunas
        .firstWhere((c) => c.id == _selectedComunaId, orElse: () => const Comuna(id: '', nombre: '—', regionId: ''))
        .nombre;

    final confirmado = await mostrarDialogoConfirmacion(
      context,
      tema: FormTema.crear,
      titulo: 'Confirmar Registro de Consignatario',
      mensaje: 'Revisa los datos antes de guardar.',
      resumen: {
        'Empresa': consignatario.nombreEmpresa,
        'Dirección': consignatario.direccion,
        'Región': regionNombre,
        'Comuna': comunaNombre,
      },
      icono: Icons.apartment_outlined,
    );

    if (!confirmado || !mounted) return;

    setState(() => _guardando = true);
    try {
      await _repo.crear(consignatario);
      if (!mounted) return;
      widget.onGuardar?.call(consignatario);
      AppAlert.exito(
        context,
        titulo: 'Consignatario registrado exitosamente',
        mensaje: 'La empresa "${consignatario.nombreEmpresa}" fue agregada correctamente.',
      );
      _limpiarFormulario();
    } on RepositoryException catch (e) {
      if (!mounted) return;
      _mostrarMensaje(e.mensaje, Colors.red.shade700);
    } catch (_) {
      if (!mounted) return;
      _mostrarMensaje(
        'No se pudo guardar el consignatario. Revisa tu conexión e inténtalo de nuevo.',
        Colors.red.shade700,
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CrearFormLayout(
      formKey: _formKey,
      selectedIndex: 13,
      shellTitle: 'Formulario de Consignatario',
      shellSubtitle: 'Ingrese la información legal y de ubicación de la empresa receptora de la mercancía.',
      eyebrow: 'GESTIÓN DE CARGAS',
      eyebrowIcon: Icons.local_shipping_outlined,
      maxWidth: 760,
      bannerIcon: Icons.inventory_2_outlined,
      bannerWatermarkIcon: Icons.inventory_2_rounded,
      bannerTitle: 'Nuevo Consignatario',
      bannerSubtitle: 'Registre la información legal y de ubicación de la empresa receptora de la mercancía.',
      avisoMensaje: 'Estás registrando un nuevo consignatario. Completa los campos obligatorios.',
      guardando: _guardando,
      onGuardar: _guardar,
      textoGuardar: 'GUARDAR CONSIGNATARIO',
      textoGuardando: 'GUARDANDO...',
      secciones: [
        TarjetaSeccionForm(
          icon: Icons.apartment_outlined,
          title: 'Datos del Consignatario',
          subtitle: 'Campos obligatorios para la emisión del manifiesto de carga.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LabeledTextField(
                label: 'Nombre empresa',
                controller: _nombreEmpresaCtrl,
                hint: 'Ej: Distribuidora Nacional de Alimentos S.A.',
                icon: Icons.apartment_outlined,
                validator: (v) => _requerido(v, 'Ingresa el nombre de la empresa'),
              ),
              const SizedBox(height: 16),
              LabeledTextField(
                label: 'Dirección (Calle y Número)',
                controller: _direccionCtrl,
                hint: 'Ej: Av. Américo Vespucio 1234, Of. 201',
                icon: Icons.location_on_outlined,
                validator: (v) => _requerido(v, 'Ingresa la dirección'),
              ),
              const SizedBox(height: 16),
              UbicacionRegionComuna(
                regiones: _regiones,
                comunas: _comunas,
                regionId: _selectedRegionId,
                comunaId: _selectedComunaId,
                cargandoRegiones: _cargandoRegiones,
                cargandoComunas: _cargandoComunas,
                errorRegiones: _errorRegiones,
                onReintentar: _cargarRegiones,
                onRegionChanged: _onRegionChanged,
                onComunaChanged: (v) => setState(() => _selectedComunaId = v),
              ),
            ],
          ),
        ),
        const NotaInformativa(
          icon: Icons.apartment_outlined,
          texto: 'Asegúrese de que el nombre de la empresa coincida exactamente con la razón '
              'social registrada ante el Servicio de Impuestos Internos (SII) para evitar '
              'demoras en los procesos de despacho y recepción.',
        ),
      ],
    );
  }
}