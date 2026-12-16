import 'package:intl/intl.dart';

import 'honduras_time.dart';

bool _esSoloFecha(String raw) => RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(raw);

bool _tieneZona(String raw, DateTime parsed) =>
    parsed.isUtc ||
    RegExp(r'(Z|[+-]\d{2}:?\d{2})$', caseSensitive: false).hasMatch(raw);

DateTime? _parseHonduras(String? iso) {
  if (iso == null || iso.isEmpty) return null;
  final raw = iso.trim();
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return null;

  // Fecha sin hora (AAAA-MM-DD): conservar el calendario sin corrimiento.
  if (_esSoloFecha(raw)) {
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  // Instante con zona: convertir a hora oficial de Honduras (UTC-6).
  if (_tieneZona(raw, parsed)) {
    return HondurasTime.fromInstant(parsed);
  }

  // Fecha-hora naive (sin zona): sus componentes ya son hora de Honduras.
  return DateTime(
    parsed.year,
    parsed.month,
    parsed.day,
    parsed.hour,
    parsed.minute,
    parsed.second,
    parsed.millisecond,
    parsed.microsecond,
  );
}

String _meridiem(DateTime date) => date.hour < 12 ? 'a. m.' : 'p. m.';

String _hour12(DateTime date) {
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  return hour.toString().padLeft(2, '0');
}

String _two(int value) => value.toString().padLeft(2, '0');

String formatFecha(String? iso) {
  final date = _parseHonduras(iso);
  if (date == null) return '—';
  final base = DateFormat('dd/MM/yyyy').format(date);
  if (iso != null && _esSoloFecha(iso.trim())) return base;
  return '$base ${_hour12(date)}:${_two(date.minute)} ${_meridiem(date)}';
}

/// Fecha y hora con segundos, usada cuando el momento exacto importa.
String formatFechaSegundos(String? iso) {
  final date = _parseHonduras(iso);
  if (date == null) return '—';
  final base = DateFormat('dd/MM/yyyy').format(date);
  if (iso != null && _esSoloFecha(iso.trim())) return base;
  return '$base ${_hour12(date)}:${_two(date.minute)}:${_two(date.second)} ${_meridiem(date)}';
}

String formatFechaCorta(String? iso) {
  final date = _parseHonduras(iso);
  if (date == null) return '—';
  return DateFormat('dd/MM/yyyy').format(date);
}

String formatHora(String? iso) {
  final date = _parseHonduras(iso);
  if (date == null) return '—';
  return '${_hour12(date)}:${_two(date.minute)} ${_meridiem(date)}';
}

/// Fecha y hora actual de Honduras (UTC-6) para sellos visibles/exportes.
String formatAhoraHonduras({bool conSegundos = false}) {
  final now = HondurasTime.now();
  final base =
      '${DateFormat('dd/MM/yyyy').format(now)} ${_hour12(now)}:${_two(now.minute)}';
  if (!conSegundos) return '$base ${_meridiem(now)}';
  return '$base:${_two(now.second)} ${_meridiem(now)}';
}

String formatDuracion(num? minutos) {
  if (minutos == null) return 'Sin datos';
  final total = minutos.round();
  if (total < 60) return '$total min';
  final horas = total ~/ 60;
  final resto = total % 60;
  if (horas < 24) return '${horas}h ${resto}m';
  final dias = horas ~/ 24;
  return '${dias}d ${horas % 24}h';
}

String formatBytes(int? bytes) {
  if (bytes == null) return '—';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

String iniciales(String nombre) {
  final partes = nombre
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (partes.isEmpty) return '?';
  if (partes.length == 1) return partes.first.substring(0, 1).toUpperCase();
  return '${partes.first.substring(0, 1)}${partes.last.substring(0, 1)}'
      .toUpperCase();
}

String siguienteCodigoEquipo(Iterable<String> codigosExistentes) {
  final patron = RegExp(r'^EQ-(\d+)$', caseSensitive: false);
  var consecutivo = 0;

  for (final codigo in codigosExistentes) {
    final coincidencia = patron.firstMatch(codigo.trim());
    final numero = int.tryParse(coincidencia?.group(1) ?? '');
    if (numero != null && numero > consecutivo) {
      consecutivo = numero;
    }
  }

  return 'EQ-${(consecutivo + 1).toString().padLeft(3, '0')}';
}
