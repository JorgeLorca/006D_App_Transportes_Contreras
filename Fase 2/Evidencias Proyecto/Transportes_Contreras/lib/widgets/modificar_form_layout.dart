import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/comuna.dart';
import '../models/region.dart';
import '../theme/app_colors.dart';
import 'admin_shell.dart';
import 'document_upload_field.dart';
import 'form_section_card.dart'; // DropdownOption, LabeledDropdownField
import 'page_hero_banner.dart';

/// Esqueleto común de las screens de **modificar** (camión, trabajador,
/// cliente, consignatario...). Cada screen solo aporta sus campos y su lógica;
/// el shell, el scroll, el ancho máximo, el banner, el aviso, el espaciado y el
/// botón de guardar viven aquí.
///
/// Con `tema: FormTema.crear` el mismo layout se ve en verde azulado (ver
/// [CrearFormLayout], que ya viene configurado para formularios de alta).
class ModificarFormLayout extends StatelessWidget {
  const ModificarFormLayout({
    super.key,
    required this.formKey,
    required this.selectedIndex,
    required this.shellTitle,
    required this.bannerIcon,
    required this.bannerTitle,
    required this.bannerSubtitle,
    required this.secciones,
    required this.guardando,
    required this.onGuardar,
    this.bannerWatermarkIcon,
    this.avisoMensaje,
    this.textoGuardar = 'GUARDAR CAMBIOS',
    this.textoGuardando = 'GUARDANDO CAMBIOS...',
    this.maxWidth = 1200,
    this.tema = FormTema.editar,
    this.shellSubtitle,
    this.eyebrow,
    this.eyebrowIcon,
  });

  final GlobalKey<FormState> formKey;
  final int selectedIndex;
  final String shellTitle;

  /// Tema de color: naranja (editar) o verde azulado (crear).
  final FormTema tema;

  /// Opcionales de la cabecera de la app (subtítulo y "eyebrow" sobre el título).
  /// El "eyebrow" se aplica solo si se entrega [eyebrow].
  final String? shellSubtitle;
  final String? eyebrow;
  final IconData? eyebrowIcon;

  final IconData bannerIcon;
  final IconData? bannerWatermarkIcon;
  final String bannerTitle;
  final String bannerSubtitle;

  /// Si es null no se muestra el aviso bajo el banner.
  final String? avisoMensaje;

  /// Normalmente varias [TarjetaSeccionForm].
  final List<Widget> secciones;

  final bool guardando;
  final VoidCallback onGuardar;
  final String textoGuardar;
  final String textoGuardando;

  /// Ancho máximo del contenido (1200 por defecto; formularios cortos, ej. 760).
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final bool pantallaPequena = MediaQuery.of(context).size.width < 750;
    final bool esCrear = tema == FormTema.crear;

    final Widget cuerpo = FormTemaScope(
      tema: tema,
      child: Form(
        key: formKey,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(pantallaPequena ? 16.0 : 24.0),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (esCrear)
                    PageHeroBanner.crear(
                      icon: bannerIcon,
                      watermarkIcon: bannerWatermarkIcon ?? bannerIcon,
                      title: bannerTitle,
                      subtitle: bannerSubtitle,
                    )
                  else
                    PageHeroBanner.naranja(
                      icon: bannerIcon,
                      watermarkIcon: bannerWatermarkIcon ?? bannerIcon,
                      title: bannerTitle,
                      subtitle: bannerSubtitle,
                    ),
                  const SizedBox(height: 18),
                  if (avisoMensaje != null) ...[
                    AvisoEdicion(mensaje: avisoMensaje!, tema: tema),
                    const SizedBox(height: 20),
                  ],
                  for (int i = 0; i < secciones.length; i++) ...[
                    if (i > 0) const SizedBox(height: 20),
                    secciones[i],
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: guardando ? null : onGuardar,
                      icon: guardando
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Icon(esCrear ? Icons.add_circle_outline : Icons.save_outlined, size: 18),
                      label: Text(guardando ? textoGuardando : textoGuardar),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: tema.acentoOscuro,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        textStyle: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (eyebrow == null && shellSubtitle != null) {
      return AdminShell(
        selectedIndex: selectedIndex,
        showBackButton: true,
        title: shellTitle,
        subtitle: shellSubtitle!,
        child: cuerpo,
      );
    }

    if (eyebrow == null) {
      return AdminShell(
        selectedIndex: selectedIndex,
        showBackButton: true,
        title: shellTitle,
        child: cuerpo,
      );
    }

    return AdminShell(
      selectedIndex: selectedIndex,
      showBackButton: true,
      title: shellTitle,
      subtitle: shellSubtitle ?? '',
      eyebrow: eyebrow!,
      eyebrowIcon: eyebrowIcon ?? Icons.local_shipping_outlined,
      child: cuerpo,
    );
  }
}

/// Layout de las screens de **crear** (alta de camión, trabajador, cliente,
/// consignatario...): mismo diseño que modificar pero en verde azulado, para
/// que el administrador sepa de inmediato que está creando un registro nuevo.
class CrearFormLayout extends StatelessWidget {
  const CrearFormLayout({
    super.key,
    required this.formKey,
    required this.selectedIndex,
    required this.shellTitle,
    required this.bannerIcon,
    required this.bannerTitle,
    required this.bannerSubtitle,
    required this.secciones,
    required this.guardando,
    required this.onGuardar,
    this.bannerWatermarkIcon,
    this.avisoMensaje,
    this.textoGuardar = 'GUARDAR',
    this.textoGuardando = 'GUARDANDO...',
    this.maxWidth = 1200,
    this.shellSubtitle,
    this.eyebrow,
    this.eyebrowIcon,
  });

  final GlobalKey<FormState> formKey;
  final int selectedIndex;
  final String shellTitle;
  final String? shellSubtitle;
  final String? eyebrow;
  final IconData? eyebrowIcon;
  final IconData bannerIcon;
  final IconData? bannerWatermarkIcon;
  final String bannerTitle;
  final String bannerSubtitle;
  final String? avisoMensaje;
  final List<Widget> secciones;
  final bool guardando;
  final VoidCallback onGuardar;
  final String textoGuardar;
  final String textoGuardando;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return ModificarFormLayout(
      tema: FormTema.crear,
      formKey: formKey,
      selectedIndex: selectedIndex,
      shellTitle: shellTitle,
      shellSubtitle: shellSubtitle,
      eyebrow: eyebrow,
      eyebrowIcon: eyebrowIcon,
      bannerIcon: bannerIcon,
      bannerWatermarkIcon: bannerWatermarkIcon,
      bannerTitle: bannerTitle,
      bannerSubtitle: bannerSubtitle,
      avisoMensaje: avisoMensaje,
      secciones: secciones,
      guardando: guardando,
      onGuardar: onGuardar,
      textoGuardar: textoGuardar,
      textoGuardando: textoGuardando,
      maxWidth: maxWidth,
    );
  }
}

/// Aviso bajo el banner: "EDICIÓN DE REGISTRO" (azul) o "NUEVO REGISTRO" (teal).
class AvisoEdicion extends StatelessWidget {
  const AvisoEdicion({super.key, required this.mensaje, this.tema = FormTema.editar});

  final String mensaje;
  final FormTema tema;

  @override
  Widget build(BuildContext context) {
    final bool esCrear = tema == FormTema.crear;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: tema.avisoFondo,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tema.avisoBorde),
      ),
      child: Row(
        children: [
          Icon(esCrear ? Icons.add_circle_outline : Icons.edit_outlined, color: tema.avisoIcono, size: 20),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  esCrear ? 'NUEVO REGISTRO' : 'EDICIÓN DE REGISTRO',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 11.5,
                    letterSpacing: 0.3,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  mensaje,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta de sección con barra de acento a la izquierda (naranja al editar,
/// verde azulado al crear: toma el color del [FormTemaScope]).
///
/// Es el antiguo `_TarjetaAcentoNaranja`. Si `FormSectionCard` ya hace lo
/// mismo, unifícalas en una sola y borra la que sobre.
class TarjetaSeccionForm extends StatelessWidget {
  const TarjetaSeccionForm({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const estiloTitulo = TextStyle(
      fontWeight: FontWeight.w700,
      fontSize: 15,
      color: AppColors.textPrimary,
    );
    const estiloSubtitulo = TextStyle(
      fontSize: 12,
      fontStyle: FontStyle.italic,
      color: AppColors.textSecondary,
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            decoration: const BoxDecoration(
              color: Color(0xFFFAFBFD),
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 22,
                  decoration: BoxDecoration(
                    color: FormTema.acentoDe(context),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
                Icon(icon, size: 19, color: AppColors.textPrimary),
                const SizedBox(width: 10),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final enLinea = subtitle != null && c.maxWidth > 620;
                      if (enLinea) {
                        return Row(
                          children: [
                            Text(title, style: estiloTitulo),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(subtitle!, style: estiloSubtitulo),
                            ),
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: estiloTitulo),
                          if (subtitle != null) ...[
                            const SizedBox(height: 3),
                            Text(subtitle!, style: estiloSubtitulo),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.all(20), child: child),
        ],
      ),
    );
  }
}

/// Reparte [hijos] en N columnas cuando hay ancho y en 1 columna cuando no.
/// Reemplaza los `LayoutBuilder` + `Row`/`Column` repetidos en cada screen.
///
/// - Campos de texto: `GrillaResponsiva(hijos: [...])` (2 col, corte 650).
/// - Documentos: `GrillaResponsiva(columnas: 4, anchoMinimo: 900, espacioH: 14, espacioV: 14, ...)`.
class GrillaResponsiva extends StatelessWidget {
  const GrillaResponsiva({
    super.key,
    required this.hijos,
    this.columnas = 2,
    this.anchoMinimo = 650,
    this.espacioH = 20,
    this.espacioV = 16,
  });

  final List<Widget> hijos;
  final int columnas;
  final double anchoMinimo;
  final double espacioH;
  final double espacioV;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final int cols = constraints.maxWidth > anchoMinimo ? columnas : 1;
        final filas = <Widget>[];

        for (int i = 0; i < hijos.length; i += cols) {
          final fila = hijos.sublist(i, math.min(i + cols, hijos.length));
          if (i > 0) filas.add(SizedBox(height: espacioV));
          filas.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int j = 0; j < cols; j++) ...[
                  if (j > 0) SizedBox(width: espacioH),
                  Expanded(child: j < fila.length ? fila[j] : const SizedBox.shrink()),
                ],
              ],
            ),
          );
        }
        return Column(children: filas);
      },
    );
  }
}

/// Fila con switch (ej. "Disponible para asignación").
class SwitchTarjeta extends StatelessWidget {
  const SwitchTarjeta({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.icon = Icons.check_circle,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: value ? AppColors.success : AppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Switch(
            value: value,
            activeTrackColor: AppColors.success,
            thumbColor: WidgetStateProperty.all(Colors.white),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

/// Tarjeta de un documento existente con opción de reemplazarlo
/// (revisión técnica, SOAP, cédula, licencia...).
class DocumentoReemplazoCard extends StatelessWidget {
  const DocumentoReemplazoCard({
    super.key,
    required this.title,
    required this.cargado,
    required this.onFileSelected,
  });

  final String title;
  final bool cargado;
  final ValueChanged<XFile> onFileSelected;

  @override
  Widget build(BuildContext context) {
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
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                cargado ? Icons.check_circle : Icons.block_outlined,
                size: 14,
                color: cargado ? AppColors.success : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  cargado ? 'Documento ya cargado' : 'Sin documento cargado',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          DocumentUploadField(
            label: 'Reemplazar documento',
            onFileSelected: onFileSelected,
          ),
        ],
      ),
    );
  }
}

/// Dos columnas en pantallas anchas y apiladas en pantallas angostas.
/// Por defecto 3:2; con [anchoDerechaFijo] la derecha tiene ancho fijo.
class ColumnasFlex extends StatelessWidget {
  const ColumnasFlex({
    super.key,
    required this.izquierda,
    required this.derecha,
    this.flexIzquierda = 3,
    this.flexDerecha = 2,
    this.anchoDerechaFijo,
    this.espacio = 20,
    this.anchoMinimo = 860,
  });

  final Widget izquierda;
  final Widget derecha;
  final int flexIzquierda;
  final int flexDerecha;
  final double? anchoDerechaFijo;
  final double espacio;
  final double anchoMinimo;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth > anchoMinimo) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: flexIzquierda, child: izquierda),
              SizedBox(width: espacio),
              if (anchoDerechaFijo != null)
                SizedBox(width: anchoDerechaFijo, child: derecha)
              else
                Expanded(flex: flexDerecha, child: derecha),
            ],
          );
        }
        return Column(children: [izquierda, SizedBox(height: espacio), derecha]);
      },
    );
  }
}

/// Región + Comuna encadenadas (cliente, consignatario...). Si falla la carga
/// de regiones muestra el error con botón REINTENTAR.
class UbicacionRegionComuna extends StatelessWidget {
  const UbicacionRegionComuna({
    super.key,
    required this.regiones,
    required this.comunas,
    required this.regionId,
    required this.comunaId,
    required this.cargandoRegiones,
    required this.cargandoComunas,
    required this.errorRegiones,
    required this.onReintentar,
    required this.onRegionChanged,
    required this.onComunaChanged,
  });

  final List<Region> regiones;
  final List<Comuna> comunas;
  final String? regionId;
  final String? comunaId;
  final bool cargandoRegiones;
  final bool cargandoComunas;
  final String? errorRegiones;
  final VoidCallback onReintentar;
  final ValueChanged<String?> onRegionChanged;
  final ValueChanged<String?> onComunaChanged;

  @override
  Widget build(BuildContext context) {
    if (errorRegiones != null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(errorRegiones!, style: TextStyle(color: Colors.red.shade700, fontSize: 13)),
            ),
            TextButton(
              onPressed: cargandoRegiones ? null : onReintentar,
              child: const Text('REINTENTAR'),
            ),
          ],
        ),
      );
    }

    return GrillaResponsiva(
      anchoMinimo: 550,
      espacioH: 16,
      hijos: [
        LabeledDropdownField(
          label: 'Región',
          value: regionId,
          items: regiones.map((r) => DropdownOption(r.id, r.nombre)).toList(),
          icon: Icons.public_outlined,
          hint: 'Selecciona región',
          loading: cargandoRegiones,
          onChanged: onRegionChanged,
          validator: (v) => v == null ? 'Selecciona una región' : null,
        ),
        LabeledDropdownField(
          label: 'Comuna',
          value: comunaId,
          items: comunas.map((c) => DropdownOption(c.id, c.nombre)).toList(),
          icon: Icons.location_on_outlined,
          hint: regionId == null ? 'Primero elige región' : 'Selecciona comuna',
          enabled: regionId != null,
          loading: cargandoComunas,
          onChanged: onComunaChanged,
          validator: (v) => v == null ? 'Selecciona una comuna' : null,
        ),
      ],
    );
  }
}

/// Recuadro informativo gris (notas al pie de un formulario).
class NotaInformativa extends StatelessWidget {
  const NotaInformativa({
    super.key,
    required this.texto,
    this.icon = Icons.info_outline,
    this.cursiva = false,
  });

  final String texto;
  final IconData icon;
  final bool cursiva;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              texto,
              style: TextStyle(
                fontSize: 12.5,
                fontStyle: cursiva ? FontStyle.italic : FontStyle.normal,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}