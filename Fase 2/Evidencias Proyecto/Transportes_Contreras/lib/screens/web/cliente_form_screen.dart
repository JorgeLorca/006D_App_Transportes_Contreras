import 'package:flutter/material.dart';

import '../../models/cliente.dart';
import '../../models/comuna.dart';
import '../../models/region.dart';
import '../../repositories/clientes_repository.dart';
import '../../repositories/repository_exception.dart';
import '../../repositories/ubicaciones_repository.dart';
import '../../theme/app_colors.dart';
import '../../utils/clp_input_formatter.dart';
import '../../utils/formato.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/form_section_card.dart';
import '../../widgets/modificar_form_layout.dart';

import '../../widgets/app_alert.dart';

/// Formulario de alta de un cliente (socio logístico) para el panel admin
/// web de Transportes Contreras.
class ClienteFormScreen extends StatefulWidget {
  const ClienteFormScreen({super.key, this.onGuardar});

  final ValueChanged<Cliente>? onGuardar;

  @override
  State<ClienteFormScreen> createState() => _ClienteFormScreenState();
}

class _ClienteFormScreenState extends State<ClienteFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nombreEmpresaCtrl = TextEditingController();
  final _contactoCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  final _direccionCtrl = TextEditingController();

  // Tarifas — camión simple.
  final _valorViajeCtrl = TextEditingController();
  final _tarifaNocturnaCtrl = TextEditingController();
  final _peonetaCtrl = TextEditingController();

  // Tarifas — camión rampla.
  final _valorViajeRamplaCtrl = TextEditingController();
  final _tarifaNocturnaRamplaCtrl = TextEditingController();
  final _peonetaRamplaCtrl = TextEditingController();

  final _repo = ClientesRepository();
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

  /// Campos obligatorios vacíos, en el orden en que aparecen en el formulario.
  List<String> _camposFaltantes() {
    final faltantes = <String>[];
    if (_nombreEmpresaCtrl.text.trim().isEmpty) faltantes.add('Nombre de la empresa');
    if (_contactoCtrl.text.trim().isEmpty) faltantes.add('Contacto responsable');
    if (_telefonoCtrl.text.trim().isEmpty) faltantes.add('Teléfono de contacto');
    if (_direccionCtrl.text.trim().isEmpty) faltantes.add('Dirección');
    if (_selectedRegionId == null) faltantes.add('Región');
    if (_selectedComunaId == null) faltantes.add('Comuna');
    if (_valorViajeCtrl.text.trim().isEmpty) faltantes.add('Valor viaje estándar');
    if (_tarifaNocturnaCtrl.text.trim().isEmpty) faltantes.add('Tarifa nocturna / recargo');
    if (_peonetaCtrl.text.trim().isEmpty) faltantes.add('Peoneta');
    if (_valorViajeRamplaCtrl.text.trim().isEmpty) faltantes.add('Valor viaje rampla');
    if (_tarifaNocturnaRamplaCtrl.text.trim().isEmpty) faltantes.add('Tarifa nocturna rampla');
    if (_peonetaRamplaCtrl.text.trim().isEmpty) faltantes.add('Peoneta rampla');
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

    final cliente = Cliente(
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
      tema: FormTema.crear,
      titulo: 'Confirmar registro de cliente',
      mensaje: 'Revisa los datos antes de guardar. Estas tarifas se usarán para la liquidación de servicios '
          'según el tipo de camión que se asigne a cada viaje.',
      resumen: {
        'Empresa': cliente.nombreEmpresa,
        'Contacto': cliente.nombreContacto,
        'Teléfono': cliente.telefono,
        'Dirección': cliente.direccion,
        'Región': regionNombre,
        'Comuna': comunaNombre,
        'Viaje (camión simple)': formatearClp(cliente.valorViajeCamion),
        'Nocturna (camión simple)': formatearClp(cliente.tarifaNocturnaCamion),
        'Peoneta (camión simple)': formatearClp(cliente.valorPeonetaCamion),
        'Viaje (camión rampla)': formatearClp(cliente.valorViajeRampla),
        'Nocturna (camión rampla)': formatearClp(cliente.tarifaNocturnaRampla),
        'Peoneta (camión rampla)': formatearClp(cliente.valorPeonetaRampla),
      },
      icono: Icons.apartment_outlined,
    );
    if (!confirmado || !mounted) return;

    setState(() => _guardando = true);
    try {
      await _repo.crear(cliente);
      if (!mounted) return;
      widget.onGuardar?.call(cliente);
      AppAlert.exito(
        context,
        titulo: 'Cliente registrado exitosamente',
        mensaje: 'El cliente "${cliente.nombreEmpresa}" fue agregado correctamente.',
      );
      _limpiarFormulario();
    } on RepositoryException catch (e) {
      if (!mounted) return;
      AppAlert.error(context, titulo: 'No se pudo guardar el cliente', mensaje: e.mensaje);
    } catch (_) {
      if (!mounted) return;
      AppAlert.error(
        context,
        titulo: 'No se pudo guardar el cliente',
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

  void _limpiarFormulario() {
    _formKey.currentState?.reset();
    _nombreEmpresaCtrl.clear();
    _contactoCtrl.clear();
    _telefonoCtrl.clear();
    _direccionCtrl.clear();
    _valorViajeCtrl.clear();
    _tarifaNocturnaCtrl.clear();
    _peonetaCtrl.clear();
    _valorViajeRamplaCtrl.clear();
    _tarifaNocturnaRamplaCtrl.clear();
    _peonetaRamplaCtrl.clear();
    setState(() {
      _selectedRegionId = null;
      _selectedComunaId = null;
      _comunas = [];
    });
  }

  @override
  Widget build(BuildContext context) {
    return CrearFormLayout(
      formKey: _formKey,
      selectedIndex: 11,
      shellTitle: 'Registro de Cliente',
      shellSubtitle: 'Alta de nuevos socios logísticos en la plataforma',
      bannerIcon: Icons.apartment_outlined,
      bannerWatermarkIcon: Icons.apartment_rounded,
      bannerTitle: 'Registro de Cliente',
      bannerSubtitle: 'Registre la información legal, de contacto y las tarifas del nuevo socio logístico.',
      avisoMensaje: 'Formulario de registro oficial para administración de Transportes Contreras. '
          'Toda la información ingresada será auditada y se utilizará para la liquidación automática de servicios.',
      guardando: _guardando,
      onGuardar: _guardar,
      textoGuardar: 'GUARDAR CLIENTE',
      textoGuardando: 'GUARDANDO...',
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
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
              'finalizar el registro.',
        ),
      ],
    );
  }

  Widget _buildTarifas() {
    return TarjetaSeccionForm(
      icon: Icons.attach_money,
      title: 'Configuración de Tarifas',
      subtitle: 'Defina las tarifas para cada tipo de camión que se le puede asignar a este cliente. '
          'El viaje se cobra con el juego de tarifas que corresponda al camión usado.',
      child: Column(
        children: [
          _buildEtiquetaTipoCamion(
            icono: Icons.local_shipping_outlined,
            texto: 'Camión simple',
          ),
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
          _buildEtiquetaTipoCamion(
            icono: Icons.rv_hookup_outlined,
            texto: 'Camión rampla',
          ),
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