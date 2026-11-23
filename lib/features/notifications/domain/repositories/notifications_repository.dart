import '../entities/notificacion.dart';

class NotificacionesPage {
  const NotificacionesPage({
    required this.items,
    required this.noLeidas,
    required this.total,
  });

  final List<Notificacion> items;
  final int noLeidas;
  final int total;
}

abstract class NotificationsRepository {
  Future<NotificacionesPage> list({int limit = 30});

  Future<Notificacion> markAsRead(int idNotificacion);

  Future<int> markAllAsRead();
}
