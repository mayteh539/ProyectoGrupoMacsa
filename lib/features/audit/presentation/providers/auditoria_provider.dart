import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/paged_result.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../external_support/domain/entities/external_support_models.dart';
import '../../../external_support/presentation/providers/external_support_provider.dart';
import '../../../warehouse/data/warehouse_audit_store.dart';
import '../../../warehouse/presentation/providers/warehouse_provider.dart';
import '../../data/datasources/auditoria_remote_datasource.dart';
import '../../data/repositories/auditoria_repository_impl.dart';
import '../../domain/entities/auditoria_evento.dart';
import '../../domain/repositories/auditoria_repository.dart';

/// Entidad con la que se exponen en la bitÃ¡cora los movimientos locales de
/// soporte externo (no existen en el backend).
const _entidadSoporteExterno = 'Soporte externo';
/// Entidad para movimientos locales de bodega (consumo/préstamo/solicitud compra).
const _entidadBodega = 'Bodega';

final auditoriaRepositoryProvider = Provider<AuditoriaRepository>((ref) {
  return AuditoriaRepositoryImpl(
    AuditoriaRemoteDataSource(ref.watch(apiClientProvider)),
  );
});

final auditoriaProvider =
    AsyncNotifierProvider<AuditoriaNotifier, PagedResult<AuditoriaEvento>>(
      AuditoriaNotifier.new,
    );

/// Estado de la vista de auditoria. Los filtros se conservan entre recargas
/// para que la tabla no "salte" cuando se actualiza una pagina.
class AuditoriaNotifier extends AsyncNotifier<PagedResult<AuditoriaEvento>> {
  FiltrosAuditoria _filtros = const FiltrosAuditoria();

  FiltrosAuditoria get filtros => _filtros;

  bool get cargandoMas => _cargandoMas;
  bool _cargandoMas = false;

  @override
  Future<PagedResult<AuditoriaEvento>> build() => _load(1);

  Future<PagedResult<AuditoriaEvento>> _load(int page) async {
    PagedResult<AuditoriaEvento>? backend;
    Object? backendError;
    try {
      backend = await ref
          .read(auditoriaRepositoryProvider)
          .list(_filtros.copyWith(page: page));
    } catch (error) {
      backendError = error;
      // La bitÃ¡cora local de soporte externo debe seguir siendo visible aunque
      // el servicio remoto no responda; las pÃ¡ginas siguientes sÃ­ requieren API.
      if (page != 1) rethrow;
    }

    if (page != 1) return backend!;
    // El proveedor ya decide entre API/SQL Server y el respaldo local.
    final locales = await ref.read(externalSupportAuditProvider.future).then(
          (items) => items.where((item) => _cumpleFiltros(item, _filtros)).toList(),
        );

    // Movimientos locales de bodega (consumo/préstamo/solicitud compra).
    List<WarehouseAuditEntry> localesBodega = const [];
    try {
      localesBodega = await ref.read(warehouseAuditStoreProvider).load();
      localesBodega = localesBodega
          .where((item) => _cumpleFiltrosBodega(item, _filtros))
          .toList();
    } catch (_) {}

    final eventosLocales = <AuditoriaEvento>[
      for (var i = 0; i < locales.length && i < _filtros.limit; i++)
        _eventoDeSoporte(locales[i], -(i + 1)),
      for (var i = 0; i < localesBodega.length && i < _filtros.limit; i++)
        _eventoDeBodega(localesBodega[i], -(1000 + i + 1)),
    ];

    if (backend == null) {
      if (eventosLocales.isEmpty) throw backendError!;
      return PagedResult<AuditoriaEvento>(
        data: eventosLocales,
        page: 1,
        limit: _filtros.limit,
        total: locales.length + localesBodega.length,
        totalPages: 1,
      );
    }
    if (eventosLocales.isEmpty) return backend;

    final totalLocales = locales.length + localesBodega.length;
    return PagedResult<AuditoriaEvento>(
      data: [...eventosLocales, ...backend.data],
      page: backend.page,
      limit: backend.limit,
      total: backend.total + totalLocales,
      totalPages: backend.totalPages,
    );
  }

  bool _cumpleFiltrosBodega(WarehouseAuditEntry item, FiltrosAuditoria filtros) {
    if (filtros.soloEliminaciones) return false;
    if (filtros.idUsuarioActor != null) return false;
    if (filtros.entidad != null &&
        filtros.entidad != _entidadBodega &&
        !filtros.entidad!.toLowerCase().contains('bodega')) {
      return false;
    }
    if (filtros.accion != null &&
        filtros.accion!.isNotEmpty &&
        item.accion.toUpperCase() != filtros.accion!.toUpperCase()) {
      return false;
    }
    final q = filtros.search?.trim().toLowerCase();
    if (q != null && q.isNotEmpty) {
      final hay = '${item.accion} ${item.entidad} ${item.detalle} ${item.motivo} ${item.actor} ${item.id}'
          .toLowerCase();
      if (!hay.contains(q)) return false;
    }
    final fecha = DateTime.tryParse(item.fechaIso);
    if (filtros.desde != null && fecha != null) {
      final d = DateTime(
        filtros.desde!.year,
        filtros.desde!.month,
        filtros.desde!.day,
      );
      if (fecha.isBefore(d)) return false;
    }
    if (filtros.hasta != null && fecha != null) {
      final h = DateTime(
        filtros.hasta!.year,
        filtros.hasta!.month,
        filtros.hasta!.day,
        23,
        59,
        59,
      );
      if (fecha.isAfter(h)) return false;
    }
    return true;
  }

  static AuditoriaEvento _eventoDeBodega(WarehouseAuditEntry item, int idVirtual) {
    return AuditoriaEvento(
      idAuditoria: idVirtual,
      entidad: _entidadBodega,
      registroId: 0,
      accion: item.accion,
      idUsuarioActor: null,
      nombreActor: item.actor.isEmpty ? 'Sistema' : item.actor,
      rolActor: null,
      rolActorLabel: 'Local',
      resumenDatos: jsonEncode({
        'detalle': item.detalle,
        'motivo': item.motivo,
        'referencia': item.id,
      }),
      fechaEvento: item.fechaIso,
      referenciaLabel: item.id,
    );
  }

  bool _cumpleFiltros(ExternalSupportAuditEntry item, FiltrosAuditoria filtros) {
    if (filtros.soloEliminaciones) return false;
    if (filtros.idUsuarioActor != null) return false;
    if (filtros.entidad != null && filtros.entidad != _entidadSoporteExterno) {
      return false;
    }
    if (filtros.accion != null && filtros.accion != item.accion) return false;
    if (filtros.rol != null && filtros.rol != 'Local') return false;

    final fecha = DateTime.tryParse(item.fechaIso);
    if (filtros.desde != null) {
      if (fecha == null ||
          _soloFecha(fecha).isBefore(_soloFecha(filtros.desde!))) {
        return false;
      }
    }
    if (filtros.hasta != null) {
      if (fecha == null ||
          _soloFecha(fecha).isAfter(_soloFecha(filtros.hasta!))) {
        return false;
      }
    }

    final search = filtros.search?.trim().toLowerCase();
    if (search != null && search.isNotEmpty) {
      final texto = [
        item.accion,
        item.entidad,
        item.detalle,
        item.motivo,
        item.actor,
      ].join(' ').toLowerCase();
      if (!texto.contains(search)) return false;
    }
    return true;
  }

  static DateTime _soloFecha(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static AuditoriaEvento _eventoDeSoporte(
    ExternalSupportAuditEntry item,
    int id,
  ) {
    return AuditoriaEvento(
      idAuditoria: id,
      entidad: _entidadSoporteExterno,
      registroId: 0,
      referenciaLabel: item.entidad,
      accion: item.accion,
      nombreActor: item.actor,
      rolActor: null,
      rolActorLabel: 'Local',
      resumenDatos: jsonEncode({
        'referencia': item.detalle,
        'motivo': item.motivo,
        'sistema': item.entidad,
        'accion': item.accion,
      }),
      fechaEvento: item.fechaIso,
    );
  }

  Future<void> applyFilters(FiltrosAuditoria filtros) async {
    _filtros = filtros;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _load(1));
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(() => _load(1));
  }

  /// Agrega la siguiente pagina al final de la lista. Lanza la excepcion para
  /// que la pagina pueda mostrar un aviso sin reemplazar la informacion actual.
  Future<void> loadMore() async {
    final actual = state.value;
    if (actual == null || !actual.hasMore || _cargandoMas) return;
    _cargandoMas = true;
    try {
      final nextPage = actual.page + 1;
      final siguiente = await _load(nextPage);
      state = AsyncData(
        PagedResult<AuditoriaEvento>(
          data: <AuditoriaEvento>[...actual.data, ...siguiente.data],
          page: siguiente.page,
          limit: siguiente.limit,
          total: siguiente.total,
          totalPages: siguiente.totalPages,
        ),
      );
      _filtros = _filtros.copyWith(page: siguiente.page);
    } finally {
      _cargandoMas = false;
    }
  }
}
