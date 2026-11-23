import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/notifications_remote_datasource.dart';
import '../../data/models/notificacion_model.dart';
import '../../data/repositories/notifications_repository_impl.dart';
import '../../domain/entities/notificacion.dart';
import '../../domain/repositories/notifications_repository.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>((
  ref,
) {
  return NotificationsRepositoryImpl(
    NotificationsRemoteDataSource(ref.watch(apiClientProvider)),
  );
});

class NotificationsState {
  const NotificationsState({
    required this.items,
    required this.noLeidas,
    required this.total,
  });

  final List<Notificacion> items;
  final int noLeidas;
  final int total;

  NotificationsState copyWith({
    List<Notificacion>? items,
    int? noLeidas,
    int? total,
  }) {
    return NotificationsState(
      items: items ?? this.items,
      noLeidas: noLeidas ?? this.noLeidas,
      total: total ?? this.total,
    );
  }
}

final notificationsProvider =
    AsyncNotifierProvider<NotificationsNotifier, NotificationsState>(
      NotificationsNotifier.new,
    );

class NotificationsNotifier extends AsyncNotifier<NotificationsState> {
  static const int _limit = 30;

  @override
  Future<NotificationsState> build() async {
    final page = await ref
        .read(notificationsRepositoryProvider)
        .list(limit: _limit);
    return NotificationsState(
      items: page.items,
      noLeidas: page.noLeidas,
      total: page.total,
    );
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(build);
  }

  Future<void> markAsRead(int idNotificacion) async {
    final actual = state.value;
    if (actual == null) return;

    state = AsyncData(
      actual.copyWith(
        items: [
          for (final item in actual.items)
            if (item.idNotificacion == idNotificacion)
              NotificacionModel.fromJson({
                'id_notificacion': item.idNotificacion,
                'id_usuario': item.idUsuario,
                'id_ticket': item.idTicket,
                'codigo_ticket': item.codigoTicket,
                'tipo': item.tipo,
                'titulo': item.titulo,
                'mensaje': item.mensaje,
                'leida': true,
                'fecha_creacion': item.fechaCreacion,
                'fecha_lectura': DateTime.now().toIso8601String(),
              })
            else
              item,
        ],
        noLeidas: actual.noLeidas > 0 ? actual.noLeidas - 1 : 0,
      ),
    );

    try {
      await ref
          .read(notificationsRepositoryProvider)
          .markAsRead(idNotificacion);
    } catch (_) {
      await refresh();
    }
  }

  Future<void> markAllAsRead() async {
    final actual = state.value;
    if (actual == null) return;

    state = AsyncData(
      actual.copyWith(
        items: [
          for (final item in actual.items)
            if (!item.leida)
              NotificacionModel.fromJson({
                'id_notificacion': item.idNotificacion,
                'id_usuario': item.idUsuario,
                'id_ticket': item.idTicket,
                'codigo_ticket': item.codigoTicket,
                'tipo': item.tipo,
                'titulo': item.titulo,
                'mensaje': item.mensaje,
                'leida': true,
                'fecha_creacion': item.fechaCreacion,
                'fecha_lectura': DateTime.now().toIso8601String(),
              })
            else
              item,
        ],
        noLeidas: 0,
      ),
    );

    try {
      await ref.read(notificationsRepositoryProvider).markAllAsRead();
    } catch (_) {
      await refresh();
    }
  }

  /// Incorpora una notificacion recibida por Socket.io sin esperar al refresco.
  void receive(Map<String, dynamic> payload) {
    final notificacion = NotificacionModel.fromJson(payload);
    final actual = state.value;
    if (actual == null) {
      ref.invalidateSelf();
      return;
    }
    if (actual.items.any(
      (item) => item.idNotificacion == notificacion.idNotificacion,
    )) {
      return;
    }

    state = AsyncData(
      actual.copyWith(
        items: [notificacion, ...actual.items].take(_limit).toList(),
        noLeidas: actual.noLeidas + (notificacion.leida ? 0 : 1),
        total: actual.total + 1,
      ),
    );
  }
}
