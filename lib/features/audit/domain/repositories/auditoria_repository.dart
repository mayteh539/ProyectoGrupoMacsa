import '../../../../core/models/paged_result.dart';
import '../entities/auditoria_evento.dart';

/// Filtros soportados por `GET /api/auditoria`.
class FiltrosAuditoria {
  const FiltrosAuditoria({
    this.search,
    this.entidad,
    this.accion,
    this.rol,
    this.idUsuarioActor,
    this.desde,
    this.hasta,
    this.soloEliminaciones = false,
    this.page = 1,
    this.limit = 40,
  });

  final String? search;
  final String? entidad;
  final String? accion;
  final String? rol;
  final String? idUsuarioActor;
  final DateTime? desde;
  final DateTime? hasta;
  final bool soloEliminaciones;
  final int page;
  final int limit;

  FiltrosAuditoria copyWith({
    String? search,
    String? entidad,
    String? accion,
    String? rol,
    String? idUsuarioActor,
    DateTime? desde,
    DateTime? hasta,
    bool? soloEliminaciones,
    int? page,
    int? limit,
  }) {
    return FiltrosAuditoria(
      search: search ?? this.search,
      entidad: entidad ?? this.entidad,
      accion: accion ?? this.accion,
      rol: rol ?? this.rol,
      idUsuarioActor: idUsuarioActor ?? this.idUsuarioActor,
      desde: desde ?? this.desde,
      hasta: hasta ?? this.hasta,
      soloEliminaciones: soloEliminaciones ?? this.soloEliminaciones,
      page: page ?? this.page,
      limit: limit ?? this.limit,
    );
  }
}

abstract class AuditoriaRepository {
  Future<PagedResult<AuditoriaEvento>> list(FiltrosAuditoria filtros);
}
