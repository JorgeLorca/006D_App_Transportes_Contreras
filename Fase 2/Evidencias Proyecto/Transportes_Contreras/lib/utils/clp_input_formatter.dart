import 'package:flutter/services.dart';

/// Formateador para campos de dinero en CLP (formato chileno).
///
/// - Mientras se escribe, agrupa los miles con punto: 1234567 -> 1.234.567
/// - El usuario NO puede escribir puntos: los pone este formateador.
/// - La coma es el separador decimal (una sola, máximo [maxDecimales] decimales).
/// - Solo acepta dígitos y coma; todo lo demás se descarta (también al pegar).
/// - Máximo [maxEnteros] dígitos enteros: es lo que cabe en las columnas
///   `numeric(12,2)` de la tabla `clientes` (10 enteros + 2 decimales).
///
/// El texto del campo queda con formato, así que para leerlo como número
/// usa [ClpInputFormatter.aDouble] (no `double.parse`).
class ClpInputFormatter extends TextInputFormatter {
  const ClpInputFormatter();

  static const int maxEnteros = 10;
  static const int maxDecimales = 2;

  /// Convierte el texto del campo ("1.234.567,5") a número (1234567.5).
  /// Devuelve null si está vacío o no es un número válido.
  static double? aDouble(String texto) {
    var t = texto.trim().replaceAll('.', '').replaceAll(',', '.');
    if (t.endsWith('.')) t = t.substring(0, t.length - 1);
    if (t.isEmpty) return null;
    return double.tryParse(t);
  }

  /// Convierte un número a texto con formato para mostrarlo en el campo
  /// (1234567.5 -> "1.234.567,5"; 50000 -> "50.000").
  static String formatear(double valor) {
    final entero = valor.truncate().abs().toString();
    final decimales = (valor.abs() - valor.abs().truncate()).toStringAsFixed(maxDecimales).substring(2);
    final decimalesSinCeros = decimales.replaceFirst(RegExp(r'0+$'), '');
    final miles = _agruparMiles(entero);
    return decimalesSinCeros.isEmpty ? miles : '$miles,$decimalesSinCeros';
  }

  static String _agruparMiles(String digitos) {
    final b = StringBuffer();
    for (var i = 0; i < digitos.length; i++) {
      if (i > 0 && (digitos.length - i) % 3 == 0) b.write('.');
      b.write(digitos[i]);
    }
    return b.toString();
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final texto = newValue.text;
    final cursor = newValue.selection.isValid
        ? newValue.selection.baseOffset.clamp(0, texto.length)
        : texto.length;

    final enteros = StringBuffer();
    final decimales = StringBuffer();
    var hayComa = false;
    // Cuántos caracteres "significativos" (dígitos y coma) quedan antes del cursor.
    var antesDelCursor = 0;

    for (var i = 0; i < texto.length; i++) {
      final c = texto[i];
      final unidad = c.codeUnitAt(0);
      final esDigito = unidad >= 48 && unidad <= 57;
      var aceptado = false;

      if (esDigito) {
        if (!hayComa) {
          if (enteros.length < maxEnteros) {
            enteros.write(c);
            aceptado = true;
          }
        } else if (decimales.length < maxDecimales) {
          decimales.write(c);
          aceptado = true;
        }
      } else if (c == ',' && !hayComa) {
        hayComa = true;
        aceptado = true;
      }

      if (aceptado && i < cursor) antesDelCursor++;
    }

    var parteEntera = enteros.toString();

    // Quita ceros a la izquierda ("0005" -> "5"), dejando un solo "0" si todo eran ceros.
    final sinCeros = parteEntera.replaceFirst(RegExp(r'^0+'), '');
    final ceroRemovidos = parteEntera.length - sinCeros.length;
    if (ceroRemovidos > 0) {
      if (sinCeros.isEmpty && !hayComa) {
        // Solo ceros: se deja uno.
        parteEntera = '0';
        antesDelCursor = antesDelCursor.clamp(0, 1);
      } else if (sinCeros.isEmpty) {
        parteEntera = '0';
        antesDelCursor = antesDelCursor - (ceroRemovidos - 1);
      } else {
        parteEntera = sinCeros;
        antesDelCursor = antesDelCursor - ceroRemovidos;
      }
    } else if (parteEntera.isEmpty && hayComa) {
      // Empezó con coma: se antepone el 0 ("," -> "0,").
      parteEntera = '0';
      antesDelCursor++;
    }
    if (antesDelCursor < 0) antesDelCursor = 0;

    final formateado = parteEntera.isEmpty
        ? ''
        : _agruparMiles(parteEntera) + (hayComa ? ',${decimales.toString()}' : '');

    if (formateado.isEmpty) {
      return const TextEditingValue(text: '', selection: TextSelection.collapsed(offset: 0));
    }

    // Ubica el cursor después del mismo número de dígitos/coma que tenía antes,
    // saltándose los puntos que se agregaron o quitaron.
    var pos = 0;
    var contados = 0;
    while (pos < formateado.length && contados < antesDelCursor) {
      if (formateado[pos] != '.') contados++;
      pos++;
    }

    return TextEditingValue(
      text: formateado,
      selection: TextSelection.collapsed(offset: pos),
    );
  }
}