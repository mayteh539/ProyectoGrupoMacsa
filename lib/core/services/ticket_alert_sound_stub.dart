/// Implementacion para Android, iOS y escritorio.
///
/// El sonido de los tickets nuevos lo reproduce el servicio de notificaciones
/// locales con el recurso `ticket_alert.wav`; aqui no se duplica para evitar
/// alertas dobles.
class TicketAlertSound {
  TicketAlertSound._();

  static final TicketAlertSound instance = TicketAlertSound._();

  /// Solo Web reproduce audio propio; el resto usa notificaciones locales.
  bool get isSupported => false;

  /// `true` si el navegador bloqueo la ultima reproduccion.
  bool get isBlocked => false;

  Future<bool> play() async => false;
}
