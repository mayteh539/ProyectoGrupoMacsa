import '../../../../core/models/paged_result.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/empleado.dart';
import '../models/empleado_model.dart';

class EmpleadosRemoteDataSource {
  EmpleadosRemoteDataSource(this._client);

  final ApiClient _client;

  Future<PagedResult<EmpleadoModel>> list({
    String? search,
    bool? soloIt,
    bool? activo,
    bool? sinUsuario,
    int page = 1,
    int limit = 100,
  }) async {
    final query = <String, dynamic>{'page': page, 'limit': limit};
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    if (soloIt != null) query['solo_it'] = soloIt.toString();
    if (activo != null) query['activo'] = activo.toString();
    if (sinUsuario != null) query['sin_usuario'] = sinUsuario.toString();

    final response = await _client.get('/empleados', queryParameters: query);
    return PagedResult<EmpleadoModel>.fromJson(
      Map<String, dynamic>.from(response as Map),
      EmpleadoModel.fromJson,
    );
  }

  /// Empleados activos sin cuenta, usados por el alta de usuarios.
  Future<List<EmpleadoModel>> listForUser() async {
    final response = await _client.get('/empleados/para-usuario');
    final data = Map<String, dynamic>.from(response as Map);
    final items = data['data'] as List? ?? const [];
    return items
        .whereType<Map>()
        .map((item) => EmpleadoModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<EmpleadoModel> getById(int id) async {
    final response = await _client.get('/empleados/$id');
    final data = Map<String, dynamic>.from(response as Map);
    return EmpleadoModel.fromJson(
      Map<String, dynamic>.from(data['empleado'] as Map),
    );
  }

  Future<EmpleadoModel> create(Map<String, dynamic> payload) async {
    final response = await _client.post('/empleados', data: payload);
    final data = Map<String, dynamic>.from(response as Map);
    return EmpleadoModel.fromJson(
      Map<String, dynamic>.from(data['empleado'] as Map),
    );
  }

  Future<EmpleadoModel> update(int id, Map<String, dynamic> payload) async {
    final response = await _client.patch('/empleados/$id', data: payload);
    final data = Map<String, dynamic>.from(response as Map);
    return EmpleadoModel.fromJson(
      Map<String, dynamic>.from(data['empleado'] as Map),
    );
  }

  Future<void> deactivate(int id) async {
    await _client.delete('/empleados/$id');
  }

  /// Descarga el listado filtrado desde la API. La API registra la auditoría.
  Future<List<int>> exportList({
    required EmpleadoExportFormat formato,
    String? search,
    bool? soloIt,
    bool? activo,
  }) async {
    final query = <String, dynamic>{};
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    if (soloIt != null) query['solo_it'] = soloIt.toString();
    if (activo != null) query['activo'] = activo.toString();

    final path = formato == EmpleadoExportFormat.pdf
        ? '/empleados/exportar-pdf'
        : '/empleados/exportar-xlsx';
    return _client.getBytes(path, queryParameters: query);
  }
}
