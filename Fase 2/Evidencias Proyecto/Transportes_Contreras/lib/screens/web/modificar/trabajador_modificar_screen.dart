import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../models/trabajador.dart';
import '../../../repositories/repository_exception.dart';
import '../../../repositories/trabajadores_repository.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/modificar_form_layout.dart';
import '../../../widgets/app_alert.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/form_section_card.dart';

import '../../../utils/formato.dart';

/// Screen dedicada a **modificar** un trabajador (conductor) ya existente
/// del panel admin web de Transportes Contreras.
class TrabajadorModificarScreen extends StatefulWidget {
  const TrabajadorModificarScreen({super.key, required this.trabajador, this.onActualizar});

  final Trabajador trabajador;
  final ValueChanged<Trabajador>? onActualizar;

  @override
  State<TrabajadorModificarScreen> createState() => _TrabajadorModificarScreenState();
}

class _TrabajadorModificarScreenState extends State<TrabajadorModificarScreen> {
  final _formKey = GlobalKey<FormState>();

  late final _nombreCtrl = TextEditingController(text: widget.trabajador.nombreCompleto);
  late final _correoCtrl = TextEditingController(text: widget.trabajador.correo);
  late final _telefonoCtrl =
      TextEditingController(text: widget.trabajador.telefono.replaceFirst('+56 ', '').trim());
  late final _fechaCtrl = TextEditingController(text: _formatearFecha(widget.trabajador.fechaNacimiento));
  late final _rutCtrl = TextEditingController(text: widget.trabajador.rut);

  late DateTime? _fechaNacimiento = widget.trabajador.fechaNacimiento;

  final _repo = TrabajadoresRepository();

  XFile? _carnetFile;
  XFile? _licenciaFile;

  bool _guardando = false;

  static String _formatearFecha(DateTime? fecha) {
    if (fecha == null) return '';
    return '${fecha.day.toString().padLeft(2, '0')}/'
        '${fecha.month.toString().padLeft(2, '0')}/${fecha.year}';
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _correoCtrl.dispose();
    _telefonoCtrl.dispose();
    _fechaCtrl.dispose();
    _rutCtrl.dispose();
    super.dispose();
  }

  Future<void> _seleccionarFecha() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _fechaNacimiento ?? DateTime(now.year - 25),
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
        _fechaCtrl.text = _formatearFecha(picked);
      });
    }
  }

  String? _validarNombre(String? v) {
    if (v == null || v.trim().isEmpty) return 'Ingresa el nombre completo';
    if (v.trim().split(' ').length < 2) return 'Ingresa nombre y apellido';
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

  Future<void> _actualizar() async {
    if (_guardando) return;
    if (!_formKey.currentState!.validate()) return;

    final trabajadorActualizado = Trabajador(
      rut: widget.trabajador.rut,
      authId: widget.trabajador.authId,
      nombreCompleto: capitalizarTexto(_nombreCtrl.text),
      fechaNacimiento: _fechaNacimiento,
      correo: _correoCtrl.text.trim().toLowerCase(),
      telefono: '+56 ${_telefonoCtrl.text.trim()}',
      urlCedulaIdentidad: widget.trabajador.urlCedulaIdentidad,
      urlLicenciaConducir: widget.trabajador.urlLicenciaConducir,
      creadoEn: widget.trabajador.creadoEn,
    );

    final confirmado = await mostrarDialogoConfirmacion(
      context,
      titulo: 'Confirmar actualización de trabajador',
      mensaje: 'Revisa los datos antes de guardar los cambios.',
      resumen: {
        'Nombre': trabajadorActualizado.nombreCompleto,
        'RUT': trabajadorActualizado.rut,
        'Fecha de nacimiento': _fechaCtrl.text.isEmpty ? 'Sin registrar' : _fechaCtrl.text,
        'Correo': trabajadorActualizado.correo,
        'Teléfono': trabajadorActualizado.telefono,
        'Carnet': _carnetFile != null ? 'Se reemplazará' : 'Sin cambios',
        'Licencia': _licenciaFile != null ? 'Se reemplazará' : 'Sin cambios',
      },
      icono: Icons.edit_outlined,
      textoConfirmar: 'CONFIRMAR Y ACTUALIZAR',
    );
    if (!confirmado || !mounted) return;

    setState(() => _guardando = true);
    try {
      await _repo.actualizar(trabajadorActualizado, carnet: _carnetFile, licencia: _licenciaFile);
      if (!mounted) return;
      widget.onActualizar?.call(trabajadorActualizado);
      AppAlert.exito(
        context,
        titulo: 'Trabajador actualizado exitosamente',
        mensaje: 'Los datos de ${trabajadorActualizado.nombreCompleto} fueron guardados.',
      );
      Navigator.of(context).pop(true);
    } on RepositoryException catch (e) {
      if (!mounted) return;
      _mostrarMensaje(e.mensaje, Colors.red.shade700);
    } catch (_) {
      if (!mounted) return;
      _mostrarMensaje(
        'No se pudo actualizar el trabajador. Revisa tu conexión e inténtalo de nuevo.',
        Colors.red.shade700,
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
      selectedIndex: 12,
      shellTitle: 'Modificar Trabajador',
      bannerIcon: Icons.badge_outlined,
      bannerWatermarkIcon: Icons.badge_rounded,
      bannerTitle: 'Modificar Trabajador',
      bannerSubtitle: 'Actualice los datos personales, de contacto y la documentación del conductor.',
      avisoMensaje: 'Estás modificando un trabajador existente. El RUT no se puede cambiar.',
      guardando: _guardando,
      onGuardar: _actualizar,
      textoGuardar: 'ACTUALIZAR TRABAJADOR',
      textoGuardando: 'ACTUALIZANDO...',
      secciones: [
        ColumnasFlex(
          flexIzquierda: 2,
          anchoDerechaFijo: 340,
          espacio: 24,
          izquierda: _buildFormColumn(),
          derecha: _buildSideColumn(),
        ),
      ],
    );
  }

  Widget _buildFormColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
        const SizedBox(height: 20),
        TarjetaSeccionForm(
          icon: Icons.mail_outline,
          title: 'Información de contacto',
          child: GrillaResponsiva(
            anchoMinimo: 620,
            espacioH: 16,
            hijos: [_buildCampoCorreo(), _buildCampoTelefono()],
          ),
        ),
      ],
    );
  }

  Widget _buildCampoRut() {
    return LabeledTextField(
      label: 'RUT',
      controller: _rutCtrl,
      icon: Icons.badge_outlined,
      readOnly: true,
      helperText: 'El RUT no se puede modificar.',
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
      helperText: 'Cambiarlo aquí no modifica las credenciales de inicio de sesión del trabajador.',
    );
  }

  Widget _buildCampoTelefono() {
    return LabeledPhoneField(
      label: 'Teléfono de contacto',
      controller: _telefonoCtrl,
      validator: _validarTelefono,
    );
  }

  Widget _buildSideColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              const CircleAvatar(
                radius: 36,
                backgroundColor: AppColors.surfaceMuted,
                child: Icon(Icons.person, size: 36, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Text(
                widget.trabajador.nombreCompleto.toUpperCase(),
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
              Text('RUT: ${widget.trabajador.rut}',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TarjetaSeccionForm(
          icon: Icons.description_outlined,
          title: 'Documentación',
          subtitle: 'Opcional: solo si quieres reemplazarlos',
          child: Column(
            children: [
              DocumentoReemplazoCard(
                title: 'Carnet de identidad',
                cargado: widget.trabajador.urlCedulaIdentidad != null,
                onFileSelected: (f) => setState(() => _carnetFile = f),
              ),
              const SizedBox(height: 14),
              DocumentoReemplazoCard(
                title: 'Licencia de conducir',
                cargado: widget.trabajador.urlLicenciaConducir != null,
                onFileSelected: (f) => setState(() => _licenciaFile = f),
              ),
              const SizedBox(height: 12),
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, size: 14, color: AppColors.textSecondary),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Si no seleccionas un archivo nuevo, el documento que ya tenía cargado el trabajador '
                      'se mantiene sin cambios.',
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}