import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/paged_result.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/auditoria_remote_datasource.dart';
import '../../data/repositories/auditoria_repository_impl.dart';
import '../../domain/entities/auditoria_evento.dart';
import '../../domain/repositories/auditoria_repository.dart';

final auditoriaRepositoryProvider = Provider<AuditoriaRepository>((ref) {
  return AuditoriaRepositoryImpl(
    AuditoriaRemoteDataSource(ref.watch(apiClientProvider)),
  );
});

final auditoriaProvider =
    AsyncNotifierProvider<AuditoriaNotifier, PagedResult<AuditoriaEvento>>(
      AuditoriaNotifier.new,
    );

/// Estado de la vista de auditoria. Los filtros se conservan entre recargas
/// para que la tabla no "salte" cuando se actualiza una pagina.
class AuditoriaNotifier extends AsyncNotifier<PagedResult<AuditoriaEvento>> {
  FiltrosAuditoria _filtros = const FiltrosAuditoria();

  FiltrosAuditoria get filtros => _filtros;

  bool get cargandoMas => _cargandoMas;
  bool _cargandoMas = false;

  @override
  Future<PagedResult<AuditoriaEvento>> build() => _load(1);

  Future<PagedResult<AuditoriaEvento>> _load(int page) {
    return ref
        .read(auditoriaRepositoryProvider)
        .list(_filtros.copyWith(page: page));
  }

  Future<void> applyFilters(FiltrosAuditoria filtros) async {
    _filtros = filtros;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _load(1));
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(() => _load(1));
  }

  /// Agrega la siguiente pagina al final de la lista. Lanza la excepcion para
  /// que la pagina pueda mostrar un aviso sin reemplazar la informacion actual.
  Future<void> loadMore() async {
    final actual = state.value;
    if (actual == null || !actual.hasMore || _cargandoMas) return;
    _cargandoMas = true;
    try {
      final nextPage = actual.page + 1;
      final siguiente = await _load(nextPage);
      state = AsyncData(
        PagedResult<AuditoriaEvento>(
          data: <AuditoriaEvento>[...actual.data, ...siguiente.data],
          page: siguiente.page,
          limit: siguiente.limit,
          total: siguiente.total,
          totalPages: siguiente.totalPages,
        ),
      );
      _filtros = _filtros.copyWith(page: siguiente.page);
    } finally {
      _cargandoMas = false;
    }
  }
}
