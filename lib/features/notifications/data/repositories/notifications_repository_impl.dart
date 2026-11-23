import '../../domain/entities/notificacion.dart';
import '../../domain/repositories/notifications_repository.dart';
import '../datasources/notifications_remote_datasource.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  NotificationsRepositoryImpl(this._remote);

  final NotificationsRemoteDataSource _remote;

  @override
  Future<NotificacionesPage> list({int limit = 30}) =>
      _remote.list(limit: limit);

  @override
  Future<Notificacion> markAsRead(int idNotificacion) =>
      _remote.markAsRead(idNotificacion);

  @override
  Future<int> markAllAsRead() => _remote.markAllAsRead();
}
