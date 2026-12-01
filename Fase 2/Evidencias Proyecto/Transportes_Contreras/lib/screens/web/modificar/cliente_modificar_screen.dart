import 'package:flutter/material.dart';

import '../../../models/cliente.dart';
import '../../../models/comuna.dart';
import '../../../models/region.dart';
import '../../../repositories/clientes_repository.dart';
import '../../../repositories/repository_exception.dart';
import '../../../repositories/ubicaciones_repository.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/clp_input_formatter.dart';
import '../../../utils/formato.dart';
import '../../../widgets/modificar_form_layout.dart';
import '../../../widgets/app_alert.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/form_section_card.dart';

/// Screen dedicada a **modificar** un cliente ya existente (socio
/// logístico) del panel admin web de Transportes Contreras.
class ClienteModificarScreen extends StatefulWidget {
  const ClienteModificarScreen({super.key, required this.cliente, this.onActualizar});

  final Cliente cliente;
  final ValueChanged<Cliente>? onActualizar;

  @override
  State<ClienteModificarScreen> createState() => _ClienteModificarScreenState();
}

class _ClienteModificarScreenState extends State<ClienteModificarScreen> {
  final _formKey = GlobalKey<FormState>();

  late final _nombreEmpresaCtrl =
      TextEditingController(text: widget.cliente.nombreEmpresa);
  late final _contactoCtrl =
      TextEditingController(text: widget.cliente.nombreContacto);
  late final _telefonoCtrl =
      TextEditingController(text: widget.cliente.telefono.replaceFirst('+56 ', '').trim());
  late final _direccionCtrl =
      TextEditingController(text: widget.cliente.direccion);

  // Tarifas — camión simple.
  late final _valorViajeCtrl =
      TextEditingController(text: _numeroParaCampo(widget.cliente.valorViajeCamion));
  late final _tarifaNocturnaCtrl =
      TextEditingController(text: _numeroParaCampo(widget.cliente.tarifaNocturnaCamion));
  late final _peonetaCtrl =
      TextEditingController(text: _numeroParaCampo(widget.cliente.valorPeonetaCamion));

  // Tarifas — camión rampla.
  late final _valorViajeRamplaCtrl =
      TextEditingController(text: _numeroParaCampo(widget.cliente.valorViajeRampla));
  late final _tarifaNocturnaRamplaCtrl =
      TextEditingController(text: _numeroParaCampo(widget.cliente.tarifaNocturnaRampla));
  late final _peonetaRamplaCtrl =
      TextEditingController(text: _numeroParaCampo(widget.cliente.valorPeonetaRampla));

  final _repo = ClientesRepository();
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
    _contactoCtrl.dispose();
    _telefonoCtrl.dispose();
    _direccionCtrl.dispose();
    _valorViajeCtrl.dispose();
    _tarifaNocturnaCtrl.dispose();
    _peonetaCtrl.dispose();
    _valorViajeRamplaCtrl.dispose();
    _tarifaNocturnaRamplaCtrl.dispose();
    _peonetaRamplaCtrl.dispose();
    super.dispose();
  }

  static String _numeroParaCampo(double valor) {
    return ClpInputFormatter.formatear(valor);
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
    final regionExiste = _regiones.any((r) => r.id == widget.cliente.regionId);
    if (!regionExiste) return;

    setState(() => _selectedRegionId = widget.cliente.regionId);
    await _cargarComunas(widget.cliente.regionId);
    if (!mounted) return;

    final comunaExiste = _comunas.any((c) => c.id == widget.cliente.comunaId);
    if (comunaExiste) {
      setState(() => _selectedComunaId = widget.cliente.comunaId);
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

  String? _validarTelefono(String? v) {
    if (v == null || v.trim().isEmpty) return 'Ingresa el teléfono de contacto';
    if (v.trim().length != 9) return 'Debe tener 9 dígitos';
    return null;
  }

  String? _validarMonto(String? v) {
    if (v == null || v.trim().isEmpty) return 'Ingresa un monto';
    final monto = ClpInputFormatter.aDouble(v);
    if (monto == null || monto < 0) return 'Monto inválido';
    return null;
  }

  Future<void> _actualizar() async {
    if (_guardando) return;
    if (!_formKey.currentState!.validate()) return;

    final clienteActualizado = Cliente(
      id: widget.cliente.id,
      nombreEmpresa: capitalizarTexto(_nombreEmpresaCtrl.text),
      nombreContacto: capitalizarTexto(_contactoCtrl.text),
      telefono: '+56 ${_telefonoCtrl.text.trim()}',
      direccion: capitalizarTexto(_direccionCtrl.text),
      comunaId: _selectedComunaId!,
      regionId: _selectedRegionId!,
      valorViajeCamion: ClpInputFormatter.aDouble(_valorViajeCtrl.text)!,
      tarifaNocturnaCamion: ClpInputFormatter.aDouble(_tarifaNocturnaCtrl.text)!,
      valorPeonetaCamion: ClpInputFormatter.aDouble(_peonetaCtrl.text)!,
      valorViajeRampla: ClpInputFormatter.aDouble(_valorViajeRamplaCtrl.text)!,
      tarifaNocturnaRampla: ClpInputFormatter.aDouble(_tarifaNocturnaRamplaCtrl.text)!,
      valorPeonetaRampla: ClpInputFormatter.aDouble(_peonetaRamplaCtrl.text)!,
    );

    final regionNombre = _regiones
        .firstWhere((r) => r.id == _selectedRegionId, orElse: () => const Region(id: '', nombre: '—'))
        .nombre;
    final comunaNombre = _comunas
        .firstWhere((c) => c.id == _selectedComunaId, orElse: () => const Comuna(id: '', nombre: '—', regionId: ''))
        .nombre;

    final confirmado = await mostrarDialogoConfirmacion(
      context,
      titulo: 'Confirmar actualización de cliente',
      mensaje: 'Revisa los datos antes de guardar los cambios. Estas tarifas se usarán para la liquidación '
          'de servicios según el tipo de camión que se asigne a cada viaje.',
      resumen: {
        'Empresa': clienteActualizado.nombreEmpresa,
        'Contacto': clienteActualizado.nombreContacto,
        'Teléfono': clienteActualizado.telefono,
        'Dirección': clienteActualizado.direccion,
        'Región': regionNombre,
        'Comuna': comunaNombre,
        'Viaje (camión simple)': formatearClp(clienteActualizado.valorViajeCamion),
        'Nocturna (camión simple)': formatearClp(clienteActualizado.tarifaNocturnaCamion),
        'Peoneta (camión simple)': formatearClp(clienteActualizado.valorPeonetaCamion),
        'Viaje (camión rampla)': formatearClp(clienteActualizado.valorViajeRampla),
        'Nocturna (camión rampla)': formatearClp(clienteActualizado.tarifaNocturnaRampla),
        'Peoneta (camión rampla)': formatearClp(clienteActualizado.valorPeonetaRampla),
      },
      icono: Icons.edit_outlined,
      textoConfirmar: 'CONFIRMAR Y ACTUALIZAR',
    );
    if (!confirmado || !mounted) return;

    setState(() => _guardando = true);
    try {
      await _repo.actualizar(clienteActualizado);
      if (!mounted) return;
      widget.onActualizar?.call(clienteActualizado);
      AppAlert.exito(
        context,
        titulo: 'Cliente actualizado exitosamente',
        mensaje: 'Los datos del cliente "${clienteActualizado.nombreEmpresa}" fueron guardados.',
      );
      Navigator.of(context).pop(true);
    } on RepositoryException catch (e) {
      if (!mounted) return;
      AppAlert.error(context, titulo: 'No se pudo actualizar el cliente', mensaje: e.mensaje);
    } catch (_) {
      if (!mounted) return;
      AppAlert.error(
        context,
        titulo: 'No se pudo actualizar el cliente',
        mensaje: 'Revisa tu conexión e inténtalo de nuevo.',
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  void _mostrarMensaje(String texto, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto), backgroundColor: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ModificarFormLayout(
      formKey: _formKey,
      selectedIndex: 11,
      shellTitle: 'Modificar Cliente',
      bannerIcon: Icons.apartment_outlined,
      bannerWatermarkIcon: Icons.apartment_rounded,
      bannerTitle: 'Modificar Cliente',
      bannerSubtitle: 'Actualice la información del socio logístico.',
      avisoMensaje: 'Estás modificando un cliente existente. Los cambios se guardan sobre el mismo '
          'registro y se reflejarán de inmediato en las liquidaciones futuras.',
      guardando: _guardando,
      onGuardar: _actualizar,
      textoGuardar: 'ACTUALIZAR CLIENTE',
      textoGuardando: 'ACTUALIZANDO...',
      secciones: [
        ColumnasFlex(
          izquierda: _buildDatosGenerales(),
          derecha: _buildTarifas(),
        ),
      ],
    );
  }

  Widget _buildDatosGenerales() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TarjetaSeccionForm(
          icon: Icons.apartment_outlined,
          title: 'Datos Generales',
          subtitle: 'Información legal, de contacto y ubicación de la organización.',
          child: Column(
            children: [
              LabeledTextField(
                label: 'Nombre empresa / razón social',
                controller: _nombreEmpresaCtrl,
                hint: 'Ej: Logística Continental S.A.',
                icon: Icons.apartment_outlined,
                validator: (v) => _requerido(v, 'Ingresa el nombre de la empresa'),
              ),
              const SizedBox(height: 16),
              LabeledTextField(
                label: 'Contacto (persona responsable)',
                controller: _contactoCtrl,
                hint: 'Ej: Juan Pérez',
                icon: Icons.person_outline,
                validator: (v) => _requerido(v, 'Ingresa el contacto responsable'),
              ),
              const SizedBox(height: 16),
              LabeledPhoneField(
                label: 'Teléfono de contacto',
                controller: _telefonoCtrl,
                validator: _validarTelefono,
              ),
              const SizedBox(height: 16),
              LabeledTextField(
                label: 'Dirección legal / operativa',
                controller: _direccionCtrl,
                hint: 'Calle, Número',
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
        const SizedBox(height: 16),
        const NotaInformativa(
          cursiva: true,
          texto: 'Los valores ingresados se utilizarán como base para la liquidación de servicios '
              'automáticos. Asegúrese de verificar las tarifas contractuales vigentes antes de '
              'guardar los cambios.',
        ),
      ],
    );
  }

  Widget _buildTarifas() {
    return TarjetaSeccionForm(
      icon: Icons.attach_money,
      title: 'Configuración de Tarifas',
      subtitle: 'Ajuste las tarifas para cada tipo de camión que se le puede asignar a este cliente. '
          'El viaje se cobra con el juego de tarifas que corresponda al camión usado.',
      child: Column(
        children: [
          _buildEtiquetaTipoCamion(icono: Icons.local_shipping_outlined, texto: 'Camión simple'),
          const SizedBox(height: 14),
          LabeledCurrencyField(
            label: 'Valor viaje estándar (CLP)',
            controller: _valorViajeCtrl,
            prefixIcon: Icons.local_shipping_outlined,
            validator: _validarMonto,
          ),
          const SizedBox(height: 16),
          LabeledCurrencyField(
            label: 'Tarifa nocturna / recargo (CLP)',
            controller: _tarifaNocturnaCtrl,
            prefixIcon: Icons.nightlight_outlined,
            validator: _validarMonto,
          ),
          const SizedBox(height: 16),
          LabeledCurrencyField(
            label: 'Peoneta (CLP)',
            controller: _peonetaCtrl,
            prefixIcon: Icons.groups_outlined,
            validator: _validarMonto,
          ),
          const SizedBox(height: 22),
          const Divider(color: AppColors.border),
          const SizedBox(height: 18),
          _buildEtiquetaTipoCamion(icono: Icons.rv_hookup_outlined, texto: 'Camión rampla'),
          const SizedBox(height: 14),
          LabeledCurrencyField(
            label: 'Valor viaje rampla (CLP)',
            controller: _valorViajeRamplaCtrl,
            prefixIcon: Icons.local_shipping_outlined,
            validator: _validarMonto,
          ),
          const SizedBox(height: 16),
          LabeledCurrencyField(
            label: 'Tarifa nocturna rampla (CLP)',
            controller: _tarifaNocturnaRamplaCtrl,
            prefixIcon: Icons.nightlight_outlined,
            validator: _validarMonto,
          ),
          const SizedBox(height: 16),
          LabeledCurrencyField(
            label: 'Peoneta rampla (CLP)',
            controller: _peonetaRamplaCtrl,
            prefixIcon: Icons.groups_outlined,
            validator: _validarMonto,
          ),
        ],
      ),
    );
  }

  Widget _buildEtiquetaTipoCamion({required IconData icono, required String texto}) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 14, color: AppColors.textPrimary),
            const SizedBox(width: 6),
            Text(
              texto.toUpperCase(),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}