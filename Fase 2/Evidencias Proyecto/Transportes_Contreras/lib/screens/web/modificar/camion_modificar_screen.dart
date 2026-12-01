import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../models/camion.dart';
import '../../../repositories/camiones_repository.dart';
import '../../../repositories/repository_exception.dart';
import '../../../utils/formato.dart';
import '../../../widgets/modificar_form_layout.dart';
import '../../../widgets/app_alert.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/form_section_card.dart';

/// Screen dedicada a **modificar** un camión ya existente de la flota de
/// Transportes Contreras.
class CamionModificarScreen extends StatefulWidget {
  const CamionModificarScreen({super.key, required this.camion, this.onActualizar});

  final Camion camion;
  final ValueChanged<Camion>? onActualizar;

  @override
  State<CamionModificarScreen> createState() => _CamionModificarScreenState();
}

class _CamionModificarScreenState extends State<CamionModificarScreen> {
  final _formKey = GlobalKey<FormState>();

  late final _marcaCtrl = TextEditingController(text: widget.camion.marca);
  late final _modeloCtrl = TextEditingController(text: widget.camion.modelo);
  late final _patenteCtrl = TextEditingController(text: widget.camion.patente);
  late final _anioCtrl = TextEditingController(text: widget.camion.anio.toString());

  final _repo = CamionesRepository();

  late bool _disponible =
      widget.camion.estado.toLowerCase() == 'disponible' ||
      widget.camion.estado.toLowerCase() == 'activo';

  XFile? _revisionFile;
  XFile? _permisoFile;
  XFile? _soapFile;
  XFile? _padronFile;

  bool _guardando = false;

  @override
  void dispose() {
    _marcaCtrl.dispose();
    _modeloCtrl.dispose();
    _patenteCtrl.dispose();
    _anioCtrl.dispose();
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
                setState(() => _anioCtrl.text = dateTime.year.toString());
                Navigator.pop(context);
              },
            ),
          ),
        );
      },
    );
  }

  Future<void> _actualizar() async {
    if (_guardando) return;
    if (!_formKey.currentState!.validate()) return;

    final camionActualizado = Camion(
      id: widget.camion.id,
      patente: widget.camion.patente, // no editable
      marca: capitalizarTexto(_marcaCtrl.text),
      modelo: _modeloCtrl.text.trim().toUpperCase(),
      anio: int.parse(_anioCtrl.text.trim()),
      estado: _disponible ? 'disponible' : 'no_disponible',
      urlRevisionTecnica: widget.camion.urlRevisionTecnica,
      urlPermisoCirculacion: widget.camion.urlPermisoCirculacion,
      urlSeguroSoap: widget.camion.urlSeguroSoap,
      urlPadron: widget.camion.urlPadron,
      creadoEn: widget.camion.creadoEn,
    );

    final confirmado = await mostrarDialogoConfirmacion(
      context,
      titulo: 'Confirmar actualización de camión',
      mensaje: 'Verifique los datos del vehículo antes de guardar los cambios.',
      resumen: {
        'Patente': camionActualizado.patente,
        'Marca': camionActualizado.marca,
        'Modelo': camionActualizado.modelo,
        'Año': camionActualizado.anio.toString(),
        'Estado': _disponible ? 'Disponible' : 'No disponible',
        'Rev. Técnica': _revisionFile != null ? 'Se reemplazará' : 'Sin cambios',
        'Permiso Circ.': _permisoFile != null ? 'Se reemplazará' : 'Sin cambios',
        'SOAP': _soapFile != null ? 'Se reemplazará' : 'Sin cambios',
        'Padrón': _padronFile != null ? 'Se reemplazará' : 'Sin cambios',
      },
      icono: Icons.edit_outlined,
      textoConfirmar: 'CONFIRMAR Y ACTUALIZAR',
    );
    if (!confirmado || !mounted) return;

    setState(() => _guardando = true);
    try {
      await _repo.actualizar(
        camionActualizado,
        revisionTecnica: _revisionFile,
        permisoCirculacion: _permisoFile,
        seguroSoap: _soapFile,
        padron: _padronFile,
      );
      if (!mounted) return;
      widget.onActualizar?.call(camionActualizado);
      AppAlert.exito(
        context,
        titulo: 'Camión actualizado exitosamente',
        mensaje: 'Los datos del camión patente "${camionActualizado.patente}" fueron guardados.',
      );
      Navigator.of(context).pop(true);
    } on RepositoryException catch (e) {
      if (!mounted) return;
      _mostrarMensaje(e.mensaje, Colors.red.shade700);
    } catch (_) {
      if (!mounted) return;
      _mostrarMensaje(
        'No se pudo actualizar el camión. Revisa tu conexión e inténtalo de nuevo.',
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
    final campoMarca = LabeledTextField(
      label: 'Marca',
      controller: _marcaCtrl,
      hint: 'Ej: Volvo',
      icon: Icons.apartment_outlined,
      validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
    );
    final campoModelo = LabeledTextField(
      label: 'Modelo',
      controller: _modeloCtrl,
      hint: 'Ej: FH16',
      icon: Icons.local_shipping_outlined,
      validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
    );
    final campoPatente = LabeledTextField(
      label: 'Patente (PPU)',
      controller: _patenteCtrl,
      icon: Icons.credit_card_outlined,
      readOnly: true,
      helperText: 'La patente no se puede modificar.',
    );
    final campoAnio = LabeledTextField(
      label: 'Año de Fabricación',
      controller: _anioCtrl,
      hint: 'aaaa',
      icon: Icons.calendar_today_outlined,
      readOnly: true,
      onTap: () => _seleccionarAnio(context),
      validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
    );

    return ModificarFormLayout(
      formKey: _formKey,
      selectedIndex: 10,
      shellTitle: 'Gestión de Flota: Modificar Camión',
      bannerIcon: Icons.local_shipping_outlined,
      bannerWatermarkIcon: Icons.local_shipping_rounded,
      bannerTitle: 'Modificar Camión',
      bannerSubtitle: 'Actualiza la información del camión en el sistema.',
      avisoMensaje: 'Estás modificando un camión existente. La patente no se puede cambiar.',
      guardando: _guardando,
      onGuardar: _actualizar,
      textoGuardar: 'GUARDAR CAMIÓN',
      secciones: [
        TarjetaSeccionForm(
          icon: Icons.build_outlined,
          title: 'Información Técnica del Vehículo',
          child: Column(
            children: [
              GrillaResponsiva(hijos: [campoMarca, campoModelo, campoPatente, campoAnio]),
              const SizedBox(height: 18),
              SwitchTarjeta(
                label: 'Disponible para asignación',
                value: _disponible,
                onChanged: (v) => setState(() => _disponible = v),
              ),
            ],
          ),
        ),
        TarjetaSeccionForm(
          icon: Icons.folder_open_outlined,
          title: 'Gestión de Documentación',
          subtitle: 'Opcional: solo si quieres reemplazar alguno de los documentos actuales.',
          child: GrillaResponsiva(
            columnas: 4,
            anchoMinimo: 900,
            espacioH: 14,
            espacioV: 14,
            hijos: [
              DocumentoReemplazoCard(
                title: 'Revisión Técnica',
                cargado: widget.camion.urlRevisionTecnica != null,
                onFileSelected: (f) => setState(() => _revisionFile = f),
              ),
              DocumentoReemplazoCard(
                title: 'Permiso de Circulación',
                cargado: widget.camion.urlPermisoCirculacion != null,
                onFileSelected: (f) => setState(() => _permisoFile = f),
              ),
              DocumentoReemplazoCard(
                title: 'Seguro SOAP',
                cargado: widget.camion.urlSeguroSoap != null,
                onFileSelected: (f) => setState(() => _soapFile = f),
              ),
              DocumentoReemplazoCard(
                title: 'Padrón',
                cargado: widget.camion.urlPadron != null,
                onFileSelected: (f) => setState(() => _padronFile = f),
              ),
            ],
          ),
        ),
      ],
    );
  }
}