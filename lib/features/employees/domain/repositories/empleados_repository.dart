import '../entities/empleado.dart';

abstract class EmpleadosRepository {
  Future<List<Empleado>> list({
    String? search,
    bool? soloIt,
    bool? activo,
    int page,
    int limit,
  });

  Future<List<Empleado>> listForUser();

  Future<Empleado> getById(int id);

  Future<Empleado> create(Map<String, dynamic> payload);

  Future<Empleado> update(int id, Map<String, dynamic> payload);

  Future<void> deactivate(int id);

  Future<List<int>> exportList({
    required EmpleadoExportFormat formato,
    String? search,
    bool? soloIt,
    bool? activo,
  });
}
