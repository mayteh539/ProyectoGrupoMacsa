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

    test('clasifica manana, tarde y noche con limites exactos', () {
      DayPhase at(int hour, [int minute = 0]) => HondurasTime.phaseFor(
        DateTime.utc(2026, 12, 8, hour, minute),
      );

      expect(at(4, 59), DayPhase.night);
      expect(at(5), DayPhase.morning);
      expect(at(11, 59), DayPhase.morning);
      expect(at(12), DayPhase.afternoon);
      expect(at(17, 59), DayPhase.afternoon);
      expect(at(18), DayPhase.night);
      expect(at(23, 59), DayPhase.night);
    });

    test('el progreso de la tarde avanza de 0 a 1', () {
      expect(
        HondurasTime.afternoonProgress(DateTime.utc(2026, 12, 8, 12)),
        0,
      );
      expect(
        HondurasTime.afternoonProgress(DateTime.utc(2026, 12, 8, 15)),
        closeTo(0.5, 0.0001),
      );
      expect(
        HondurasTime.afternoonProgress(DateTime.utc(2026, 12, 8, 18)),
        1,
      );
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
