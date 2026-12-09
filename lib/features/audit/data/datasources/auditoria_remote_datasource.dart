import 'package:intl/intl.dart';

import '../../../../core/models/paged_result.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/repositories/auditoria_repository.dart';
import '../models/auditoria_evento_model.dart';

class AuditoriaRemoteDataSource {
  AuditoriaRemoteDataSource(this._client);

  final ApiClient _client;

  Future<PagedResult<AuditoriaEventoModel>> list(
    FiltrosAuditoria filtros,
  ) async {
    final query = <String, dynamic>{
      'page': filtros.page,
      'limit': filtros.limit,
    };

    void agregar(String clave, String? valor) {
      final texto = valor?.trim();
      if (texto != null && texto.isNotEmpty) query[clave] = texto;
    }

    agregar('search', filtros.search);
    agregar('entidad', filtros.entidad);
    agregar('accion', filtros.accion);
    agregar('rol', filtros.rol);
    agregar('id_usuario_actor', filtros.idUsuarioActor);
    if (filtros.desde != null) {
      query['desde'] = DateFormat('yyyy-MM-dd').format(filtros.desde!);
    }
    if (filtros.hasta != null) {
      query['hasta'] = DateFormat('yyyy-MM-dd').format(filtros.hasta!);
    }
    if (filtros.soloEliminaciones) query['solo_eliminaciones'] = 'true';

    final response = await _client.get('/auditoria', queryParameters: query);
    return PagedResult<AuditoriaEventoModel>.fromJson(
      Map<String, dynamic>.from(response as Map),
      AuditoriaEventoModel.fromJson,
    );
  }
}
