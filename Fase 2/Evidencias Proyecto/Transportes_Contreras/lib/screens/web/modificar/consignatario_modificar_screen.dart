import 'package:flutter/material.dart';

import '../../../models/comuna.dart';
import '../../../models/consignatario.dart';
import '../../../models/region.dart';
import '../../../repositories/consignatarios_repository.dart';
import '../../../repositories/repository_exception.dart';
import '../../../repositories/ubicaciones_repository.dart';
import '../../../widgets/modificar_form_layout.dart';
import '../../../widgets/app_alert.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/form_section_card.dart';

import '../../../utils/formato.dart';

/// Screen dedicada a **modificar** un consignatario ya existente.
class ConsignatarioModificarScreen extends StatefulWidget {
  const ConsignatarioModificarScreen({super.key, required this.consignatario, this.onActualizar});

  final Consignatario consignatario;
  final ValueChanged<Consignatario>? onActualizar;

  @override
  State<ConsignatarioModificarScreen> createState() => _ConsignatarioModificarScreenState();
}

class _ConsignatarioModificarScreenState extends State<ConsignatarioModificarScreen> {
  final _formKey = GlobalKey<FormState>();

  late final _nombreEmpresaCtrl = TextEditingController(text: widget.consignatario.nombreEmpresa);
  late final _direccionCtrl = TextEditingController(text: widget.consignatario.direccion);

  final _repo = ConsignatariosRepository();
  final _ubicacionesRepo = UbicacionesRepository();

  List<Region> _regiones = [];
  List<Comuna> _comunas = [];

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
      await _preseleccionarUbicacion();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cargandoRegiones = false;
        _errorRegiones = 'No se pudieron cargar las regiones. Revisa tu conexión e inténtalo de nuevo.';
      });
    }
  }

  Future<void> _preseleccionarUbicacion() async {
    final regionExiste = _regiones.any((r) => r.id == widget.consignatario.regionId);
    if (!regionExiste) return;

    setState(() => _selectedRegionId = widget.consignatario.regionId);
    await _cargarComunas(widget.consignatario.regionId);
    if (!mounted) return;

    final comunaExiste = _comunas.any((c) => c.id == widget.consignatario.comunaId);
    if (comunaExiste) {
      setState(() => _selectedComunaId = widget.consignatario.comunaId);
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

  Future<void> _actualizar() async {
    if (_guardando) return;
    if (!_formKey.currentState!.validate()) return;

    final consignatarioActualizado = Consignatario(
      id: widget.consignatario.id,
      nombreEmpresa: capitalizarTexto(_nombreEmpresaCtrl.text),
      direccion: capitalizarTexto(_direccionCtrl.text),
      comunaId: _selectedComunaId!,
      regionId: _selectedRegionId!,
      creadoEn: widget.consignatario.creadoEn,
    );

    final regionNombre = _regiones
        .firstWhere((r) => r.id == _selectedRegionId, orElse: () => const Region(id: '', nombre: '—'))
        .nombre;
    final comunaNombre = _comunas
        .firstWhere((c) => c.id == _selectedComunaId, orElse: () => const Comuna(id: '', nombre: '—', regionId: ''))
        .nombre;

    final confirmado = await mostrarDialogoConfirmacion(
      context,
      titulo: 'Confirmar actualización de consignatario',
      mensaje: 'Revisa los datos antes de guardar los cambios.',
      resumen: {
        'Empresa': consignatarioActualizado.nombreEmpresa,
        'Dirección': consignatarioActualizado.direccion,
        'Región': regionNombre,
        'Comuna': comunaNombre,
      },
      icono: Icons.edit_outlined,
      textoConfirmar: 'CONFIRMAR Y ACTUALIZAR',
    );
    if (!confirmado || !mounted) return;

    setState(() => _guardando = true);
    try {
      await _repo.actualizar(consignatarioActualizado);
      if (!mounted) return;
      widget.onActualizar?.call(consignatarioActualizado);
      AppAlert.exito(
        context,
        titulo: 'Consignatario actualizado exitosamente',
        mensaje: 'Los datos de "${consignatarioActualizado.nombreEmpresa}" fueron guardados.',
      );
      Navigator.of(context).pop(true);
    } on RepositoryException catch (e) {
      if (!mounted) return;
      _mostrarMensaje(e.mensaje, Colors.red.shade700);
    } catch (_) {
      if (!mounted) return;
      _mostrarMensaje(
        'No se pudo actualizar el consignatario. Revisa tu conexión e inténtalo de nuevo.',
        Colors.red.shade700,
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ModificarFormLayout(
      formKey: _formKey,
      selectedIndex: 13,
      shellTitle: 'Modificar Consignatario',
      maxWidth: 760,
      bannerIcon: Icons.inventory_2_outlined,
      bannerWatermarkIcon: Icons.inventory_2_rounded,
      bannerTitle: 'Modificar Consignatario',
      bannerSubtitle: 'Actualice la información legal y de ubicación de la empresa receptora de la mercancía.',
      avisoMensaje: 'Estás modificando un consignatario existente.',
      guardando: _guardando,
      onGuardar: _actualizar,
      textoGuardar: 'ACTUALIZAR CONSIGNATARIO',
      textoGuardando: 'ACTUALIZANDO...',
      secciones: [
        TarjetaSeccionForm(
          icon: Icons.apartment_outlined,
          title: 'Datos del Consignatario',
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