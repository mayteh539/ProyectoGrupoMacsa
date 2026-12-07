import '../../../../core/models/paged_result.dart';
import '../../domain/entities/auditoria_evento.dart';
import '../../domain/repositories/auditoria_repository.dart';
import '../datasources/auditoria_remote_datasource.dart';

class AuditoriaRepositoryImpl implements AuditoriaRepository {
  AuditoriaRepositoryImpl(this._remote);

  final AuditoriaRemoteDataSource _remote;

  @override
  Future<PagedResult<AuditoriaEvento>> list(FiltrosAuditoria filtros) =>
      _remote.list(filtros);
}
