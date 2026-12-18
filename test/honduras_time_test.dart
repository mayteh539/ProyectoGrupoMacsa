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

    test('muestra sol de 06:00 a 05:59 p. m. y luna desde las 06:00 p. m.', () {
      SkyPhase at(int hour, [int minute = 0]) =>
          HondurasTime.celestialFor(DateTime.utc(2026, 12, 8, hour, minute));

      expect(at(5, 59), SkyPhase.moon);
      expect(at(6), SkyPhase.sun);
      expect(at(12), SkyPhase.sun);
      expect(at(17, 59), SkyPhase.sun);
      expect(at(18), SkyPhase.moon);
      expect(at(23, 59), SkyPhase.moon);
      expect(at(0), SkyPhase.moon);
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
