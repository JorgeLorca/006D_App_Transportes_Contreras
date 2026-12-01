import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Alertas tipo toast reutilizables para todos los formularios.
///
/// Uso:
/// ```dart
/// AppAlert.exito(
///   context,
///   titulo: 'Camión registrado exitosamente',
///   mensaje: 'El nuevo camión fue agregado al inventario.',
/// );
/// ```
class AppAlert {
  AppAlert._();

  static OverlayEntry? _entryActual;

  /// Alerta de operación exitosa (siempre verde).
  static void exito(
    BuildContext context, {
    required String titulo,
    String? mensaje,
    Duration duracion = const Duration(seconds: 5),
  }) {
    _mostrar(
      context,
      titulo: titulo,
      mensaje: mensaje,
      duracion: duracion,
    );
  }

  /// Alerta de algo que se eliminó o rechazó correctamente.
  /// Igual que [exito] pero con una papelera en lugar del check, para que
  /// se entienda de un vistazo que se trata de un borrado.
  ///
  /// ```dart
  /// AppAlert.eliminado(
  ///   context,
  ///   titulo: 'Camión eliminado',
  ///   mensaje: 'El camión fue eliminado correctamente.',
  /// );
  /// ```
  static void eliminado(
    BuildContext context, {
    required String titulo,
    String? mensaje,
    Duration duracion = const Duration(seconds: 5),
  }) {
    _mostrar(
      context,
      titulo: titulo,
      mensaje: mensaje,
      duracion: duracion,
      icono: Icons.delete_rounded,
    );
  }

  /// Diálogo de advertencia: lista los campos obligatorios que faltan.
  ///
  /// ```dart
  /// AppAlert.faltanDatos(context, campos: ['Patente del camión']);
  /// ```
  static Future<void> faltanDatos(
    BuildContext context, {
    required List<String> campos,
  }) {
    return _mostrarDialogo(
      context,
      _DialogoAlerta(
        icono: Icons.warning_rounded,
        colorIcono: AppColors.primary,
        colorFondoIcono: const Color(0xFFFFEDD5),
        titulo: 'Faltan datos obligatorios',
        mensaje: 'Por favor completa los siguientes campos:',
        campos: campos,
        textoBoton: 'Entendido',
      ),
    );
  }

  /// Diálogo de error: una operación no se pudo completar
  /// (por ejemplo, un registro duplicado).
  ///
  /// ```dart
  /// AppAlert.error(
  ///   context,
  ///   titulo: 'No se pudo registrar el camión',
  ///   mensaje: 'La patente ABCD-12 ya existe en el sistema.',
  /// );
  /// ```
  static Future<void> error(
    BuildContext context, {
    required String titulo,
    required String mensaje,
    String textoBoton = 'Aceptar',
  }) {
    return _mostrarDialogo(
      context,
      _DialogoAlerta(
        icono: Icons.priority_high_rounded,
        colorIcono: const Color(0xFFDC2626),
        colorFondoIcono: const Color(0xFFFEE2E2),
        titulo: titulo,
        mensaje: mensaje,
        textoBoton: textoBoton,
      ),
    );
  }

  /// Indica si el texto de un error corresponde a un registro duplicado
  /// (violación de unicidad en la base de datos o en Auth).
  static bool esErrorDuplicado(String detalle) {
    final t = detalle.toLowerCase();
    const claves = [
      'duplic',
      'already',
      'ya existe',
      'ya está',
      'ya esta',
      'ya registrad',
      'unique',
      '23505',
      'email_exists',
    ];
    return claves.any((c) => t.contains(c));
  }

  /// Muestra un diálogo con animación "pop": aparece escalando con un
  /// pequeño rebote y se cierra con un fundido más rápido.
  static Future<void> _mostrarDialogo(BuildContext context, Widget dialogo) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Cerrar',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (context, animation, secondaryAnimation) => dialogo,
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final escala = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );
        final opacidad = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOut,
        );
        return FadeTransition(
          opacity: opacidad,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.85, end: 1.0).animate(escala),
            child: child,
          ),
        );
      },
    );
  }

  static void _mostrar(
    BuildContext context, {
    required String titulo,
    String? mensaje,
    required Duration duracion,
    IconData? icono,
  }) {
    final overlay = Overlay.of(context, rootOverlay: true);

    // Solo una alerta a la vez: si hay una abierta, se reemplaza.
    _cerrarActual();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _AlertToast(
        titulo: titulo,
        mensaje: mensaje,
        duracion: duracion,
        icono: icono,
        onCerrado: () {
          if (entry.mounted) entry.remove();
          if (_entryActual == entry) _entryActual = null;
        },
      ),
    );

    _entryActual = entry;
    overlay.insert(entry);
  }

  static void _cerrarActual() {
    final actual = _entryActual;
    if (actual != null && actual.mounted) actual.remove();
    _entryActual = null;
  }
}

class _AlertToast extends StatefulWidget {
  const _AlertToast({
    required this.titulo,
    required this.duracion,
    required this.onCerrado,
    this.mensaje,
    this.icono,
  });

  final String titulo;
  final String? mensaje;
  final Duration duracion;
  final VoidCallback onCerrado;

  /// Si viene, se dibuja este icono verde y sin círculo (p. ej. la papelera).
  /// Si es null se usa el check blanco dentro de un círculo verde.
  final IconData? icono;

  @override
  State<_AlertToast> createState() => _AlertToastState();
}

class _AlertToastState extends State<_AlertToast> with TickerProviderStateMixin {
  static const _fondo = Color(0xFFEEF9F1);
  static const _borde = Color(0xFFCDE8D5);
  static const _textoSecundario = Color(0xFF4B5563);
  static const _iconoCerrar = Color(0xFF6B7280);

  late final AnimationController _entrada = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  );

  late final AnimationController _progreso = AnimationController(
    vsync: this,
    duration: widget.duracion,
  );

  bool _cerrando = false;

  @override
  void initState() {
    super.initState();
    _entrada.forward();
    _progreso.forward();
    _progreso.addStatusListener((status) {
      if (status == AnimationStatus.completed) _cerrar();
    });
  }

  @override
  void dispose() {
    _entrada.dispose();
    _progreso.dispose();
    super.dispose();
  }

  Future<void> _cerrar() async {
    if (_cerrando) return;
    _cerrando = true;
    _progreso.stop();
    await _entrada.reverse();
    if (!mounted) return;
    widget.onCerrado();
  }

  // Al pasar el mouse por encima (web) se pausa el contador.
  void _pausar() {
    if (!_cerrando) _progreso.stop();
  }

  void _reanudar() {
    if (!_cerrando) _progreso.forward();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final ancho = (media.size.width - 40).clamp(280.0, 420.0);

    return Positioned(
      top: media.padding.top + 20,
      right: 20,
      child: Material(
        color: Colors.transparent,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1.1, 0),
            end: Offset.zero,
          ).animate(
            CurvedAnimation(
              parent: _entrada,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            ),
          ),
          child: FadeTransition(
            opacity: _entrada,
            child: MouseRegion(
              onEnter: (_) => _pausar(),
              onExit: (_) => _reanudar(),
              child: Container(
                width: ancho,
                decoration: BoxDecoration(
                  color: _fondo,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _borde),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x26000000),
                      blurRadius: 18,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Barra lateral verde
                        Container(width: 6, color: AppColors.success),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 16, 8, 14),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    if (widget.icono != null)
                                      SizedBox(
                                        width: 40,
                                        height: 40,
                                        child: Icon(
                                          widget.icono,
                                          color: AppColors.success,
                                          size: 38,
                                        ),
                                      )
                                    else
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: const BoxDecoration(
                                          color: AppColors.success,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.check_rounded,
                                          color: Colors.white,
                                          size: 24,
                                        ),
                                      ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            widget.titulo,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          if (widget.mensaje != null) ...[
                                            const SizedBox(height: 3),
                                            Text(
                                              widget.mensaje!,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                color: _textoSecundario,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: _cerrar,
                                      tooltip: 'Cerrar',
                                      splashRadius: 18,
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 22,
                                        color: _iconoCerrar,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Línea de progreso que va bajando
                              AnimatedBuilder(
                                animation: _progreso,
                                builder: (context, child) => Align(
                                  alignment: Alignment.centerLeft,
                                  child: FractionallySizedBox(
                                    widthFactor: 1 - _progreso.value,
                                    child: Container(
                                      height: 3,
                                      color: AppColors.success,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Diálogo modal reutilizable para advertencias y errores.
class _DialogoAlerta extends StatelessWidget {
  const _DialogoAlerta({
    required this.icono,
    required this.colorIcono,
    required this.colorFondoIcono,
    required this.titulo,
    required this.mensaje,
    required this.textoBoton,
    this.campos = const [],
  });

  final IconData icono;
  final Color colorIcono;
  final Color colorFondoIcono;
  final String titulo;
  final String mensaje;
  final String textoBoton;
  final List<String> campos;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 700),
                    curve: const Interval(0.25, 1.0, curve: Curves.elasticOut),
                    builder: (_, valor, hijo) => Transform.scale(scale: valor, child: hijo),
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: colorFondoIcono,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icono, color: colorIcono, size: 40),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    titulo,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    mensaje,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (campos.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 200),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final campo in campos)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        color: AppColors.primary,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Flexible(
                                      child: Text(
                                        campo,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Divider(height: 1, color: AppColors.border),
                  ],
                  const SizedBox(height: 22),
                  SizedBox(
                    width: 220,
                    height: 46,
                    child: ElevatedButton(
                      autofocus: true,
                      onPressed: () => Navigator.of(context).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        textoBoton,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                tooltip: 'Cerrar',
                splashRadius: 18,
                icon: const Icon(
                  Icons.close_rounded,
                  size: 22,
                  color: Color(0xFF6B7280),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}