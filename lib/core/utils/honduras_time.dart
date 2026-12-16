/// Hora oficial de Honduras y utilidades de formato del reloj flotante.
///
/// Honduras (America/Tegucigalpa) mantiene un desplazamiento fijo de UTC-6
/// durante todo el ano: no aplica horario de verano. Por eso basta restar seis
/// horas al instante UTC en lugar de depender de la zona horaria del equipo.
library;

/// Momento del dia que determina el indicador celestial del reloj.
///
/// - [sunrise]: 05:00-06:59 (amanecer).
/// - [morning]: 07:00-11:59 (manana).
/// - [noon]: 12:00-15:59 (mediodia).
/// - [sunset]: 16:00-18:29 (tardecita/atardecer).
/// - [night]: 18:30-04:59 (noche).
enum DayPhase { sunrise, morning, noon, sunset, night }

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

  /// 05:00-06:59 amanecer, 07:00-11:59 manana, 12:00-15:59 mediodia,
  /// 16:00-18:29 atardecer y 18:30-04:59 noche.
  static DayPhase phaseFor(DateTime honduras) {
    final minutes = honduras.hour * 60 + honduras.minute;
    if (minutes >= 5 * 60 && minutes < 7 * 60) return DayPhase.sunrise;
    if (minutes >= 7 * 60 && minutes < 12 * 60) return DayPhase.morning;
    if (minutes >= 12 * 60 && minutes < 16 * 60) return DayPhase.noon;
    if (minutes >= 16 * 60 && minutes < 18 * 60 + 30) {
      return DayPhase.sunset;
    }
    return DayPhase.night;
  }

  /// Progreso de 0 a 1 dentro de la fase actual. Permite que el sol recorra
  /// el cielo y que la luna avance durante la noche sin saltos visuales.
  static double phaseProgress(DateTime honduras) {
    final minutes = honduras.hour * 60 + honduras.minute + honduras.second / 60;
    return switch (phaseFor(honduras)) {
      DayPhase.sunrise => _progressBetween(minutes, 5 * 60, 7 * 60),
      DayPhase.morning => _progressBetween(minutes, 7 * 60, 12 * 60),
      DayPhase.noon => _progressBetween(minutes, 12 * 60, 16 * 60),
      DayPhase.sunset => _progressBetween(minutes, 16 * 60, 18 * 60 + 30),
      DayPhase.night => _nightProgress(minutes),
    };
  }

  static double _progressBetween(double value, double start, double end) {
    final progress = (value - start) / (end - start);
    return progress.clamp(0.0, 1.0);
  }

  /// La noche cruza la medianoche (18:30 a 05:00): se cuenta de corrido para
  /// que la luna no salte al cambiar el dia.
  static double _nightProgress(double minutes) {
    const nightStart = 18 * 60 + 30;
    const nightLength = 10.5 * 60;
    final elapsed = minutes >= nightStart
        ? minutes - nightStart
        : minutes + (24 * 60 - nightStart);
    return (elapsed / nightLength).clamp(0.0, 1.0);
  }

  /// Avance global del dia de 0.0 (07:00) a 1.0 (18:30). Se conserva como
  /// referencia del recorrido diurno completo; el indicador usa
  /// [phaseProgress] para animar cada franja por separado.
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
