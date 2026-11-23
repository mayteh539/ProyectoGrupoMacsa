import '../../../../core/models/paged_result.dart';
import '../../domain/entities/equipo.dart';
import '../../domain/repositories/assets_repository.dart';
import '../datasources/assets_remote_datasource.dart';

class AssetsRepositoryImpl implements AssetsRepository {
  AssetsRepositoryImpl(this._remote);

  final AssetsRemoteDataSource _remote;

  @override
  Future<PagedResult<Equipo>> list({
    String? search,
    int? idDepartamento,
    int page = 1,
    int limit = 100,
  }) {
    return _remote.list(
      search: search,
      idDepartamento: idDepartamento,
      page: page,
      limit: limit,
    );
  }

  @override
  Future<List<Equipo>> listForTickets() => _remote.listForTickets();

  @override
  Future<Equipo> getById(int id) => _remote.getById(id);

  @override
  Future<List<EquipoHistorial>> getHistory(int id) => _remote.getHistory(id);

  @override
  Future<List<Departamento>> getDepartamentos() => _remote.getDepartamentos();

  @override
  Future<Equipo> create(Map<String, dynamic> payload) =>
      _remote.create(payload);

  @override
  Future<Equipo> update(int id, Map<String, dynamic> payload) =>
      _remote.update(id, payload);

  @override
  Future<void> delete(int id) => _remote.delete(id);
}
