import 'package:flutter/material.dart';

/// Abre un diálogo con animación de entrada y salida:
///  - Entrada: aparece con fundido, leve subida y escala (0.94 → 1) con curva suave.
///  - Salida: hace el recorrido inverso, un poco más rápido, al cerrar.
/// Se usa igual que `showDialog`.
Future<T?> mostrarDialogoAnimado<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (ctx, _, __) => builder(ctx),
    transitionBuilder: (ctx, animation, _, child) {
      final curva = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curva,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(curva),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(curva),
            child: child,
          ),
        ),
      );
    },
  );
}

/// Hace aparecer a su hijo con fundido y un leve desplazamiento hacia arriba,
/// después de [retardoMs]. Sirve para escalonar las secciones del detalle.
class AparecerAnimado extends StatefulWidget {
  final Widget child;
  final int retardoMs;

  const AparecerAnimado({super.key, required this.child, this.retardoMs = 0});

  @override
  State<AparecerAnimado> createState() => _AparecerAnimadoState();
}

class _AparecerAnimadoState extends State<AparecerAnimado> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 380));
  late final Animation<double> _curva = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.retardoMs), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curva,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero).animate(_curva),
        child: widget.child,
      ),
    );
  }
}