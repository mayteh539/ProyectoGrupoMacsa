import '../datasources/external_support_remote_datasource.dart';
import '../../domain/entities/external_support_models.dart';

/// Adaptador entre la API/SQL Server y los modelos de dominio.
///
/// Todas las fechas viajan como ISO naive de hora Honduras (UTC-6), el mismo
/// formato que usa el almacenamiento local, para evitar desplazamientos de
/// seis horas al volver a leer los datos.
class ExternalSupportRemoteRepository {
  ExternalSupportRemoteRepository(this._dataSource);

  final ExternalSupportRemoteDataSource _dataSource;

  Future<ExternalSupportStoreData> load() async {
    final raw = await _dataSource.load();
    return ExternalSupportStoreData.fromApiPayload(raw);
  }

  Future<void> save(ExternalSupportStoreData store) async {
    await _dataSource.save(store);
  }

  Future<List<ExternalSupportAuditEntry>> loadAudit() async {
    final raw = await _dataSource.loadAudit();
    return ExternalSupportAuditEntry.decodeList(raw);
  }

  Future<void> appendAudit(ExternalSupportAuditEntry entry) async {
    await _dataSource.appendAudit(entry);
  }
}
