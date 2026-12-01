import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/material.dart' show Color;
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/registro_combustible.dart';
import 'formato.dart';

/// Un ciclo (del 21 al 20) con sus registros, para armar la cartola anual.
class CicloPdf {
  const CicloPdf({
    required this.numero,
    required this.desde,
    required this.hasta,
    required this.registros,
  });

  final int numero;
  final DateTime desde;
  final DateTime hasta;
  final List<RegistroCombustible> registros;
}

/// Genera la cartola de un ciclo y la descarga como PDF.
///
/// En web el navegador descarga el archivo directamente.
///
/// [colorMarca] ya no se usa (la paleta sale del logo); se mantiene opcional
/// para no romper las llamadas que ya existen.
Future<void> descargarCartolaCombustible({
  required int numero,
  required DateTime desde,
  required DateTime hasta,
  required DateTime emision,
  required List<RegistroCombustible> registros,
  Color? colorMarca,
}) async {
  final bytes = await generarCartolaCombustiblePdf(
    numero: numero,
    desde: desde,
    hasta: hasta,
    emision: emision,
    registros: registros,
  );
  await Printing.sharePdf(
    bytes: bytes,
    filename: 'cartola_combustible_n${numero}_${_iso(hasta)}.pdf',
  );
}

/// Genera la cartola anual (todos los ciclos de [ciclos]) y la descarga como PDF.
Future<void> descargarCartolaAnualCombustible({
  required int anio,
  required DateTime desde,
  required DateTime hasta,
  required DateTime emision,
  required List<CicloPdf> ciclos,
  Color? colorMarca,
}) async {
  final bytes = await generarCartolaAnualCombustiblePdf(
    anio: anio,
    desde: desde,
    hasta: hasta,
    emision: emision,
    ciclos: ciclos,
  );
  await Printing.sharePdf(bytes: bytes, filename: 'cartola_combustible_anual_$anio.pdf');
}

/// PDF de la cartola de un ciclo: encabezado con logo y datos del ciclo, tabla
/// con fecha, conductor, litros y precio, y un resumen con los totales.
Future<Uint8List> generarCartolaCombustiblePdf({
  required int numero,
  required DateTime desde,
  required DateTime hasta,
  required DateTime emision,
  required List<RegistroCombustible> registros,
  Color? colorMarca,
}) {
  return _generarPdf(
    titulo: 'Cartola de combustible N° $numero',
    tituloVisible: 'Cartola de Combustible',
    etiquetaCaja: 'Cartola N°',
    valorCaja: '$numero',
    desde: desde,
    hasta: hasta,
    emision: emision,
    registros: registros,
  );
}

/// PDF de la cartola anual: igual que la de un ciclo, pero antes del detalle
/// trae un resumen con los registros, litros y precio de cada ciclo.
Future<Uint8List> generarCartolaAnualCombustiblePdf({
  required int anio,
  required DateTime desde,
  required DateTime hasta,
  required DateTime emision,
  required List<CicloPdf> ciclos,
  Color? colorMarca,
}) {
  return _generarPdf(
    titulo: 'Cartola anual de combustible $anio',
    tituloVisible: 'Cartola Anual de Combustible',
    etiquetaCaja: 'Año',
    valorCaja: '$anio',
    desde: desde,
    hasta: hasta,
    emision: emision,
    registros: [for (final c in ciclos) ...c.registros],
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

final _svgGota = _svg('''
<path d="M12 2.8C12 2.8 5.5 9.6 5.5 14.5C5.5 18.1 8.4 21 12 21C15.6 21 18.5 18.1 18.5 14.5C18.5 9.6 12 2.8 12 2.8Z" fill="none" stroke="$_navyHex" stroke-width="1.8" stroke-linejoin="round"/>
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
  required String tituloVisible,
  required String etiquetaCaja,
  required String valorCaja,
  required DateTime desde,
  required DateTime hasta,
  required DateTime emision,
  required List<RegistroCombustible> registros,
  List<CicloPdf>? porCiclo,
}) async {
  final logo = await _cargarLogo();

  // Cronológico, como una cartola bancaria.
  final filas = [...registros]..sort((a, b) => a.registradoEn.compareTo(b.registradoEn));
  final totalLitros = filas.fold<double>(0, (suma, r) => suma + r.litros);
  final totalCosto = filas.fold<double>(0, (suma, r) => suma + r.costoTotal);

  // ------------------------------------------------------------ componentes

  pw.Widget icono(String svg, {double tamano = 24}) => pw.SvgImage(svg: svg, width: tamano, height: tamano);

  pw.Widget separadorVertical({double alto = 34}) => pw.Container(
        width: 0.8,
        height: alto,
        color: _lineaFuerte,
        margin: const pw.EdgeInsets.symmetric(horizontal: 14),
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
            tituloVisible,
            style: pw.TextStyle(fontSize: 21, fontWeight: pw.FontWeight.bold, color: _navy),
          ),
        ),
        pw.SizedBox(width: 12),
        cajaCodigo(),
      ],
    );
  }

  pw.Widget dato(String svg, String etiqueta, String valor) {
    return pw.Expanded(
      child: pw.Row(
        children: [
          icono(svg, tamano: 24),
          pw.SizedBox(width: 10),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(etiqueta, style: pw.TextStyle(fontSize: 9, color: _gris)),
              pw.SizedBox(height: 2),
              pw.Text(valor, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: _navy)),
            ],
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
          dato(_svgCalendario, 'Desde', _dmy(desde)),
          separadorVertical(),
          dato(_svgCalendario, 'Hasta', _dmy(hasta)),
          separadorVertical(),
          dato(_svgDocumento, 'Registros', '${filas.length}'),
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
      padding: pw.EdgeInsets.symmetric(horizontal: 8, vertical: cabecera ? 8 : 6),
      alignment: izquierda ? pw.Alignment.centerLeft : pw.Alignment.center,
      decoration: pw.BoxDecoration(border: borde),
      child: pw.Text(
        valor,
        style: pw.TextStyle(
          fontSize: cabecera ? 9.5 : 9.5,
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
    return tabla(
      cabeceras: ['Fecha', 'Conductor', 'Litros', 'Precio'],
      datos: [
        for (final r in filas)
          [
            _dmy(r.registradoEn.toLocal()),
            r.conductorEtiqueta,
            _litros(r.litros),
            formatearClp(r.costoTotal),
          ],
      ],
      anchos: {
        0: const pw.FlexColumnWidth(1.0),
        1: const pw.FlexColumnWidth(2.4),
        2: const pw.FlexColumnWidth(1.0),
        3: const pw.FlexColumnWidth(1.2),
      },
      izquierda: {1},
      textoVacio: 'Sin registros en este ciclo',
      colorCabecera: _cabeceraGris,
      colorZebra: _zebraGris,
      colorLinea: _lineaSuave,
    );
  }

  /// Solo en la cartola anual: una fila por ciclo.
  pw.Widget tablaPorCiclo(List<CicloPdf> ciclos) {
    return tabla(
      cabeceras: ['Ciclo', 'Período', 'Registros', 'Litros', 'Precio'],
      datos: [
        for (final c in ciclos)
          [
            '${c.numero}',
            '${_dmy(c.desde)} al ${_dmy(c.hasta)}',
            '${c.registros.length}',
            _litros(c.registros.fold<double>(0, (s, r) => s + r.litros)),
            formatearClp(c.registros.fold<double>(0, (s, r) => s + r.costoTotal)),
          ],
      ],
      anchos: {
        0: const pw.FlexColumnWidth(0.8),
        1: const pw.FlexColumnWidth(3.0),
        2: const pw.FlexColumnWidth(1.3),
        3: const pw.FlexColumnWidth(1.2),
        4: const pw.FlexColumnWidth(1.5),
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
          estadistica(icono(_svgGota, tamano: 30), 'Total Litros', '${_litros(totalLitros)} L'),
          separadorVertical(alto: 40),
          estadistica(iconoPrecio(), 'Total Precio', formatearClp(totalCosto)),
          separadorVertical(alto: 40),
          estadistica(icono(_svgDocumento, tamano: 30), 'N° de Registros', '${filas.length}'),
        ],
      ),
    );
  }

  // -------------------------------------------------------------- documento

  final doc = pw.Document(title: titulo, author: 'Transportes Contreras');

  doc.addPage(
    pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(36, 34, 36, 54),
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
                'Transportes Contreras - $titulo  |  Emitida el ${_dmy(emision)}',
                style: pw.TextStyle(fontSize: 8, color: _gris),
              ),
              pw.Text(
                'Página ${ctx.pageNumber} de ${ctx.pagesCount}',
                style: pw.TextStyle(fontSize: 8, color: _gris),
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
        pw.SizedBox(height: 22),
        if (porCiclo != null) ...[
          barraSeccion('Resumen por Ciclo', _naranja),
          pw.SizedBox(height: 10),
          tablaPorCiclo(porCiclo),
          pw.SizedBox(height: 22),
        ],
        barraSeccion('Detalle de Registros', _navy),
        pw.SizedBox(height: 10),
        tablaDetalle(),
        pw.SizedBox(height: 22),
        resumen(),
      ],
    ),
  );

  return doc.save();
}

// ------------------------------------------------------------------ formatos

String _dos(int n) => n.toString().padLeft(2, '0');

/// 20/10/2026
String _dmy(DateTime d) => '${_dos(d.day)}/${_dos(d.month)}/${d.year}';

/// 2026-10-20 (para el nombre del archivo)
String _iso(DateTime d) => '${d.year}-${_dos(d.month)}-${_dos(d.day)}';

String _miles(num n) => n.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.');

String _litros(double l) => l == l.roundToDouble() ? _miles(l) : l.toStringAsFixed(1).replaceAll('.', ',');