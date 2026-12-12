import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/utils/honduras_time.dart';

void main() {
  group('HondurasTime', () {
    test('convierte UTC a la hora de Honduras (UTC-6)', () {
      final honduras = HondurasTime.now(
        reference: DateTime.utc(2026, 12, 8, 12, 30),
      );
      expect(honduras.hour, 6);
      expect(honduras.minute, 30);
      expect(honduras.day, 8);
    });

    test('clasifica las cinco franjas horarias con limites exactos', () {
      DayPhase at(int hour, [int minute = 0]) =>
          HondurasTime.phaseFor(DateTime.utc(2026, 12, 8, hour, minute));

      expect(at(4, 59), DayPhase.night);
      expect(at(5), DayPhase.sunrise);
      expect(at(6, 59), DayPhase.sunrise);
      expect(at(7), DayPhase.morning);
      expect(at(11, 59), DayPhase.morning);
      expect(at(12), DayPhase.noon);
      expect(at(15, 59), DayPhase.noon);
      expect(at(16), DayPhase.sunset);
      expect(at(18, 29), DayPhase.sunset);
      expect(at(18, 30), DayPhase.night);
      expect(at(23, 59), DayPhase.night);
      expect(at(0), DayPhase.night);
    });

    test('el progreso de cada fase avanza de 0 a 1', () {
      double progress(int hour, [int minute = 0]) =>
          HondurasTime.phaseProgress(DateTime.utc(2026, 12, 8, hour, minute));

      expect(progress(5), 0);
      expect(progress(6), closeTo(0.5, 0.0001));
      expect(progress(7), 0);
      expect(progress(9, 30), closeTo(0.5, 0.0001));
      expect(progress(12), 0);
      expect(progress(14), closeTo(0.5, 0.0001));
      expect(progress(16), 0);
      expect(progress(17, 15), closeTo(0.5, 0.0001));
      expect(progress(18, 30), 0);
      expect(progress(23, 45), closeTo(0.5, 0.0001));
      expect(progress(0), closeTo(330 / 630, 0.0001));
      expect(progress(4, 59), closeTo(629 / 630, 0.0001));
    });

    test('el progreso del dia avanza de 0 a 1', () {
      expect(HondurasTime.dayProgress(DateTime.utc(2026, 12, 8, 7)), 0);
      expect(
        HondurasTime.dayProgress(DateTime.utc(2026, 12, 8, 12, 45)),
        closeTo(0.5, 0.0001),
      );
      expect(HondurasTime.dayProgress(DateTime.utc(2026, 12, 8, 18, 30)), 1);
    });

    test('formatea hora de 12 horas, meridiano y fecha en espanol', () {
      final morning = DateTime.utc(2026, 12, 8, 7, 5, 9);
      expect(HondurasTime.formatTime(morning), '07:05:09');
      expect(HondurasTime.meridian(morning), 'a. m.');
      expect(HondurasTime.formatDate(morning), 'Mar 8 dic 2026');

      final afternoon = DateTime.utc(2026, 12, 8, 19, 5, 9);
      expect(HondurasTime.formatTime(afternoon), '07:05:09');
      expect(HondurasTime.meridian(afternoon), 'p. m.');

      final midnight = DateTime.utc(2026, 12, 8, 0, 0, 0);
      expect(HondurasTime.formatTime(midnight), '12:00:00');
      expect(HondurasTime.meridian(midnight), 'a. m.');
    });
  });
}
