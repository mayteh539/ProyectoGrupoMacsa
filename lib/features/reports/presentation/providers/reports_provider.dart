import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../external_support/presentation/providers/external_support_provider.dart';
import '../../../tickets/domain/entities/ticket.dart';
import '../../data/datasources/reports_remote_datasource.dart';
import '../../data/repositories/reports_repository_impl.dart';
import '../../domain/entities/dashboard_snapshot.dart';
import '../../domain/entities/report_models.dart';
import '../../domain/repositories/reports_repository.dart';

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  return ReportsRepositoryImpl(
    ReportsRemoteDataSource(ref.watch(apiClientProvider)),
  );
});

final dashboardProvider = FutureProvider<DashboardSummary>((ref) {
  return ref.watch(reportsRepositoryProvider).getDashboard();
});

/// Filtros rapidos del centro de mando. Son independientes de los de Reportes.
final dashboardFilterProvider =
    NotifierProvider<DashboardFilterNotifier, DashboardFilterState>(
      DashboardFilterNotifier.new,
    );

class DashboardFilterNotifier extends Notifier<DashboardFilterState> {
  @override
  DashboardFilterState build() => const DashboardFilterState();

  void setPeriod(DashboardPeriod period) =>
      state = state.copyWith(period: period);

  void setDepartamento({int? id, String? nombre}) {
    if (id == null && (nombre == null || nombre.trim().isEmpty)) {
      state = state.copyWith(clearDepartamento: true);
      return;
    }
    state = state.copyWith(idDepartamento: id, departamentoNombre: nombre);
  }
}

/// Consulta del centro de mando. Depende de los filtros rapidos, asi que
/// cambiar de periodo o de departamento vuelve a pedir los tickets a la API
/// con el rango de fechas ya resuelto. En vivo no envia `desde/hasta`, por lo
/// que SQL solo aplica `1 = 1` (mas el departamento) y muestra el estado
/// actual sin recortar por rango historico.
final dashboardTicketsProvider = FutureProvider<List<Ticket>>((ref) {
  final filter = ref.watch(dashboardFilterProvider);
  final ahora = DateTime.now();
  final desde = filter.period.startOfOrNull(ahora);
  return ref
      .watch(reportsRepositoryProvider)
      .getTicketsForDashboard(
        desde: desde,
        hasta: desde == null ? null : ahora,
        idDepartamento: filter.idDepartamento,
      );
});

/// Derivacion sincronica: cualquier cambio de filtro recalcula al instante
/// todas las metricas y graficos sin mezclarlos con la vista de Reportes.
final dashboardSnapshotProvider = Provider<AsyncValue<DashboardSnapshot>>((
  ref,
) {
  final filter = ref.watch(dashboardFilterProvider);
  final escalaciones =
      ref.watch(externalSupportProvider).value?.escalations ?? const [];
  return ref.watch(dashboardTicketsProvider).whenData((tickets) {
    final ahora = DateTime.now();
    final desde = filter.period.startOfOrNull(ahora);
    return DashboardSnapshot.fromTickets(
      tickets,
      desde: desde,
      hasta: desde == null ? null : ahora,
      period: filter.period,
      idDepartamento: filter.idDepartamento,
      departamentoNombre: filter.departamentoNombre,
      escalaciones: escalaciones,
    );
  });
});

final trendProvider = FutureProvider.family<List<TrendPoint>, int>((ref, days) {
  return ref.watch(reportsRepositoryProvider).getTrend(days: days);
});

final ticketsByStatusProvider = FutureProvider<List<CountByKey>>((ref) {
  return ref.watch(reportsRepositoryProvider).getByStatus();
});

final ticketsByPriorityProvider = FutureProvider<List<CountByKey>>((ref) {
  return ref.watch(reportsRepositoryProvider).getByPriority();
});

final ticketsByCategoryProvider = FutureProvider<List<CountByKey>>((ref) {
  return ref.watch(reportsRepositoryProvider).getByCategory();
});

final ticketsByDepartmentProvider = FutureProvider<List<CountByKey>>((ref) {
  return ref.watch(reportsRepositoryProvider).getByDepartment();
});

final topEquipmentProvider = FutureProvider<List<TopEquipment>>((ref) {
  return ref.watch(reportsRepositoryProvider).getTopEquipment(limit: 10);
});

final topRequestersProvider = FutureProvider<List<TopRequester>>((ref) {
  return ref.watch(reportsRepositoryProvider).getTopRequesters(limit: 10);
});

final resolutionTimesProvider = FutureProvider<List<ResolutionTime>>((ref) {
  return ref.watch(reportsRepositoryProvider).getResolutionTimes();
});

final satisfactionProvider = FutureProvider<SatisfactionSummary>((ref) {
  return ref.watch(reportsRepositoryProvider).getSatisfaction();
});

/// Estado de los filtros del modulo de Reportes (independiente de Tickets).
final reportFilterProvider =
    NotifierProvider<ReportFilterNotifier, ReportFilter>(
      ReportFilterNotifier.new,
    );

class ReportFilterNotifier extends Notifier<ReportFilter> {
  @override
  ReportFilter build() => const ReportFilter();

  void setDesde(DateTime value) =>
      state = state.copyWith(desde: value, clearDesde: false);

  void setHasta(DateTime value) =>
      state = state.copyWith(hasta: value, clearHasta: false);

  void clearDesde() => state = state.copyWith(clearDesde: true);

  void clearHasta() => state = state.copyWith(clearHasta: true);

  void clearFechas() =>
      state = state.copyWith(clearDesde: true, clearHasta: true);

  void setEstado(String? value) => state = value == null
      ? state.copyWith(clearEstado: true)
      : state.copyWith(estado: value);

  void setPrioridad(String? value) => state = value == null
      ? state.copyWith(clearPrioridad: true)
      : state.copyWith(prioridad: value);

  void setDepartamento(int? id, String? nombre) => state = id == null
      ? state.copyWith(clearDepartamento: true)
      : state.copyWith(
          idDepartamento: id,
          departamentoNombre: nombre,
          clearDepartamento: false,
        );

  void setTecnico(int? id, String? nombre) => state = id == null
      ? state.copyWith(clearTecnico: true)
      : state.copyWith(
          idTecnico: id,
          tecnicoNombre: nombre,
          clearTecnico: false,
        );

  void reset() => state = const ReportFilter();
}

/// Tickets filtrados. Se vuelve a ejecutar automaticamente cuando cambia
/// cualquier filtro porque `reportFilterProvider` esta dentro de `watch`.
final reportTicketsProvider = FutureProvider<List<Ticket>>((ref) {
  final filter = ref.watch(reportFilterProvider);
  return ref.watch(reportsRepositoryProvider).getTicketsForReport(filter);
});

/// Datos unicos para la vista previa y para los archivos exportados.
final reportSnapshotProvider = FutureProvider<ReportSnapshot>((ref) async {
  final tickets = await ref.watch(reportTicketsProvider.future);
  final escalaciones =
      ref.watch(externalSupportProvider).value?.escalations ?? const [];
  return ReportSnapshot.fromTickets(tickets, escalaciones: escalaciones);
});
