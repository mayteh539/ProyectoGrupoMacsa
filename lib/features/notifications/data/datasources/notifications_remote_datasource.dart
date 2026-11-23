import '../../../../core/network/api_client.dart';
import '../../domain/repositories/notifications_repository.dart';
import '../models/notificacion_model.dart';

class NotificationsRemoteDataSource {
  NotificationsRemoteDataSource(this._client);

  final ApiClient _client;

  Future<NotificacionesPage> list({int limit = 30}) async {
    final response = await _client.get(
      '/notificaciones',
      queryParameters: {'limit': limit},
    );
    final data = Map<String, dynamic>.from(response as Map);
    final items = data['data'] as List? ?? const [];
    return NotificacionesPage(
      items: items
          .whereType<Map>()
          .map(
            (item) =>
                NotificacionModel.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList(),
      noLeidas: _toInt(data['no_leidas']),
      total: _toInt(data['total']),
    );
  }

  Future<NotificacionModel> markAsRead(int idNotificacion) async {
    final response = await _client.patch(
      '/notificaciones/$idNotificacion/leida',
    );
    return NotificacionModel.fromJson(
      Map<String, dynamic>.from(response as Map),
    );
  }

  Future<int> markAllAsRead() async {
    final response = await _client.patch('/notificaciones/leidas');
    final data = Map<String, dynamic>.from(response as Map);
    return _toInt(data['afectadas']);
  }

  int _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
