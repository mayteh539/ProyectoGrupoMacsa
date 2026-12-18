/// Hora oficial de Honduras y utilidades de formato del reloj flotante.
///
/// Honduras (America/Tegucigalpa) mantiene un desplazamiento fijo de UTC-6
/// durante todo el ano: no aplica horario de verano. Por eso basta restar seis
/// horas al instante UTC en lugar de depender de la zona horaria del equipo.
library;

/// Figura celestial que muestra el reloj segun la hora de Honduras.
///
/// - [sun]: 06:00-05:59 p. m. (sol minimalista).
/// - [moon]: 06:00 p. m.-05:59 a. m. (luna llena minimalista).
enum SkyPhase { sun, moon }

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

  /// Hora de pared de Honduras para un instante arbitrario, como DateTime
  /// naive para que sus campos puedan formatearse sin depender del equipo.
  static DateTime fromInstant(DateTime instant) {
    final honduras = instant.toUtc().add(utcOffset);
    return DateTime(
      honduras.year,
      honduras.month,
      honduras.day,
      honduras.hour,
      honduras.minute,
      honduras.second,
      honduras.millisecond,
      honduras.microsecond,
    );
  }

  /// Sol de 06:00 a 05:59 p. m.; luna desde las 06:00 p. m. hasta las 05:59 a. m.
  static SkyPhase celestialFor(DateTime honduras) {
    final minutes = honduras.hour * 60 + honduras.minute;
    return minutes >= 6 * 60 && minutes < 18 * 60
        ? SkyPhase.sun
        : SkyPhase.moon;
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
