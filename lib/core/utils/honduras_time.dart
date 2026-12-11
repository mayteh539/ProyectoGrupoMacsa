/// Hora oficial de Honduras y utilidades de formato del reloj flotante.
///
/// Honduras (America/Tegucigalpa) mantiene un desplazamiento fijo de UTC-6
/// durante todo el ano: no aplica horario de verano. Por eso basta restar seis
/// horas al instante UTC en lugar de depender de la zona horaria del equipo.
library;

/// Momento del dia que determina el indicador celestial del reloj.
///
/// - [sunrise]: 05:00-06:59 (amanecer).
/// - [day]: 07:00-18:29 (dia y atardecer calido).
/// - [night]: 18:30-04:59 (noche).
enum DayPhase { sunrise, day, night }

class HondurasTime {
  HondurasTime._();

  /// Honduras no cambia de hora: UTC-6 permanente.
  static const Duration utcOffset = Duration(hours: -6);

  static const List<String> _weekdays = <String>[
    'Lun',
    'Mar',
    'Mie',
    'Jue',
    'Vie',
    'Sab',
    'Dom',
  ];

  static const List<String> _months = <String>[
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];

  /// Hora de pared de Honduras. El [DateTime] resultante conserva `isUtc`,
  /// pero sus campos (hora, minuto, dia) ya representan la hora local hondurena.
  static DateTime now({DateTime? reference}) =>
      (reference ?? DateTime.now()).toUtc().add(utcOffset);

  /// 05:00-06:59 amanecer, 07:00-18:29 dia/atardecer y 18:30-04:59 noche.
  static DayPhase phaseFor(DateTime honduras) {
    final minutes = honduras.hour * 60 + honduras.minute;
    if (minutes >= 5 * 60 && minutes < 7 * 60) return DayPhase.sunrise;
    if (minutes >= 7 * 60 && minutes < 18 * 60 + 30) return DayPhase.day;
    return DayPhase.night;
  }

  /// Avance del dia de 0.0 (07:00) a 1.0 (18:30), usado para el degradado
  /// progresivo del sol. Fuera de ese rango devuelve los extremos.
  static double dayProgress(DateTime honduras) {
    final minutes = honduras.hour * 60 + honduras.minute;
    const start = 7 * 60;
    const end = 18 * 60 + 30;
    if (minutes <= start) return 0;
    if (minutes >= end) return 1;
    return (minutes - start) / (end - start);
  }

  /// Hora en formato de 12 horas con segundos, por ejemplo `07:05:09`.
  static String formatTime(DateTime honduras) {
    final hour = honduras.hour % 12 == 0 ? 12 : honduras.hour % 12;
    return '${_two(hour)}:${_two(honduras.minute)}:${_two(honduras.second)}';
  }

  /// Sufijo meridiano en espanol.
  static String meridian(DateTime honduras) =>
      honduras.hour < 12 ? 'a. m.' : 'p. m.';

  /// Fecha compacta y legible, por ejemplo `Mar 8 dic 2026`.
  static String formatDate(DateTime honduras) {
    final weekday = _weekdays[honduras.weekday - 1];
    final month = _months[honduras.month - 1];
    return '$weekday ${honduras.day} $month ${honduras.year}';
  }

  static String _two(int value) => value.toString().padLeft(2, '0');
}
