import '../../../../core/models/paged_result.dart';
import '../../../../core/network/api_client.dart';
import '../../../tickets/data/models/ticket_models.dart';
import '../../../tickets/domain/entities/ticket.dart';
import '../../domain/entities/report_models.dart';
import '../models/report_models.dart';

class ReportsRemoteDataSource {
  ReportsRemoteDataSource(this._client);

  final ApiClient _client;

  Future<DashboardSummaryModel> getDashboard() async {
    final response = await _client.get('/reportes/dashboard');
    final data = Map<String, dynamic>.from(response as Map);
    return DashboardSummaryModel.fromJson(
      Map<String, dynamic>.from(data['data'] as Map),
    );
  }

  Future<List<CountByKeyModel>> _countList(String path) async {
    final response = await _client.get(path);
    final data = Map<String, dynamic>.from(response as Map);
    final list = data['data'] as List? ?? const [];
    return list
        .whereType<Map>()
        .map(
          (item) => CountByKeyModel.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Future<List<CountByKeyModel>> getByStatus() =>
      _countList('/reportes/por-estado');

  Future<List<CountByKeyModel>> getByPriority() =>
      _countList('/reportes/por-prioridad');

  Future<List<CountByKeyModel>> getByCategory() =>
      _countList('/reportes/por-categoria');

  Future<List<CountByKeyModel>> getByDepartment() =>
      _countList('/reportes/por-departamento');

  Future<List<TopEquipmentModel>> getTopEquipment({int limit = 10}) async {
    final response = await _client.get(
      '/reportes/top-equipos',
      queryParameters: {'limit': limit},
    );
    final data = Map<String, dynamic>.from(response as Map);
    final list = data['data'] as List? ?? const [];
    return list
        .whereType<Map>()
        .map(
          (item) => TopEquipmentModel.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Future<List<TopRequesterModel>> getTopRequesters({int limit = 10}) async {
    final response = await _client.get(
      '/reportes/top-solicitantes',
      queryParameters: {'limit': limit},
    );
    final data = Map<String, dynamic>.from(response as Map);
    final list = data['data'] as List? ?? const [];
    return list
        .whereType<Map>()
        .map(
          (item) => TopRequesterModel.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Future<List<ResolutionTimeModel>> getResolutionTimes() async {
    final response = await _client.get('/reportes/tiempos-resolucion');
    final data = Map<String, dynamic>.from(response as Map);
    final list = data['data'] as List? ?? const [];
    return list
        .whereType<Map>()
        .map(
          (item) =>
              ResolutionTimeModel.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Future<SatisfactionSummaryModel> getSatisfaction() async {
    final response = await _client.get('/reportes/satisfaccion');
    final data = Map<String, dynamic>.from(response as Map);
    return SatisfactionSummaryModel.fromJson(
      Map<String, dynamic>.from(data['data'] as Map),
    );
  }

  Future<List<TrendPointModel>> getTrend({int days = 30}) async {
    final response = await _client.get(
      '/reportes/tendencia',
      queryParameters: {'dias': days},
    );
    final data = Map<String, dynamic>.from(response as Map);
    final list = data['data'] as List? ?? const [];
    return list
        .whereType<Map>()
        .map(
          (item) => TrendPointModel.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  /// Trae todos los tickets que cumplen los filtros del informe.
  Future<List<Ticket>> getTicketsForReport(ReportFilter filter) =>
      _getTickets(filter);

  /// Consulta ligera del centro de mando: solo rango de fechas y departamento.
  /// En vivo deja `desde/hasta` en null para no enviar filtros de fecha. No
  /// aplica estado/prioridad porque el Dashboard calcula todo del mismo conjunto.
  Future<List<Ticket>> getTicketsForDashboard({
    DateTime? desde,
    DateTime? hasta,
    int? idDepartamento,
  }) {
    return _getTickets(
      ReportFilter(desde: desde, hasta: hasta, idDepartamento: idDepartamento),
    );
  }

  /// El endpoint `/tickets` acepta estado, prioridad, tecnico, fechas y
  /// departamento. El filtro por id se repite en cliente como red de seguridad.
  Future<List<Ticket>> _getTickets(ReportFilter filter) async {
    final filtrosServidor = filter.toQueryParameters();
    final tickets = <Ticket>[];
    const pageSize = 100;
    const maxPages = 50;
    var page = 1;
    var totalPages = 1;

    do {
      final query = <String, dynamic>{
        ...filtrosServidor,
        'page': page,
        'limit': pageSize,
      };
      final response = await _client.get('/tickets', queryParameters: query);
      final result = PagedResult<TicketModel>.fromJson(
        Map<String, dynamic>.from(response as Map),
        TicketModel.fromJson,
      );
      for (final ticket in result.data) {
        if (filter.idDepartamento == null ||
            ticket.idDepartamento == filter.idDepartamento) {
          tickets.add(ticket);
        }
      }
      totalPages = result.totalPages;
      page++;
    } while (page <= totalPages && page <= maxPages);

    return tickets;
  }

  /// Informe general en CSV generado por la API (solo ADMIN_IT).
  Future<List<int>> exportCsv() => _client.getBytes('/reportes/exportar-csv');

  /// Registra en Auditoria una descarga generada en el cliente.
  Future<void> registerExport({
    required String formato,
    required int total,
    String? filtros,
  }) async {
    await _client.post(
      '/reportes/exportacion',
      data: {
        'formato': formato,
        'total': total,
        if (filtros != null && filtros.trim().isNotEmpty)
          'filtros': filtros.trim(),
      },
    );
  }
}
