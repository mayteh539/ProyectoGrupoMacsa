import '../../../../core/network/api_client.dart';
import '../../domain/entities/rol_usuario.dart';
import '../models/usuario_admin_model.dart';

class UsersRemoteDataSource {
  UsersRemoteDataSource(this._client);

  final ApiClient _client;

  Future<List<UsuarioAdminModel>> list({String? search}) async {
    final query = <String, dynamic>{'limit': 100};
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    final response = await _client.get('/usuarios', queryParameters: query);
    final data = Map<String, dynamic>.from(response as Map);
    final items = data['data'] as List? ?? const [];
    return items
        .whereType<Map>()
        .map(
          (item) => UsuarioAdminModel.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Future<List<RolUsuario>> roles() async {
    final response = await _client.get('/usuarios/roles');
    final data = Map<String, dynamic>.from(response as Map);
    final items = data['data'] as List? ?? const [];
    return items.whereType<Map>().map((item) {
      final json = Map<String, dynamic>.from(item);
      return RolUsuario(
        idRol: json['id_rol'] is int
            ? json['id_rol'] as int
            : int.tryParse(json['id_rol']?.toString() ?? '') ?? 0,
        nombre: json['nombre_rol'] as String? ?? '',
        descripcion: json['descripcion'] as String?,
      );
    }).toList();
  }

  Future<UsuarioAdminModel> create(Map<String, dynamic> payload) async {
    final response = await _client.post('/usuarios', data: payload);
    final data = Map<String, dynamic>.from(response as Map);
    return UsuarioAdminModel.fromJson(
      Map<String, dynamic>.from(data['user'] as Map),
    );
  }

  Future<UsuarioAdminModel> update(int id, Map<String, dynamic> payload) async {
    final response = await _client.patch('/usuarios/$id', data: payload);
    final data = Map<String, dynamic>.from(response as Map);
    return UsuarioAdminModel.fromJson(
      Map<String, dynamic>.from(data['user'] as Map),
    );
  }
}
