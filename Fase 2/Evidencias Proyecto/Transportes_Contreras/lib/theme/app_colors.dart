import 'package:flutter/material.dart';
 
/// Paleta de colores del panel de administración de Transportes Contreras.
/// Centralizada aquí para reutilizarla en los formularios de trabajadores,
/// clientes y camiones.
class AppColors {
  AppColors._();
 
  static const Color background = Color(0xFFF3F4F6);
  static const Color surface = Colors.white;
  static const Color surfaceMuted = Color(0xFFF9FAFB);
 
  static const Color primary = Color(0xFFF97316); // naranja Transportes Contreras
  static const Color primaryDark = Color(0xFFEA580C);
 
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);
 
  static const Color border = Color(0xFFE5E7EB);
 
  static const Color success = Color(0xFF16A34A);
  static const Color successBg = Color(0xFFECFDF5);
  static const Color warning = Color(0xFFD97706);
  static const Color warningBg = Color(0xFFFFFBEB);
  static const Color infoBg = Color(0xFFEFF6FF);
  static const Color infoBorder = Color(0xFFBFDBFE);

  // Formularios de CREAR (verde azulado): distinguen el alta de la edición (naranja).
  // Para cambiar el color de todas las pantallas de crear, edita solo estos valores.
  static const Color crear = Color(0xFF0D9488); // acentos: barras, borde de foco
  static const Color crearDark = Color(0xFF0F766E); // botón de guardar (mejor contraste)
  static const Color crearBanner = Color(0xFF0B5C57); // inicio del degradado del banner
  static const Color crearBg = Color(0xFFF0FDFA); // fondo del aviso
  static const Color crearBorder = Color(0xFF99F6E4); // borde del aviso
}

/// Modo visual de un formulario: [editar] usa el naranja de la marca y
/// [crear] el verde azulado de [AppColors.crear].
enum FormTema {
  editar,
  crear;

  Color get acento => this == FormTema.crear ? AppColors.crear : AppColors.primary;
  Color get acentoOscuro => this == FormTema.crear ? AppColors.crearDark : AppColors.primary;
  Color get avisoFondo => this == FormTema.crear ? AppColors.crearBg : AppColors.infoBg;
  Color get avisoBorde => this == FormTema.crear ? AppColors.crearBorder : AppColors.infoBorder;
  Color get avisoIcono => this == FormTema.crear ? AppColors.crearDark : const Color(0xFF1D4ED8);

  /// Color de acento del formulario que contiene a [context] (naranja si no hay).
  static Color acentoDe(BuildContext context) => FormTemaScope.of(context).acento;
}

/// Entrega el [FormTema] a las tarjetas y campos de un formulario sin pasarlo
/// de widget en widget. Lo coloca [ModificarFormLayout] / [CrearFormLayout].
class FormTemaScope extends InheritedWidget {
  const FormTemaScope({super.key, required this.tema, required super.child});

  final FormTema tema;

  static FormTema of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FormTemaScope>()?.tema ?? FormTema.editar;

  @override
  bool updateShouldNotify(FormTemaScope old) => old.tema != tema;
}