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

    // El aviso local de "resuelto" es provisional. Cuando el backend entrega
    // su propia notificacion del mismo ticket se retira para no duplicar la
    // bandeja con dos filas identicas.
    final sinLocal = actual.items
        .where(
          (item) =>
              !(item.idNotificacion < 0 &&
                  item.idTicket != null &&
                  item.idTicket == notificacion.idTicket),
        )
        .toList();
    final localesRetirados = actual.items.length - sinLocal.length;
    final noLeidasRetiradas = actual.items
        .where(
          (item) =>
              item.idNotificacion < 0 &&
              item.idTicket != null &&
              item.idTicket == notificacion.idTicket &&
              !item.leida,
        )
        .length;
    final noLeidas =
        actual.noLeidas -
        noLeidasRetiradas +
        (notificacion.leida ? 0 : 1);

    state = AsyncData(
      actual.copyWith(
        items: [notificacion, ...sinLocal].take(_limit).toList(),
        noLeidas: noLeidas < 0 ? 0 : noLeidas,
        total: actual.total - localesRetirados + 1,
      ),
    );
  }

  int _localResueltoSeq = 0;

  /// Agrega a la bandeja el aviso local de "ticket resuelto" cuando el cliente
  /// detecta el cambio por Socket.io o al refrescar, sin esperar al backend.
  void receiveLocalResolvedTicket({
    required int idTicket,
    required String codigoTicket,
    String? mensaje,
  }) {
    final actual = state.value;
    if (actual == null) return;
    if (actual.items.any((item) => item.idTicket == idTicket && !item.leida)) {
      return;
    }

    final notificacion = NotificacionModel.fromJson({
      'id_notificacion': -1 - _localResueltoSeq++,
      'id_usuario': 0,
      'id_ticket': idTicket,
      'codigo_ticket': codigoTicket,
      'tipo': 'TICKET_RESUELTO',
      'titulo': 'Ticket $codigoTicket resuelto',
      'mensaje':
          mensaje ??
          'El tecnico marco el ticket como resuelto. '
              'Confirma si el problema quedo bien.',
      'leida': false,
      'fecha_creacion': DateTime.now().toIso8601String(),
    });

    state = AsyncData(
      actual.copyWith(
        items: [notificacion, ...actual.items].take(_limit).toList(),
        noLeidas: actual.noLeidas + 1,
        total: actual.total + 1,
      ),
    );
  }
}
