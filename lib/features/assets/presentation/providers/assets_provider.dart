import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/assets_remote_datasource.dart';
import '../../data/repositories/assets_repository_impl.dart';
import '../../domain/entities/equipo.dart';
import '../../domain/repositories/assets_repository.dart';

final assetsRepositoryProvider = Provider<AssetsRepository>((ref) {
  return AssetsRepositoryImpl(
    AssetsRemoteDataSource(ref.watch(apiClientProvider)),
  );
});

final assetsProvider = AsyncNotifierProvider<AssetsNotifier, List<Equipo>>(
  AssetsNotifier.new,
);

class AssetsNotifier extends AsyncNotifier<List<Equipo>> {
  String _search = '';
  int? _idDepartamento;

  int? get idDepartamento => _idDepartamento;

  @override
  Future<List<Equipo>> build() => _load();

  Future<List<Equipo>> _load() async {
    final result = await ref
        .read(assetsRepositoryProvider)
        .list(search: _search, idDepartamento: _idDepartamento, limit: 100);
    return result.data;
  }

  Future<void> search(String value) async {
    _search = value;
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  Future<void> filterByDepartment(int? idDepartamento) async {
    _idDepartamento = idDepartamento;
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_load);
  }

  Future<Equipo> create(Map<String, dynamic> payload) async {
    final equipo = await ref.read(assetsRepositoryProvider).create(payload);
    state = await AsyncValue.guard(_load);
    return equipo;
  }

  Future<Equipo> updateAsset(int id, Map<String, dynamic> payload) async {
    final equipo = await ref.read(assetsRepositoryProvider).update(id, payload);
    state = await AsyncValue.guard(_load);
    ref.invalidate(assetDetailProvider(id));
    ref.invalidate(assetHistoryProvider(id));
    return equipo;
  }

  Future<void> deleteAsset(int id) async {
    await ref.read(assetsRepositoryProvider).delete(id);
    state = await AsyncValue.guard(_load);
  }
}

/// Equipos activos para el formulario de tickets (sin exponer el inventario).
final equiposParaTicketProvider = FutureProvider<List<Equipo>>((ref) {
  return ref.watch(assetsRepositoryProvider).listForTickets();
});

final assetDetailProvider = FutureProvider.family<Equipo, int>((ref, id) {
  return ref.watch(assetsRepositoryProvider).getById(id);
});

final assetHistoryProvider = FutureProvider.family<List<EquipoHistorial>, int>((
  ref,
  id,
) {
  return ref.watch(assetsRepositoryProvider).getHistory(id);
});

final departamentosProvider = FutureProvider<List<Departamento>>((ref) {
  return ref.watch(assetsRepositoryProvider).getDepartamentos();
});
