import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../theme/app_colors.dart';
import 'animated_dialog.dart';

/// Resuelve la URL de un archivo guardado en Supabase Storage.
/// Acepta URLs completas (http/https) o rutas dentro de [bucket].
Future<String?> resolverUrlDocumento(String rawPath, String bucket) async {
  final limpia = rawPath.trim();
  if (limpia.isEmpty || limpia.toLowerCase() == 'null') return null;
  if (limpia.startsWith('http://') || limpia.startsWith('https://')) {
    return limpia;
  }

  final storage = Supabase.instance.client.storage;
  try {
    return await storage.from(bucket).createSignedUrl(limpia, 3600);
  } catch (_) {
    return storage.from(bucket).getPublicUrl(limpia);
  }
}

/// Abre el visor de un documento (carnet, licencia, revisión técnica, etc.).
///
/// - [titulo]: nombre del documento.
/// - [subtitulo]: línea de contexto (ej. "Juan Pérez • RUT: 1-9" o "Camión ABCD-12").
/// - [mensajeSinArchivo]: texto que se muestra si el documento no está adjunto.
Future<void> mostrarVisorDocumento(
  BuildContext context, {
  required String titulo,
  required String subtitulo,
  required String mensajeSinArchivo,
  required String? rutaArchivo,
  required String bucket,
  IconData icono = Icons.description_outlined,
}) async {
  final rutaLimpia = (rutaArchivo ?? '').trim();

  if (rutaLimpia.isEmpty || rutaLimpia.toLowerCase() == 'null') {
    await _alerta(
      context,
      icono: Icons.image_not_supported_outlined,
      colorIcono: AppColors.warning,
      titulo: 'Documento no adjuntado',
      mensaje: mensajeSinArchivo,
    );
    return;
  }

  final urlResuelta = await resolverUrlDocumento(rutaLimpia, bucket);
  if (!context.mounted) return;

  if (urlResuelta == null || urlResuelta.isEmpty) {
    await _alerta(
      context,
      icono: Icons.error_outline,
      colorIcono: Colors.red,
      titulo: 'No se pudo obtener el archivo',
      mensaje: 'No fue posible generar el enlace de visualización desde el almacenamiento.',
    );
    return;
  }

  await mostrarDialogoAnimado<void>(
    context: context,
    builder: (ctx) {
      final bool movil = MediaQuery.of(ctx).size.width < 600;
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: Colors.white,
        insetPadding: EdgeInsets.symmetric(horizontal: movil ? 12 : 24, vertical: 24),
        child: Container(
          width: 660,
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.88),
          padding: EdgeInsets.all(movil ? 16 : 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icono, color: AppColors.primary, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titulo,
                          softWrap: true,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitulo,
                          softWrap: true,
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.textSecondary, size: 20),
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Flexible(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(minHeight: 240),
                    color: const Color(0xFF0F172A),
                    child: InteractiveViewer(
                      minScale: 0.8,
                      maxScale: 4.0,
                      child: Image.network(
                        urlResuelta,
                        fit: BoxFit.contain,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return SizedBox(
                            height: 300,
                            child: Center(
                              child: CircularProgressIndicator(
                                value: progress.expectedTotalBytes != null
                                    ? progress.cumulativeBytesLoaded / progress.expectedTotalBytes!
                                    : null,
                                color: Colors.white,
                              ),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) => const SizedBox(
                          height: 240,
                          child: Center(
                            child: Padding(
                              padding: EdgeInsets.all(20),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.broken_image_outlined, color: Colors.white54, size: 42),
                                  SizedBox(height: 10),
                                  Text(
                                    'No se pudo cargar la imagen del documento desde el servidor.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Colors.white70, fontSize: 13),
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
              ),
              const SizedBox(height: 10),
              const Text(
                'Deslice o pellizque para ampliar el documento',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    },
  );
}

Future<void> _alerta(
  BuildContext context, {
  required IconData icono,
  required Color colorIcono,
  required String titulo,
  required String mensaje,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      title: Row(
        children: [
          Icon(icono, color: colorIcono, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              titulo,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
      content: Text(mensaje, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.of(ctx).pop(),
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
          child: const Text('Cerrar', style: TextStyle(color: Colors.white, fontSize: 12)),
        ),
      ],
    ),
  );
}