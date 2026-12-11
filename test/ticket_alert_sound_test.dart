import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/services/ticket_alert_sound.dart';

void main() {
  group('TicketAlertSound', () {
    test('en Android/iOS el sonido lo entrega la notificacion local', () async {
      // Las pruebas se ejecutan en la VM: el export condicional elige el stub.
      expect(TicketAlertSound.instance.isSupported, isFalse);
      expect(TicketAlertSound.instance.isBlocked, isFalse);
      expect(await TicketAlertSound.instance.play(), isFalse);
    });
  });
}
