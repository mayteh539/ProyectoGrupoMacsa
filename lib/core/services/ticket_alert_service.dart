import 'notification_service.dart';
import 'ticket_alert_sound.dart';

/// Emite la alerta de un ticket nuevo respetando la plataforma.
///
/// Web/PC reproduce el sonido suave del asset con un elemento de audio del
/// navegador. Android/iOS delega en las notificaciones locales, que ya incluyen
/// el recurso `ticket_alert.wav` y el manejo de permisos.
class TicketAlertService {
  TicketAlertService(this._notifications) {
    // Prepara el audio desde el arranque. En Web instala las escuchas del
    // primer toque para habilitar el sonido antes de que llegue un ticket.
    TicketAlertSound.instance.isSupported;
  }

  final NotificationService _notifications;

  /// `true` cuando la alerta depende de la politica de autoplay del navegador.
  bool get usaSonidoDelNavegador => TicketAlertSound.instance.isSupported;

  /// Devuelve `false` solo si el navegador bloqueo la reproduccion.
  Future<bool> notifyNewTicket({
    required String title,
    required String body,
    String? key,
    String? payload,
  }) {
    if (TicketAlertSound.instance.isSupported) {
      return TicketAlertSound.instance.play();
    }
    return _notifications.showTicketAlert(
      title: title,
      body: body,
      key: key,
      payload: payload,
    );
  }
}
