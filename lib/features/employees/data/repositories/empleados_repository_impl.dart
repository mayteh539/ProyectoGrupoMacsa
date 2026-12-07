import '../../domain/entities/empleado.dart';
import '../../domain/repositories/empleados_repository.dart';
import '../datasources/empleados_remote_datasource.dart';

class EmpleadosRepositoryImpl implements EmpleadosRepository {
  EmpleadosRepositoryImpl(this._remote);

  final EmpleadosRemoteDataSource _remote;

  @override
  Future<List<Empleado>> list({
    String? search,
    bool? soloIt,
    bool? activo,
    int page = 1,
    int limit = 100,
  }) async {
    final result = await _remote.list(
      search: search,
      soloIt: soloIt,
      activo: activo,
      page: page,
      limit: limit,
    );
    return result.data;
  }

  @override
  Future<List<Empleado>> listForUser() => _remote.listForUser();

  @override
  Future<Empleado> getById(int id) => _remote.getById(id);

  @override
  Future<Empleado> create(Map<String, dynamic> payload) =>
      _remote.create(payload);

  @override
  Future<Empleado> update(int id, Map<String, dynamic> payload) =>
      _remote.update(id, payload);

  @override
  Future<void> deactivate(int id) => _remote.deactivate(id);

  @override
  Future<List<int>> exportList({
    required EmpleadoExportFormat formato,
    String? search,
    bool? soloIt,
    bool? activo,
  }) {
    return _remote.exportList(
      formato: formato,
      search: search,
      soloIt: soloIt,
      activo: activo,
    );
  }
}
