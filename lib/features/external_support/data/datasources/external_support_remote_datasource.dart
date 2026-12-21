import '../../../../core/network/api_client.dart';
import '../../domain/entities/external_support_models.dart';

/// Contrato HTTP para la persistencia remota de soporte externo.
///
/// El backend actual aún no publica estos endpoints, por eso el repositorio que
/// consume esta clase permanece desactivado por defecto. Cuando SQL Server los
/// exponga, basta activar `EXTERNAL_SUPPORT_REMOTE` para usarlos:
///
/// - `GET    /api/soporte-externo`          -> proveedores y escalaciones.
/// - `PUT    /api/soporte-externo`          -> guarda el snapshot completo.
/// - `GET    /api/soporte-externo/bitacora` -> entradas de auditoría local.
/// - `POST   /api/soporte-externo/bitacora` -> agrega una entrada.
class ExternalSupportRemoteDataSource {
  ExternalSupportRemoteDataSource(this._client);

  static const rootPath = '/soporte-externo';
  static const auditPath = '$rootPath/bitacora';

  final ApiClient _client;

  Future<dynamic> load() => _client.get(rootPath);

  Future<dynamic> save(ExternalSupportStoreData store) =>
      _client.put(rootPath, data: store.toJson());

  Future<dynamic> loadAudit() => _client.get(
        auditPath,
        queryParameters: const {'limit': 500},
      );

  Future<dynamic> appendAudit(ExternalSupportAuditEntry entry) =>
      _client.post(auditPath, data: entry.toJson());
}
