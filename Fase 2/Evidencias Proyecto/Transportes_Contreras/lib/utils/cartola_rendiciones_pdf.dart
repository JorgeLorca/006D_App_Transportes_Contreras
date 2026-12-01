import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/material.dart' show Color;
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/planilla_mensual.dart';

/// Un ciclo (del 21 al 20) de un conductor con sus viajes, para la cartola anual.
class CicloRendicionPdf {
  const CicloRendicionPdf({
    required this.numero,
    required this.desde,
    required this.hasta,
    required this.viajes,
  });

  final int numero;
  final DateTime desde;
  final DateTime hasta;
  final List<ViajePlanilla> viajes;
}

/// Genera la cartola de rendiciones de un conductor para un ciclo y la descarga.
///
/// [colorMarca] ya no se usa (la paleta sale del logo); se mantiene opcional
/// para no romper las llamadas que ya existen.
Future<void> descargarCartolaRendicion({
  required int numero,
  required String conductorNombre,
  required String conductorRut,
  required DateTime desde,
  required DateTime hasta,
  required DateTime emision,
  required List<ViajePlanilla> viajes,
  Color? colorMarca,
}) async {
  final bytes = await generarCartolaRendicionPdf(
    numero: numero,
    conductorNombre: conductorNombre,
    conductorRut: conductorRut,
    desde: desde,
    hasta: hasta,
    emision: emision,
    viajes: viajes,
  );
  await Printing.sharePdf(
    bytes: bytes,
    filename: 'cartola_rendicion_n${numero}_${_rutArchivo(conductorRut)}_${_iso(hasta)}.pdf',
  );
}

/// Genera la cartola anual de un conductor (todos los ciclos de [ciclos]).
Future<void> descargarCartolaAnualRendicion({
  required int anio,
  required String conductorNombre,
  required String conductorRut,
  required DateTime desde,
  required DateTime hasta,
  required DateTime emision,
  required List<CicloRendicionPdf> ciclos,
  Color? colorMarca,
}) async {
  final bytes = await generarCartolaAnualRendicionPdf(
    anio: anio,
    conductorNombre: conductorNombre,
    conductorRut: conductorRut,
    desde: desde,
    hasta: hasta,
    emision: emision,
    ciclos: ciclos,
  );
  await Printing.sharePdf(
    bytes: bytes,
    filename: 'cartola_rendicion_anual_${_rutArchivo(conductorRut)}_$anio.pdf',
  );
}

Future<Uint8List> generarCartolaRendicionPdf({
  required int numero,
  required String conductorNombre,
  required String conductorRut,
  required DateTime desde,
  required DateTime hasta,
  required DateTime emision,
  required List<ViajePlanilla> viajes,
  Color? colorMarca,
}) {
  return _generarPdf(
    titulo: 'Cartola de rendición N° $numero',
    subtitulo: 'Cartola de Rendición',
    etiquetaCaja: 'Cartola N°',
    valorCaja: '$numero',
    conductorNombre: conductorNombre,
    conductorRut: conductorRut,
    desde: desde,
    hasta: hasta,
    emision: emision,
    viajes: viajes,
  );
}

Future<Uint8List> generarCartolaAnualRendicionPdf({
  required int anio,
  required String conductorNombre,
  required String conductorRut,
  required DateTime desde,
  required DateTime hasta,
  required DateTime emision,
  required List<CicloRendicionPdf> ciclos,
  Color? colorMarca,
}) {
  return _generarPdf(
    titulo: 'Cartola anual de rendiciones $anio',
    subtitulo: 'Cartola Anual de Rendiciones',
    etiquetaCaja: 'Año',
    valorCaja: '$anio',
    conductorNombre: conductorNombre,
    conductorRut: conductorRut,
    desde: desde,
    hasta: hasta,
    emision: emision,
    viajes: [for (final c in ciclos) ...c.viajes],
    porCiclo: ciclos,
  );
}

// ------------------------------------------------------------------ marca

/// Ruta del logo. Debe estar declarado en `assets:` del pubspec.yaml.
const _rutaLogo = 'assets/images/logo_transportes_contreras.png';

// Paleta tomada del logo y del diseño de la cartola.
final _navy = PdfColor.fromInt(0xFF0B2143);
final _naranja = PdfColor.fromInt(0xFFE86F1C);
final _texto = PdfColor.fromInt(0xFF111827);
final _gris = PdfColor.fromInt(0xFF6B7280);
final _lineaSuave = PdfColor.fromInt(0xFFD9DEE7);
final _lineaFuerte = PdfColor.fromInt(0xFFC4CAD4);
final _fondoSuave = PdfColor.fromInt(0xFFF3F5F7);
final _cabeceraGris = PdfColor.fromInt(0xFFE5E8EE);
final _zebraGris = PdfColor.fromInt(0xFFF5F7FA);
final _cabeceraNaranja = PdfColor.fromInt(0xFFFBE3D3);
final _zebraNaranja = PdfColor.fromInt(0xFFFEF3EC);
final _lineaNaranja = PdfColor.fromInt(0xFFF3CDB4);

pw.MemoryImage? _logoEnCache;

/// Carga el logo una sola vez. Si el asset no está, devuelve null y el PDF se
/// genera igual, con el nombre de la empresa en texto.
Future<pw.MemoryImage?> _cargarLogo() async {
  if (_logoEnCache != null) return _logoEnCache;
  try {
    final datos = await rootBundle.load(_rutaLogo);
    _logoEnCache = pw.MemoryImage(
      datos.buffer.asUint8List(datos.offsetInBytes, datos.lengthInBytes),
    );
  } catch (e) {
    debugPrint('No se pudo cargar el logo del PDF ($_rutaLogo): $e');
  }
  return _logoEnCache;
}

// ------------------------------------------------------------------ iconos

const _navyHex = '#0B2143';

String _svg(String cuerpo) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">$cuerpo</svg>';

final _svgCalendario = _svg('''
<rect x="3.5" y="5" width="17" height="15.5" rx="3" fill="none" stroke="$_navyHex" stroke-width="1.8"/>
<path d="M3.5 10.5H20.5M8 3V7M16 3V7" fill="none" stroke="$_navyHex" stroke-width="1.8" stroke-linecap="round"/>
<circle cx="8.5" cy="14.5" r="1" fill="$_navyHex"/>
<circle cx="12" cy="14.5" r="1" fill="$_navyHex"/>
<circle cx="15.5" cy="14.5" r="1" fill="$_navyHex"/>
<circle cx="8.5" cy="17.5" r="1" fill="$_navyHex"/>
<circle cx="12" cy="17.5" r="1" fill="$_navyHex"/>
''');

final _svgDocumento = _svg('''
<rect x="5" y="3" width="14" height="18" rx="2.5" fill="none" stroke="$_navyHex" stroke-width="1.8"/>
<path d="M8.5 8.5H15.5M8.5 12H15.5M8.5 15.5H12.5" fill="none" stroke="$_navyHex" stroke-width="1.8" stroke-linecap="round"/>
''');

final _svgPersona = _svg('''
<circle cx="12" cy="8" r="4" fill="none" stroke="$_navyHex" stroke-width="1.8"/>
<path d="M4.5 20.5C4.5 16.5 8 14.5 12 14.5C16 14.5 19.5 16.5 19.5 20.5" fill="none" stroke="$_navyHex" stroke-width="1.8" stroke-linecap="round"/>
''');

final _svgCredencial = _svg('''
<rect x="3" y="5" width="18" height="14" rx="2.5" fill="none" stroke="$_navyHex" stroke-width="1.8"/>
<circle cx="9" cy="11" r="2" fill="none" stroke="$_navyHex" stroke-width="1.8"/>
<path d="M5.8 16C6.3 14.6 7.4 14 9 14C10.6 14 11.7 14.6 12.2 16M14.5 10H18M14.5 13.5H18" fill="none" stroke="$_navyHex" stroke-width="1.8" stroke-linecap="round"/>
''');

final _svgCaja = _svg('''
<path d="M12 3L20.5 7.5V16.5L12 21L3.5 16.5V7.5Z" fill="none" stroke="$_navyHex" stroke-width="1.8" stroke-linejoin="round"/>
<path d="M3.5 7.5L12 12L20.5 7.5M12 12V21" fill="none" stroke="$_navyHex" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"/>
''');

final _svgCirculo = _svg('''
<circle cx="12" cy="12" r="10" fill="none" stroke="$_navyHex" stroke-width="1.8"/>
''');

/// Esquina decorativa (naranja y azul) abajo a la derecha de cada página.
const _svgEsquina = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">
<path d="M28 100L40 100L100 40L100 28Z" fill="#E86F1C"/>
<path d="M50 100L100 100L100 50Z" fill="#0B2143"/>
</svg>
''';

// --------------------------------------------------------------------- PDF

Future<Uint8List> _generarPdf({
  required String titulo,
  required String subtitulo,
  required String etiquetaCaja,
  required String valorCaja,
  required String conductorNombre,
  required String conductorRut,
  required DateTime desde,
  required DateTime hasta,
  required DateTime emision,
  required List<ViajePlanilla> viajes,
  List<CicloRendicionPdf>? porCiclo,
}) async {
  final logo = await _cargarLogo();

  // Cronológico, como una cartola bancaria.
  final filas = [...viajes]..sort((a, b) {
      final c = a.fecha.compareTo(b.fecha);
      return c != 0 ? c : a.numeroGuia.compareTo(b.numeroGuia);
    });
  final tot = _Totales.de(filas);

  // ------------------------------------------------------------ componentes

  pw.Widget icono(String svg, {double tamano = 24}) => pw.SvgImage(svg: svg, width: tamano, height: tamano);

  pw.Widget separadorVertical({double alto = 34, double margen = 10}) => pw.Container(
        width: 0.8,
        height: alto,
        color: _lineaFuerte,
        margin: pw.EdgeInsets.symmetric(horizontal: margen),
      );

  pw.Widget cajaCodigo() {
    return pw.Container(
      width: 88,
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: pw.BoxDecoration(
        color: _cabeceraGris,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        children: [
          pw.Text(etiquetaCaja, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: _navy)),
          pw.SizedBox(height: 4),
          pw.Text(valorCaja, style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: _navy)),
        ],
      ),
    );
  }

  pw.Widget encabezado() {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        if (logo != null)
          pw.Image(logo, width: 150)
        else
          pw.Text(
            'TRANSPORTES\nCONTRERAS',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: _navy),
          ),
        pw.Container(
          width: 1,
          height: 54,
          color: _lineaFuerte,
          margin: const pw.EdgeInsets.symmetric(horizontal: 16),
        ),
        pw.Expanded(
          child: pw.Text(
            subtitulo,
            style: pw.TextStyle(fontSize: 21, fontWeight: pw.FontWeight.bold, color: _navy),
          ),
        ),
        pw.SizedBox(width: 12),
        cajaCodigo(),
      ],
    );
  }

  pw.Widget dato(String svg, String etiqueta, String valor, {int flex = 1}) {
    return pw.Expanded(
      flex: flex,
      child: pw.Row(
        children: [
          icono(svg, tamano: 22),
          pw.SizedBox(width: 8),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(etiqueta, style: pw.TextStyle(fontSize: 8.5, color: _gris)),
                pw.SizedBox(height: 2),
                pw.Text(valor, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _navy)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget barraDatos() {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: pw.BoxDecoration(
        color: _fondoSuave,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Row(
        children: [
          dato(_svgPersona, 'Conductor', conductorNombre, flex: 5),
          separadorVertical(),
          dato(_svgCredencial, 'RUT', conductorRut, flex: 3),
          separadorVertical(),
          dato(_svgCalendario, 'Desde', _dmy(desde), flex: 3),
          separadorVertical(),
          dato(_svgCalendario, 'Hasta', _dmy(hasta), flex: 3),
          separadorVertical(),
          dato(_svgCalendario, 'Fecha de Emisión', _dmy(emision), flex: 4),
          separadorVertical(),
          dato(_svgDocumento, 'Viajes', '${filas.length}', flex: 2),
        ],
      ),
    );
  }

  /// Barra de color redondeada que abre cada sección.
  pw.Widget barraSeccion(String texto, PdfColor color) {
    return pw.Row(
      children: [
        pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: pw.BoxDecoration(
              color: color,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(7)),
            ),
            child: pw.Text(
              texto,
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
            ),
          ),
        ),
      ],
    );
  }

  pw.Widget celda(
    String valor, {
    required int columna,
    required int total,
    required PdfColor linea,
    bool izquierda = false,
    bool cabecera = false,
  }) {
    final lado = pw.BorderSide(color: linea, width: 0.6);
    final esUltima = columna == total - 1;
    final pw.Border? borde = cabecera
        ? (esUltima ? null : pw.Border(right: lado))
        : (esUltima ? pw.Border(bottom: lado) : pw.Border(bottom: lado, right: lado));

    return pw.Container(
      padding: pw.EdgeInsets.symmetric(horizontal: 3, vertical: cabecera ? 7 : 5),
      alignment: izquierda ? pw.Alignment.centerLeft : pw.Alignment.center,
      decoration: pw.BoxDecoration(border: borde),
      child: pw.Text(
        valor,
        textAlign: izquierda ? pw.TextAlign.left : pw.TextAlign.center,
        style: pw.TextStyle(
          fontSize: cabecera ? 7 : 8,
          fontWeight: cabecera ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: cabecera ? _navy : _texto,
        ),
      ),
    );
  }

  /// Tabla con cabecera redondeada, filas alternadas y líneas suaves.
  /// Es una `pw.Table` directa para que pueda continuar en otra página y la
  /// cabecera se repita. [izquierda] son las columnas alineadas a la izquierda.
  pw.Widget tabla({
    required List<String> cabeceras,
    required List<List<String>> datos,
    required Map<int, pw.TableColumnWidth> anchos,
    required Set<int> izquierda,
    required String textoVacio,
    required PdfColor colorCabecera,
    required PdfColor colorZebra,
    required PdfColor colorLinea,
  }) {
    final n = cabeceras.length;

    return pw.Table(
      columnWidths: anchos,
      // Las celdas se estiran al alto de la fila: así los bordes quedan
      // alineados aunque una celda tenga texto en varias líneas.
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.full,
      children: [
        pw.TableRow(
          repeat: true, // la cabecera se repite en cada página
          decoration: pw.BoxDecoration(
            color: colorCabecera,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
          ),
          children: [
            for (var c = 0; c < n; c++)
              celda(cabeceras[c],
                  columna: c, total: n, linea: colorLinea, cabecera: true, izquierda: izquierda.contains(c)),
          ],
        ),
        if (datos.isEmpty)
          pw.TableRow(
            children: [
              for (var c = 0; c < n; c++)
                celda(c == 1 ? textoVacio : '', columna: c, total: n, linea: colorLinea, izquierda: c == 1),
            ],
          ),
        for (var i = 0; i < datos.length; i++)
          pw.TableRow(
            decoration: i.isOdd ? pw.BoxDecoration(color: colorZebra) : null,
            children: [
              for (var c = 0; c < n; c++)
                celda(datos[i][c], columna: c, total: n, linea: colorLinea, izquierda: izquierda.contains(c)),
            ],
          ),
      ],
    );
  }

  pw.Widget tablaDetalle() {
    // Mismas columnas y mismo orden que la planilla de rendición mensual.
    return tabla(
      cabeceras: [
        'N°',
        'FECHA VIAJE',
        'REGIÓN',
        'PATENTE',
        'FOLIO / N° DOC O GUÍA',
        'CLIENTE',
        'CONSIGNATARIO',
        'N° PALLETS',
        'CARGA O DESC. NOCTURNA (H)',
        'SÁBADOS (H)',
        'N° GUÍA PETRÓLEO',
        'TAG',
        'PEONETAS',
        'OBSERVACIONES',
      ],
      datos: [
        for (var i = 0; i < filas.length; i++)
          [
            '${i + 1}',
            _dmy(filas[i].fecha),
            filas[i].region,
            filas[i].patente,
            filas[i].numeroGuia,
            filas[i].cliente,
            filas[i].consignatario,
            '${filas[i].pallets}',
            _horas(filas[i].horasNocturnas),
            _horas(filas[i].horasSabado),
            filas[i].guiaPetroleo ?? '-',
            _clp(filas[i].montoTag),
            _numeroEntero(filas[i].montoPeonetas), // Peonetas como número simple sin signo $
            filas[i].observacion ?? '-',
          ],
      ],
      anchos: {
        0: const pw.FixedColumnWidth(22), // N°
        1: const pw.FixedColumnWidth(56), // FECHA VIAJE (dd/mm/aaaa en una línea)
        2: const pw.FlexColumnWidth(1.4), // REGIÓN
        3: const pw.FixedColumnWidth(46), // PATENTE
        4: const pw.FixedColumnWidth(54), // FOLIO / N° DOC O GUÍA
        5: const pw.FlexColumnWidth(1.2), // CLIENTE
        6: const pw.FlexColumnWidth(1.4), // CONSIGNATARIO
        7: const pw.FixedColumnWidth(42), // N° PALLETS
        8: const pw.FixedColumnWidth(54), // CARGA O DESC. NOCTURNA (H)
        9: const pw.FixedColumnWidth(44), // SÁBADOS (H)
        10: const pw.FixedColumnWidth(50), // N° GUÍA PETRÓLEO
        11: const pw.FixedColumnWidth(44), // TAG
        12: const pw.FixedColumnWidth(50), // PEONETAS
        13: const pw.FlexColumnWidth(1.8), // OBSERVACIONES
      },
      izquierda: {2, 5, 6, 13},
      textoVacio: 'Sin viajes en este ciclo',
      colorCabecera: _cabeceraGris,
      colorZebra: _zebraGris,
      colorLinea: _lineaSuave,
    );
  }

  /// Solo en la cartola anual: una fila por ciclo (sin horas nocturnas ni sábado).
  pw.Widget tablaPorCiclo(List<CicloRendicionPdf> ciclos) {
    return tabla(
      cabeceras: ['CICLO', 'PERÍODO', 'VIAJES', 'PALLETS', 'TAG', 'PEONETAS'],
      datos: [
        for (final c in ciclos)
          () {
            final t = _Totales.de(c.viajes);
            return [
              '${c.numero}',
              '${_dmy(c.desde)} al ${_dmy(c.hasta)}',
              '${t.viajes}',
              '${t.pallets}',
              _clp(t.tag),
              _numeroEntero(t.peonetas), // Peonetas como número simple sin signo $
            ];
          }(),
      ],
      anchos: {
        0: const pw.FixedColumnWidth(45),
        1: const pw.FlexColumnWidth(),
        2: const pw.FixedColumnWidth(55),
        3: const pw.FixedColumnWidth(55),
        4: const pw.FixedColumnWidth(80),
        5: const pw.FixedColumnWidth(80),
      },
      izquierda: {},
      textoVacio: 'Sin ciclos',
      colorCabecera: _cabeceraNaranja,
      colorZebra: _zebraNaranja,
      colorLinea: _lineaNaranja,
    );
  }

  pw.Widget estadistica(pw.Widget iconoWidget, String etiqueta, String valor) {
    return pw.Expanded(
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: [
          iconoWidget,
          pw.SizedBox(width: 10),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(etiqueta, style: pw.TextStyle(fontSize: 9, color: _gris)),
              pw.SizedBox(height: 3),
              pw.Text(valor, style: pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold, color: _navy)),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget iconoPrecio() {
    return pw.SizedBox(
      width: 30,
      height: 30,
      child: pw.Stack(
        alignment: pw.Alignment.center,
        children: [
          pw.SvgImage(svg: _svgCirculo, width: 30, height: 30),
          pw.Text(r'$', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: _navy)),
        ],
      ),
    );
  }

  pw.Widget resumen() {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 14),
      decoration: pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: _lineaFuerte, width: 0.8),
          bottom: pw.BorderSide(color: _lineaFuerte, width: 0.8),
        ),
      ),
      child: pw.Row(
        children: [
          estadistica(icono(_svgDocumento, tamano: 30), 'Total Viajes', '${tot.viajes}'),
          separadorVertical(alto: 40, margen: 14),
          estadistica(icono(_svgCaja, tamano: 30), 'Total Pallets', '${tot.pallets}'),
          separadorVertical(alto: 40, margen: 14),
          estadistica(iconoPrecio(), 'Total TAG', _clp(tot.tag)),
          separadorVertical(alto: 40, margen: 14),
          // Peonetas como número simple sin signo $ (sin horas nocturnas/sábado)
          estadistica(icono(_svgPersona, tamano: 30), 'Total Peonetas', _numeroEntero(tot.peonetas)),
        ],
      ),
    );
  }

  // -------------------------------------------------------------- documento

  final doc = pw.Document(title: titulo, author: 'Transportes Contreras');

  doc.addPage(
    pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a4.landscape, // muchas columnas: horizontal
        margin: const pw.EdgeInsets.fromLTRB(32, 30, 32, 50),
        // Esquina decorativa en todas las páginas, por detrás del contenido.
        buildBackground: (ctx) => pw.FullPage(
          ignoreMargins: true,
          child: pw.Stack(
            fit: pw.StackFit.expand,
            children: [
              pw.Positioned(
                right: 0,
                bottom: 0,
                child: pw.SvgImage(svg: _svgEsquina, width: 80, height: 80),
              ),
            ],
          ),
        ),
      ),
      footer: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Container(height: 1.2, color: _naranja),
          pw.SizedBox(height: 7),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Transportes Contreras - $titulo - $conductorNombre  |  Emitida el ${_dmy(emision)}',
                style: pw.TextStyle(fontSize: 8, color: _gris),
              ),
              pw.Padding(
                // Deja libre la esquina decorativa.
                padding: const pw.EdgeInsets.only(right: 60),
                child: pw.Text(
                  'Página ${ctx.pageNumber} de ${ctx.pagesCount}',
                  style: pw.TextStyle(fontSize: 8, color: _gris),
                ),
              ),
            ],
          ),
        ],
      ),
      build: (ctx) => [
        encabezado(),
        pw.SizedBox(height: 14),
        pw.Container(height: 0.8, color: _lineaFuerte),
        pw.SizedBox(height: 14),
        barraDatos(),
        pw.SizedBox(height: 20),
        if (porCiclo != null) ...[
          barraSeccion('Resumen por Ciclo', _naranja),
          pw.SizedBox(height: 10),
          tablaPorCiclo(porCiclo),
          pw.SizedBox(height: 20),
          barraSeccion('Detalle de Viajes', _navy),
          pw.SizedBox(height: 10),
        ] else ...[
          barraSeccion('Detalle de Viajes', _navy),
          pw.SizedBox(height: 10),
        ],
        tablaDetalle(),
        pw.SizedBox(height: 20),
        resumen(),
      ],
    ),
  );

  return doc.save();
}

class _Totales {
  const _Totales(this.viajes, this.pallets, this.tag, this.peonetas);

  factory _Totales.de(List<ViajePlanilla> v) => _Totales(
        v.length,
        v.fold<int>(0, (s, x) => s + x.pallets),
        v.fold<int>(0, (s, x) => s + (x.montoTag ?? 0)),
        v.fold<int>(0, (s, x) => s + (x.montoPeonetas ?? 0)),
      );

  final int viajes;
  final int pallets;
  final int tag;
  final int peonetas;
}

// ------------------------------------------------------------------ formatos

String _dos(int n) => n.toString().padLeft(2, '0');

/// 20/10/2026
String _dmy(DateTime d) => '${_dos(d.day)}/${_dos(d.month)}/${d.year}';

/// 2026-10-20 (para el nombre del archivo)
String _iso(DateTime d) => '${d.year}-${_dos(d.month)}-${_dos(d.day)}';

/// RUT sin puntos ni guion, para el nombre del archivo.
String _rutArchivo(String rut) => rut.replaceAll(RegExp(r'[^0-9kK]'), '');

String _miles(num n) => n.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.');

/// Pesos chilenos: $12.500. Sin monto, un guion.
String _clp(int? n) => n == null ? '-' : '\$${_miles(n)}';

/// Formato de número entero simple para peonetas (sin símbolo de peso)
String _numeroEntero(int? n) => n == null ? '-' : n.toString();

String _horas(double h) => h == h.roundToDouble() ? _miles(h) : h.toStringAsFixed(1).replaceAll('.', ',');