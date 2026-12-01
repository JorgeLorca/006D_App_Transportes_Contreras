import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/camion.dart';
import '../../repositories/camiones_repository.dart';
import '../../repositories/repository_exception.dart';
import '../../theme/app_colors.dart';
import '../../widgets/document_upload_field.dart';
import '../../widgets/form_section_card.dart';
import '../../widgets/app_alert.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/modificar_form_layout.dart';

import '../../utils/formato.dart';

class CamionFormScreen extends StatefulWidget {
  const CamionFormScreen({super.key, this.onGuardar});

  final ValueChanged<Camion>? onGuardar;

  @override
  State<CamionFormScreen> createState() => _CamionFormScreenState();
}

class _CamionFormScreenState extends State<CamionFormScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controladores de Texto
  final _marcaCtrl = TextEditingController();
  final _modeloCtrl = TextEditingController();
  final _tipoCtrl = TextEditingController();
  final _anioCtrl = TextEditingController();
  final _patenteCtrl = TextEditingController();

  // Controladores y Fechas para Documentos
  final _revTecnicaFechaCtrl = TextEditingController();
  final _permisoFechaCtrl = TextEditingController();
  final _soapFechaCtrl = TextEditingController();
  final _padronFechaCtrl = TextEditingController();

  DateTime? _vencRevision;
  DateTime? _vencPermiso;
  DateTime? _vencSoap;
  DateTime? _vencPadron;

  final _repo = CamionesRepository();

  XFile? _revisionFile;
  XFile? _permisoFile;
  XFile? _soapFile;
  XFile? _padronFile;

  bool _guardando = false;
  int _formVersion = 0;

  @override
  void dispose() {
    _marcaCtrl.dispose();
    _modeloCtrl.dispose();
    _tipoCtrl.dispose();
    _anioCtrl.dispose();
    _patenteCtrl.dispose();
    _revTecnicaFechaCtrl.dispose();
    _permisoFechaCtrl.dispose();
    _soapFechaCtrl.dispose();
    _padronFechaCtrl.dispose();
    super.dispose();
  }

  Future<void> _seleccionarAnio(BuildContext context) async {
    final now = DateTime.now();

    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text(
            'Selecciona el Año de Fabricación',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: 300,
            height: 300,
            child: YearPicker(
              firstDate: DateTime(1980),
              lastDate: DateTime(now.year + 1),
              selectedDate: _anioCtrl.text.isNotEmpty
                  ? DateTime(int.tryParse(_anioCtrl.text) ?? now.year)
                  : now,
              onChanged: (DateTime dateTime) {
                setState(() {
                  _anioCtrl.text = dateTime.year.toString();
                });
                Navigator.pop(context);
              },
            ),
          ),
        );
      },
    );
  }

  Future<void> _seleccionarFecha(
    BuildContext context,
    TextEditingController controller,
    Function(DateTime) onSelected,
  ) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 10),
      helpText: 'Selecciona fecha de vencimiento',
      cancelText: 'CANCELAR',
      confirmText: 'ACEPTAR',
      locale: const Locale('es', 'CL'),
    );
    if (picked != null) {
      setState(() {
        onSelected(picked);
        controller.text =
            '${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}';
      });
    }
  }

  void _avisarPatenteDuplicada(String patente) {
    AppAlert.error(
      context,
      titulo: 'No se pudo registrar el camión',
      mensaje: 'La patente $patente ya existe en el sistema.',
    );
  }

  void _mostrarMensaje(String texto, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto), backgroundColor: color),
    );
  }

  void _limpiarFormulario() {
    _formKey.currentState?.reset();
    _marcaCtrl.clear();
    _modeloCtrl.clear();
    _tipoCtrl.clear();
    _anioCtrl.clear();
    _patenteCtrl.clear();
    _revTecnicaFechaCtrl.clear();
    _permisoFechaCtrl.clear();
    _soapFechaCtrl.clear();
    _padronFechaCtrl.clear();
    setState(() {
      _vencRevision = null;
      _vencPermiso = null;
      _vencSoap = null;
      _vencPadron = null;
      _revisionFile = null;
      _permisoFile = null;
      _soapFile = null;
      _padronFile = null;
      _formVersion++;
    });
  }

  /// Campos obligatorios vacíos, en el orden en que aparecen en el formulario.
  List<String> _camposFaltantes() {
    final faltantes = <String>[];
    if (_marcaCtrl.text.trim().isEmpty) faltantes.add('Marca');
    if (_modeloCtrl.text.trim().isEmpty) faltantes.add('Modelo');
    if (_tipoCtrl.text.trim().isEmpty) faltantes.add('Tipo de camión');
    if (_patenteCtrl.text.trim().isEmpty) faltantes.add('Patente del camión');
    if (_anioCtrl.text.trim().isEmpty) faltantes.add('Año de fabricación');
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

    final camion = Camion(
      patente: _patenteCtrl.text.trim().toUpperCase(),
      marca: capitalizarTexto(_marcaCtrl.text),
      modelo: _modeloCtrl.text.trim().toUpperCase(),
      anio: int.parse(_anioCtrl.text.trim()),
    );

    final confirmado = await mostrarDialogoConfirmacion(
      context,
      tema: FormTema.crear,
      titulo: 'Confirmar Registro de Camión',
      mensaje: 'Verifique los datos del vehículo antes de guardar.',
      resumen: {
        'Patente': camion.patente,
        'Marca': camion.marca,
        'Modelo': camion.modelo,
        'Tipo': _tipoCtrl.text.trim(),
        'Año': camion.anio.toString(),
        'Estado': camion.estado,
        'Rev. Técnica': _revisionFile != null ? 'Adjunta' : 'Sin adjuntar',
        'Permiso Circ.': _permisoFile != null ? 'Adjunto' : 'Sin adjuntar',
        'SOAP': _soapFile != null ? 'Adjunto' : 'Sin adjuntar',
        'Padrón': _padronFile != null ? 'Adjunto' : 'Sin adjuntar',
      },
      icono: Icons.local_shipping_outlined,
    );

    if (!confirmado || !mounted) return;

    setState(() => _guardando = true);
    try {
      await _repo.crear(
        camion,
        revisionTecnica: _revisionFile,
        permisoCirculacion: _permisoFile,
        seguroSoap: _soapFile,
        padron: _padronFile,
      );
      if (!mounted) return;
      widget.onGuardar?.call(camion);
      AppAlert.exito(
        context,
        titulo: 'Camión registrado exitosamente',
        mensaje: 'El camión patente "${camion.patente}" fue agregado al inventario.',
      );
      _limpiarFormulario();
    } on RepositoryException catch (e) {
      if (!mounted) return;
      if (AppAlert.esErrorDuplicado(e.mensaje)) {
        _avisarPatenteDuplicada(camion.patente);
      } else {
        _mostrarMensaje(e.mensaje, Colors.red.shade700);
      }
    } catch (e) {
      if (!mounted) return;
      if (AppAlert.esErrorDuplicado(e.toString())) {
        _avisarPatenteDuplicada(camion.patente);
      } else {
        _mostrarMensaje(
          'No se pudo guardar el camión. Revisa tu conexión e inténtalo de nuevo.',
          Colors.red.shade700,
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CrearFormLayout(
      formKey: _formKey,
      selectedIndex: 10,
      shellTitle: 'Gestión de Flota: Registro de Camión',
      bannerIcon: Icons.local_shipping_outlined,
      bannerWatermarkIcon: Icons.local_shipping_rounded,
      bannerTitle: 'Registro de Camión',
      bannerSubtitle: 'Ingrese los datos técnicos y legales del vehículo para su monitoreo y asignación de servicios.',
      avisoMensaje: 'Asegúrese de que la patente y los documentos estén al día para la correcta '
          'asignación de servicios logísticos.',
      guardando: _guardando,
      onGuardar: _guardar,
      textoGuardar: 'GUARDAR CAMIÓN',
      textoGuardando: 'GUARDANDO...',
      secciones: [
        TarjetaSeccionForm(
          icon: Icons.build_outlined,
          title: 'Información Técnica del Vehículo',
          child: GrillaResponsiva(
            columnas: 3,
            anchoMinimo: 750,
            espacioH: 16,
            hijos: [
              LabeledTextField(
                label: 'Marca',
                controller: _marcaCtrl,
                hint: 'Ej: Volvo',
                icon: Icons.minor_crash_outlined,
                validator: (v) => v == null || v.isEmpty ? 'Requerido' : null,
              ),
              LabeledTextField(
                label: 'Modelo',
                controller: _modeloCtrl,
                hint: 'Ej: FH16',
                icon: Icons.local_shipping_outlined,
                validator: (v) => v == null || v.isEmpty ? 'Requerido' : null,
              ),
              LabeledTextField(
                label: 'Tipo de Camión',
                controller: _tipoCtrl,
                hint: 'Ej: Articulado',
                icon: Icons.category_outlined,
                validator: (v) => v == null || v.isEmpty ? 'Requerido' : null,
              ),
              LabeledTextField(
                label: 'Patente (PPU)',
                controller: _patenteCtrl,
                hint: 'Ej: ABCD-12',
                icon: Icons.subtitles_outlined,
                validator: (v) => v == null || v.isEmpty ? 'Ingresa la patente' : null,
              ),
              LabeledTextField(
                label: 'Año de Fabricación',
                controller: _anioCtrl,
                hint: 'aaaa',
                icon: Icons.calendar_today_outlined,
                readOnly: true,
                onTap: () => _seleccionarAnio(context),
                validator: (v) => v == null || v.isEmpty ? 'Requerido' : null,
              ),
            ],
          ),
        ),
        TarjetaSeccionForm(
          icon: Icons.folder_open_outlined,
          title: 'Gestión de Documentación',
          subtitle: 'Los conductores asignados podrán ver estos documentos en sus dispositivos.',
          child: GrillaResponsiva(
            columnas: 4,
            anchoMinimo: 900,
            espacioH: 14,
            espacioV: 14,
            hijos: [
              _buildDocItem(
                title: 'Revisión Técnica',
                docKey: 'revision',
                dateCtrl: _revTecnicaFechaCtrl,
                onDateTap: () => _seleccionarFecha(context, _revTecnicaFechaCtrl, (d) => _vencRevision = d),
                onFileSelected: (f) => setState(() => _revisionFile = f),
              ),
              _buildDocItem(
                title: 'Permiso de Circulación',
                docKey: 'permiso',
                dateCtrl: _permisoFechaCtrl,
                onDateTap: () => _seleccionarFecha(context, _permisoFechaCtrl, (d) => _vencPermiso = d),
                onFileSelected: (f) => setState(() => _permisoFile = f),
              ),
              _buildDocItem(
                title: 'Seguro SOAP',
                docKey: 'soap',
                dateCtrl: _soapFechaCtrl,
                onDateTap: () => _seleccionarFecha(context, _soapFechaCtrl, (d) => _vencSoap = d),
                onFileSelected: (f) => setState(() => _soapFile = f),
              ),
              _buildDocItem(
                title: 'Padrón',
                docKey: 'padron',
                dateCtrl: _padronFechaCtrl,
                onDateTap: () => _seleccionarFecha(context, _padronFechaCtrl, (d) => _vencPadron = d),
                onFileSelected: (f) => setState(() => _padronFile = f),
              ),
            ],
          ),
        ),
        const NotaInformativa(
          icon: Icons.verified_outlined,
          texto: 'Al guardar estos datos, confirma que la información es verídica y que los documentos '
              'adjuntos son legibles. El sistema auditará las fechas de vencimiento automáticamente.',
        ),
      ],
    );
  }

  Widget _buildDocItem({
    required String title,
    required String docKey,
    required TextEditingController dateCtrl,
    required VoidCallback onDateTap,
    required ValueChanged<XFile> onFileSelected,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            softWrap: true,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 14),
          LabeledTextField(
            label: 'Vencimiento',
            controller: dateCtrl,
            hint: 'dd/mm/aaaa',
            icon: Icons.calendar_today_outlined,
            readOnly: true,
            onTap: onDateTap,
          ),
          const SizedBox(height: 14),
          DocumentUploadField(
            key: ValueKey('$docKey-$_formVersion'),
            label: 'Documento',
            onFileSelected: onFileSelected,
          ),
        ],
      ),
    );
  }
}