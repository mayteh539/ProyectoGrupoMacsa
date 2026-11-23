import '../../../../core/models/paged_result.dart';
import '../entities/equipo.dart';

abstract class AssetsRepository {
  Future<PagedResult<Equipo>> list({
    String? search,
    int? idDepartamento,
    int page = 1,
    int limit = 100,
  });

  /// Equipos activos para el selector del formulario de tickets.
  Future<List<Equipo>> listForTickets();

  Future<Equipo> getById(int id);

  Future<List<EquipoHistorial>> getHistory(int id);

  Future<List<Departamento>> getDepartamentos();

  Future<Equipo> create(Map<String, dynamic> payload);

  Future<Equipo> update(int id, Map<String, dynamic> payload);

  Future<void> delete(int id);
}
