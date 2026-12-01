import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/trabajador.dart';
import '../../repositories/repository_exception.dart';
import '../../repositories/trabajadores_repository.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_alert.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/document_upload_field.dart';
import '../../widgets/form_section_card.dart';
import '../../widgets/modificar_form_layout.dart';

import '../../utils/formato.dart';

/// Formulario de alta de un trabajador (conductor) para el panel admin web
/// de Transportes Contreras.
class TrabajadorFormScreen extends StatefulWidget {
  const TrabajadorFormScreen({super.key, this.onGuardar});

  /// Callback opcional que recibe el trabajador guardado.
  final ValueChanged<Trabajador>? onGuardar;

  @override
  State<TrabajadorFormScreen> createState() => _TrabajadorFormScreenState();
}

class _TrabajadorFormScreenState extends State<TrabajadorFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nombreCtrl = TextEditingController();
  final _rutCtrl = TextEditingController();
  final _fechaCtrl = TextEditingController();
  final _correoCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  final _rutFocusNode = FocusNode();
  final _repo = TrabajadoresRepository();

  DateTime? _fechaNacimiento;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _carnetCargado = false;
  bool _licenciaCargada = false;
  XFile? _carnetFile;
  XFile? _licenciaFile;
  bool _guardando = false;
  int _formVersion = 0;

  @override
  void initState() {
    super.initState();
    _rutFocusNode.addListener(_onRutFocusChange);
  }

  void _onRutFocusChange() {
    if (_rutFocusNode.hasFocus) {
      final crudo = _rutCtrl.text.replaceAll(RegExp(r'[.-]'), '');
      _rutCtrl.value = TextEditingValue(
        text: crudo,
        selection: TextSelection.collapsed(offset: crudo.length),
      );
    } else {
      _formatearRut();
    }
  }

  void _formatearRut() {
    final limpio = _rutCtrl.text.replaceAll(RegExp(r'[^0-9kK]'), '');
    if (limpio.length < 2) return;
    final cuerpo = limpio.substring(0, limpio.length - 1);
    final verificador = limpio.substring(limpio.length - 1).toUpperCase();
    setState(() => _rutCtrl.text = '${_conPuntosDeMiles(cuerpo)}-$verificador');
  }

  String _conPuntosDeMiles(String digitos) {
    final invertido = digitos.split('').reversed.join();
    final bloques = <String>[];
    for (var i = 0; i < invertido.length; i += 3) {
      final fin = (i + 3 < invertido.length) ? i + 3 : invertido.length;
      bloques.add(invertido.substring(i, fin));
    }
    return bloques.join('.').split('').reversed.join();
  }

  @override
  void dispose() {
    _rutFocusNode.dispose();
    _nombreCtrl.dispose();
    _rutCtrl.dispose();
    _fechaCtrl.dispose();
    _correoCtrl.dispose();
    _telefonoCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  bool get _docsPendientes => !_carnetCargado || !_licenciaCargada;

  Future<void> _seleccionarFecha() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 25),
      firstDate: DateTime(now.year - 80),
      lastDate: now,
      helpText: 'Fecha de nacimiento',
      cancelText: 'CANCELAR',
      confirmText: 'ACEPTAR',
      locale: const Locale('es', 'CL'),
    );
    if (picked != null) {
      setState(() {
        _fechaNacimiento = picked;
        _fechaCtrl.text = '${picked.day.toString().padLeft(2, '0')}/'
            '${picked.month.toString().padLeft(2, '0')}/${picked.year}';
      });
    }
  }

  String? _validarNombre(String? v) {
    if (v == null || v.trim().isEmpty) return 'Ingresa el nombre completo';
    if (v.trim().split(' ').length < 2) return 'Ingresa nombre y apellido';
    return null;
  }

  String? _validarRut(String? v) {
    if (v == null || v.trim().isEmpty) return 'Ingresa el RUT';
    final regex = RegExp(r'^\d{1,2}\.\d{3}\.\d{3}-[\dkK]$');
    if (!regex.hasMatch(v.trim())) return 'Formato inválido (ej: 21.267.588-3 o 2.348.393-K)';
    return null;
  }

  String? _validarCorreo(String? v) {
    if (v == null || v.trim().isEmpty) return 'Ingresa el correo electrónico';
    final regex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w+$');
    if (!regex.hasMatch(v.trim())) return 'Correo inválido';
    return null;
  }

  String? _validarTelefono(String? v) {
    if (v == null || v.trim().isEmpty) return 'Ingresa el teléfono de contacto';
    if (v.trim().length != 9) return 'Debe tener 9 dígitos';
    return null;
  }

  String? _validarPassword(String? v) {
    if (v == null || v.isEmpty) return 'Ingresa una contraseña';
    if (v.length < 8) return 'Mínimo 8 caracteres';
    return null;
  }

  String? _validarConfirmPassword(String? v) {
    if (v != _passwordCtrl.text) return 'Las contraseñas no coinciden';
    return null;
  }

  /// Campos obligatorios vacíos, en el orden en que aparecen en el formulario.
  List<String> _camposFaltantes() {
    final faltantes = <String>[];
    if (_nombreCtrl.text.trim().isEmpty) faltantes.add('Nombre completo');
    if (_rutCtrl.text.trim().isEmpty) faltantes.add('RUT');
    if (_correoCtrl.text.trim().isEmpty) faltantes.add('Correo electrónico');
    if (_telefonoCtrl.text.trim().isEmpty) faltantes.add('Teléfono de contacto');
    if (_passwordCtrl.text.isEmpty) faltantes.add('Contraseña');
    if (_confirmPasswordCtrl.text.isEmpty) faltantes.add('Confirmar contraseña');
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

    final confirmado = await mostrarDialogoConfirmacion(
      context,
      tema: FormTema.crear,
      titulo: 'Confirmar registro de trabajador',
      mensaje: 'Revisa los datos antes de guardar.',
      resumen: {
        'Nombre': _nombreCtrl.text.trim(),
        'RUT': _rutCtrl.text.trim(),
        'Fecha de nacimiento': _fechaCtrl.text,
        'Correo': _correoCtrl.text.trim(),
        'Teléfono': '+56 ${_telefonoCtrl.text.trim()}',
        'Carnet': _carnetFile != null ? 'Adjunto' : 'Sin adjuntar',
        'Licencia': _licenciaFile != null ? 'Adjunta' : 'Sin adjuntar',
      },
      icono: Icons.badge_outlined,
    );
    if (!confirmado || !mounted) return;

    setState(() => _guardando = true);

    try {
      final authResponse = await Supabase.instance.client.functions.invoke(
        'crear_conductor',
        body: {
          'email': _correoCtrl.text.trim(),
          'password': _passwordCtrl.text,
        },
      );

      final responseData = authResponse.data;
      final String? authId =
          responseData is Map ? responseData['auth_id'] as String? : null;
      if (authId == null) {
        debugPrint('crear_conductor respondió sin auth_id: $responseData');
        throw RepositoryException(
            'La función crear_conductor no devolvió el auth_id. Respuesta: $responseData');
      }

      final trabajador = Trabajador(
        authId: authId,
        nombreCompleto: capitalizarTexto(_nombreCtrl.text),
        rut: _rutCtrl.text.trim(),
        fechaNacimiento: _fechaNacimiento,
        correo: _correoCtrl.text.trim().toLowerCase(),
        telefono: '+56 ${_telefonoCtrl.text.trim()}',
      );

      try {
        await _repo.crear(trabajador, carnet: _carnetFile, licencia: _licenciaFile);
      } catch (_) {
        // Si falla el guardado, deshacemos el usuario de Auth para no dejarlo huérfano.
        await _revertirUsuarioAuth(authId);
        rethrow;
      }

      if (!mounted) return;
      widget.onGuardar?.call(trabajador);
      AppAlert.exito(
        context,
        titulo: 'Trabajador registrado exitosamente',
        mensaje: '${trabajador.nombreCompleto} fue agregado a la nómina.',
      );
      _limpiarFormulario();
    } on FunctionException catch (e) {
      debugPrint('FunctionException: status=${e.status} details=${e.details} reason=${e.reasonPhrase}');
      if (!mounted) return;
      if (e.status == 409 || AppAlert.esErrorDuplicado('${e.details} ${e.reasonPhrase}')) {
        _avisarDuplicado(esCorreo: true);
        return;
      }
      _mostrarMensaje(
          'Error al crear credenciales de Auth (${e.status}): ${e.details ?? e.reasonPhrase}',
          Colors.red.shade700);
    } on RepositoryException catch (e) {
      debugPrint('RepositoryException: ${e.mensaje}');
      if (!mounted) return;
      if (AppAlert.esErrorDuplicado(e.mensaje)) {
        _avisarDuplicado(esCorreo: _apuntaACorreo(e.mensaje));
        return;
      }
      _mostrarMensaje(e.mensaje, Colors.red.shade700);
    } catch (e, st) {
      debugPrint('Error guardando trabajador: $e\n$st');
      if (!mounted) return;
      if (AppAlert.esErrorDuplicado(e.toString())) {
        _avisarDuplicado(esCorreo: _apuntaACorreo(e.toString()));
        return;
      }
      _mostrarMensaje('No se pudo guardar el trabajador: $e', Colors.red.shade700);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  /// ¿El texto del error menciona al correo? Si no, se asume que es el RUT.
  bool _apuntaACorreo(String detalle) {
    final t = detalle.toLowerCase();
    // Si falló la función crear_conductor (paso de Auth), el duplicado es el correo.
    return t.contains('email') ||
        t.contains('correo') ||
        t.contains('mail') ||
        t.contains('crear_conductor');
  }

  void _avisarDuplicado({required bool esCorreo}) {
    AppAlert.error(
      context,
      titulo: 'No se pudo registrar al trabajador',
      mensaje: esCorreo
          ? 'El correo ${_correoCtrl.text.trim()} ya está registrado en el sistema.'
          : 'El RUT ${_rutCtrl.text.trim()} ya está registrado en el sistema.',
    );
  }

  Future<void> _revertirUsuarioAuth(String authId) async {
    try {
      await Supabase.instance.client.functions.invoke(
        'eliminar_conductor',
        body: {'auth_id': authId},
      );
    } catch (e) {
      debugPrint('No se pudo revertir el usuario de Auth $authId: $e');
    }
  }

  void _mostrarMensaje(String texto, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto), backgroundColor: color),
    );
  }

  void _limpiarFormulario() {
    _formKey.currentState?.reset();
    _nombreCtrl.clear();
    _rutCtrl.clear();
    _fechaCtrl.clear();
    _correoCtrl.clear();
    _telefonoCtrl.clear();
    _passwordCtrl.clear();
    _confirmPasswordCtrl.clear();
    setState(() {
      _fechaNacimiento = null;
      _carnetCargado = false;
      _licenciaCargada = false;
      _carnetFile = null;
      _licenciaFile = null;
      _formVersion++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool docsPendientes = _docsPendientes;

    return CrearFormLayout(
      formKey: _formKey,
      selectedIndex: 12,
      shellTitle: 'Registro de Trabajador',
      maxWidth: 900,
      bannerIcon: Icons.badge_outlined,
      bannerWatermarkIcon: Icons.groups_rounded,
      bannerTitle: 'Registro de Trabajador',
      bannerSubtitle: 'Complete todos los campos requeridos para el alta del personal en el sistema.',
      avisoMensaje: 'Estás registrando un nuevo trabajador. Sus credenciales le permitirán iniciar sesión '
          'en la aplicación móvil de Transportes Contreras.',
      guardando: _guardando,
      onGuardar: _guardar,
      textoGuardar: 'GUARDAR TRABAJADOR',
      textoGuardando: 'GUARDANDO...',
      secciones: [
        TarjetaSeccionForm(
          icon: Icons.person_outline,
          title: 'Nombre y identificación',
          child: Column(
            children: [
              LabeledTextField(
                label: 'Nombre completo',
                controller: _nombreCtrl,
                hint: 'Ej: Juan Pérez González',
                icon: Icons.person_outline,
                validator: _validarNombre,
              ),
              const SizedBox(height: 16),
              GrillaResponsiva(
                anchoMinimo: 620,
                espacioH: 16,
                hijos: [_buildCampoRut(), _buildCampoFechaNacimiento()],
              ),
            ],
          ),
        ),
        TarjetaSeccionForm(
          icon: Icons.mail_outline,
          title: 'Información de contacto',
          child: GrillaResponsiva(
            anchoMinimo: 620,
            espacioH: 16,
            hijos: [_buildCampoCorreo(), _buildCampoTelefono()],
          ),
        ),
        TarjetaSeccionForm(
          icon: Icons.fingerprint,
          title: 'Acceso a la app',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.crearBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.crearBorder),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 18, color: AppColors.crearDark),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Estas credenciales permitirán al trabajador iniciar sesión en la aplicación móvil de Transportes Contreras.',
                        style: TextStyle(fontSize: 13, color: AppColors.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GrillaResponsiva(
                anchoMinimo: 620,
                espacioH: 16,
                hijos: [_buildCampoPassword(), _buildCampoConfirmPassword()],
              ),
            ],
          ),
        ),
        TarjetaSeccionForm(
          icon: Icons.description_outlined,
          title: 'Documentación',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GrillaResponsiva(
                anchoMinimo: 620,
                espacioH: 16,
                hijos: [
                  DocumentUploadField(
                    key: ValueKey('carnet-$_formVersion'),
                    label: 'Carnet de identidad',
                    onFileSelected: (f) => setState(() {
                      _carnetFile = f;
                      _carnetCargado = true;
                    }),
                  ),
                  DocumentUploadField(
                    key: ValueKey('licencia-$_formVersion'),
                    label: 'Licencia de conducir',
                    onFileSelected: (f) => setState(() {
                      _licenciaFile = f;
                      _licenciaCargada = true;
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    docsPendientes ? Icons.error_outline : Icons.check_circle_outline,
                    size: 16,
                    color: docsPendientes ? AppColors.warning : AppColors.success,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      docsPendientes ? 'Aún faltan documentos por adjuntar.' : 'Documentos completos.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: docsPendientes ? AppColors.warning : AppColors.success,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const NotaInformativa(
          texto: 'La revisión de documentos será realizada por el departamento de recursos humanos '
              'en un plazo de 24hs hábiles.',
        ),
      ],
    );
  }

  Widget _buildCampoRut() {
    return LabeledTextField(
      label: 'RUT',
      controller: _rutCtrl,
      focusNode: _rutFocusNode,
      hint: 'Ej: 21.267.588-3',
      icon: Icons.badge_outlined,
      keyboardType: TextInputType.text,
      validator: _validarRut,
      maxLength: 9,
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9kK]'))],
    );
  }

  Widget _buildCampoFechaNacimiento() {
    return LabeledTextField(
      label: 'Fecha de nacimiento',
      controller: _fechaCtrl,
      hint: 'dd/mm/aaaa',
      icon: Icons.calendar_today_outlined,
      readOnly: true,
      onTap: _seleccionarFecha,
    );
  }

  Widget _buildCampoCorreo() {
    return LabeledTextField(
      label: 'Correo electrónico',
      controller: _correoCtrl,
      hint: 'ejemplo@transcontreras.cl',
      icon: Icons.email_outlined,
      keyboardType: TextInputType.emailAddress,
      validator: _validarCorreo,
      helperText: 'Se utilizará para iniciar sesión en la plataforma.',
    );
  }

  Widget _buildCampoTelefono() {
    return LabeledPhoneField(
      label: 'Teléfono de contacto',
      controller: _telefonoCtrl,
      validator: _validarTelefono,
    );
  }

  Widget _buildCampoPassword() {
    return LabeledTextField(
      label: 'Contraseña',
      controller: _passwordCtrl,
      icon: Icons.lock_outline,
      obscureText: _obscurePassword,
      validator: _validarPassword,
      suffixIcon: IconButton(
        icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
      ),
    );
  }

  Widget _buildCampoConfirmPassword() {
    return LabeledTextField(
      label: 'Confirmar contraseña',
      controller: _confirmPasswordCtrl,
      icon: Icons.lock_outline,
      obscureText: _obscureConfirm,
      validator: _validarConfirmPassword,
      suffixIcon: IconButton(
        icon: Icon(_obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
        onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
      ),
    );
  }
}