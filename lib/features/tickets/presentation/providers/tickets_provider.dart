import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/upload_file.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../auth/domain/entities/usuario.dart';
import '../../data/datasources/tickets_remote_datasource.dart';
import '../../data/repositories/tickets_repository_impl.dart';
import '../../domain/entities/categoria.dart';
import '../../domain/entities/system_activity.dart';
import '../../domain/entities/ticket.dart';
import '../../domain/repositories/tickets_repository.dart';

final ticketsRepositoryProvider = Provider<TicketsRepository>((ref) {
  return TicketsRepositoryImpl(
    TicketsRemoteDataSource(ref.watch(apiClientProvider)),
  );
});

/// Opciones del unico filtro desplegable del tablero de Tickets.
/// El backend sigue recibiendo estados concretos; el agrupamiento se aplica
/// en cliente para no depender de valores especiales en la API.
enum TicketBoardFilter {
  todos('Todos'),
  pendiente('Pendiente'),
  enProceso('En proceso'),
  resuelto('Resuelto'),
  cancelado('Cancelado'),
  terminados('Terminados');

  const TicketBoardFilter(this.label);

  final String label;

  bool matches(Ticket ticket) => switch (this) {
    TicketBoardFilter.todos => true,
    TicketBoardFilter.pendiente => _pendientesEstados.contains(ticket.estado),
    TicketBoardFilter.enProceso => ticket.estado == 'EN_PROCESO',
    TicketBoardFilter.resuelto => _resueltosEstados.contains(ticket.estado),
    TicketBoardFilter.cancelado => ticket.estado == 'CANCELADO',
    TicketBoardFilter.terminados => _terminadosEstados.contains(ticket.estado),
  };
}

const _pendientesEstados = <String>{'ABIERTO', 'ASIGNADO'};
const _resueltosEstados = <String>{'RESUELTO', 'CERRADO'};
const _terminadosEstados = <String>{'RESUELTO', 'CERRADO', 'CANCELADO'};

final ticketBoardFilterProvider =
    NotifierProvider<TicketBoardFilterNotifier, TicketBoardFilter>(
      TicketBoardFilterNotifier.new,
    );

class TicketBoardFilterNotifier extends Notifier<TicketBoardFilter> {
  @override
  TicketBoardFilter build() => TicketBoardFilter.todos;

  void select(TicketBoardFilter filter) => state = filter;
}

final ticketFilterProvider =
    NotifierProvider<TicketFilterNotifier, TicketFilter>(
      TicketFilterNotifier.new,
    );

class TicketFilterNotifier extends Notifier<TicketFilter> {
  @override
  TicketFilter build() => const TicketFilter();

  void setEstado(String? estado) {
    state = estado == null
        ? state.copyWith(clearEstado: true)
        : state.copyWith(estado: estado);
  }

  void setPrioridad(String? prioridad) {
    state = prioridad == null
        ? state.copyWith(clearPrioridad: true)
        : state.copyWith(prioridad: prioridad);
  }

  void setSearch(String search) {
    state = state.copyWith(search: search);
  }

  void reset() {
    state = const TicketFilter();
  }
}

class TicketsPageData {
  const TicketsPageData({
    required this.items,
    required this.page,
    required this.totalPages,
    required this.total,
  });

  final List<Ticket> items;
  final int page;
  final int totalPages;
  final int total;

  bool get hasMore => page < totalPages;

  TicketsPageData copyWith({
    List<Ticket>? items,
    int? page,
    int? totalPages,
    int? total,
  }) {
    return TicketsPageData(
      items: items ?? this.items,
      page: page ?? this.page,
      totalPages: totalPages ?? this.totalPages,
      total: total ?? this.total,
    );
  }
}

final ticketsProvider = AsyncNotifierProvider<TicketsNotifier, TicketsPageData>(
  TicketsNotifier.new,
);

class TicketsNotifier extends AsyncNotifier<TicketsPageData> {
  static const int _pageSize = 20;

  TicketFilter _filterSinEstado() =>
      ref.read(ticketFilterProvider).copyWith(clearEstado: true);

  List<Ticket> _aplicarFiltro(List<Ticket> items, TicketBoardFilter filter) =>
      items.where(filter.matches).toList();

  @override
  Future<TicketsPageData> build() async {
    final filter = ref.watch(ticketFilterProvider).copyWith(clearEstado: true);
    final boardFilter = ref.watch(ticketBoardFilterProvider);
    final result = await ref
        .read(ticketsRepositoryProvider)
        .list(filter: filter, page: 1, limit: _pageSize);
    final items = _aplicarFiltro(result.data, boardFilter);

    return TicketsPageData(
      items: items,
      page: result.page,
      totalPages: result.totalPages,
      total: items.length,
    );
  }

  Future<void> refresh() async {
    final filter = _filterSinEstado();
    final boardFilter = ref.read(ticketBoardFilterProvider);
    final result = await ref
        .read(ticketsRepositoryProvider)
        .list(filter: filter, page: 1, limit: _pageSize);
    final items = _aplicarFiltro(result.data, boardFilter);

    state = AsyncData(
      TicketsPageData(
        items: items,
        page: result.page,
        totalPages: result.totalPages,
        total: items.length,
      ),
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore) return;

    final result = await ref
        .read(ticketsRepositoryProvider)
        .list(
          filter: _filterSinEstado(),
          page: current.page + 1,
          limit: _pageSize,
        );
    final items = _aplicarFiltro(
      result.data,
      ref.read(ticketBoardFilterProvider),
    );

    state = AsyncData(
      current.copyWith(
        items: [...current.items, ...items],
        page: result.page,
        totalPages: result.totalPages,
        total: current.items.length + items.length,
      ),
    );
  }
}

final ticketDetailProvider = FutureProvider.autoDispose
    .family<TicketDetail, Object>((ref, idOrFolio) {
      return ref
          .watch(ticketsRepositoryProvider)
          .getDetail(idOrFolio)
          .timeout(
            const Duration(seconds: 12),
            onTimeout: () => throw const ApiException(
              'El servidor tardo demasiado en responder. Por favor intente de nuevo.',
            ),
          );
    });

final ticketSummaryProvider = FutureProvider<TicketSummary>((ref) {
  return ref.watch(ticketsRepositoryProvider).getSummary();
});

/// Ultima actualizacion del sistema, del ultimo reporte y de Administracion.
final systemActivityProvider = FutureProvider<SystemActivity>((ref) {
  return ref.watch(ticketsRepositoryProvider).getActivity();
});

final categoriasProvider = FutureProvider<List<Categoria>>((ref) {
  return ref.watch(ticketsRepositoryProvider).getCategorias();
});

final techniciansProvider = FutureProvider<List<Usuario>>((ref) {
  return ref.watch(ticketsRepositoryProvider).getTechnicians();
});

/// Acciones sobre tickets. Tras cada accion refresca los datos derivados.
class TicketActions {
  TicketActions(this._ref);

  final Ref _ref;

  TicketsRepository get _repository => _ref.read(ticketsRepositoryProvider);

  void _invalidate(int id) {
    _ref.invalidate(ticketDetailProvider(id));
    _ref.invalidate(ticketsProvider);
    _ref.invalidate(ticketSummaryProvider);
  }

  Future<TicketDetail> assign(
    int id,
    int idTecnico, {
    String? observacion,
  }) async {
    final detail = await _repository.assign(
      id,
      idTecnico,
      observacion: observacion,
    );
    _invalidate(id);
    return detail;
  }

  Future<TicketDetail> changeStatus(
    int id,
    String estado, {
    String? observacion,
  }) async {
    final detail = await _repository.changeStatus(
      id,
      estado,
      observacion: observacion,
    );
    _invalidate(id);
    return detail;
  }

  Future<TicketDetail> addNote(int id, String observacion) async {
    final detail = await _repository.addNote(id, observacion);
    _invalidate(id);
    return detail;
  }

  Future<TicketDetail> addAttachment(int id, UploadFile imagen) async {
    final detail = await _repository.addAttachment(id, imagen);
    _invalidate(id);
    return detail;
  }

  Future<TicketDetail> pause(int id, String motivo) async {
    final detail = await _repository.pause(id, motivo);
    _invalidate(id);
    return detail;
  }

  Future<TicketDetail> resume(int id, {String? observacion}) async {
    final detail = await _repository.resume(id, observacion: observacion);
    _invalidate(id);
    return detail;
  }

  Future<TicketDetail> registerConformity(
    int id,
    String conformidad, {
    String? motivo,
  }) async {
    final detail = await _repository.registerConformity(
      id,
      conformidad,
      motivo: motivo,
    );
    _invalidate(id);
    return detail;
  }
}

final ticketActionsProvider = Provider<TicketActions>(
  (ref) => TicketActions(ref),
);
