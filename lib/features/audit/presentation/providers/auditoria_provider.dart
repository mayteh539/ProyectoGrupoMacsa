import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/paged_result.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../external_support/domain/entities/external_support_models.dart';
import '../../../external_support/presentation/providers/external_support_provider.dart';
import '../../data/datasources/auditoria_remote_datasource.dart';
import '../../data/repositories/auditoria_repository_impl.dart';
import '../../domain/entities/auditoria_evento.dart';
import '../../domain/repositories/auditoria_repository.dart';

/// Entidad con la que se exponen en la bitácora los movimientos locales de
/// soporte externo (no existen en el backend).
const _entidadSoporteExterno = 'Soporte externo';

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
      // La bitácora local de soporte externo debe seguir siendo visible aunque
      // el servicio remoto no responda; las páginas siguientes sí requieren API.
      if (page != 1) rethrow;
    }

    if (page != 1) return backend!;
    // El proveedor ya decide entre API/SQL Server y el respaldo local.
    final locales = await ref.read(externalSupportAuditProvider.future).then(
          (items) => items.where((item) => _cumpleFiltros(item, _filtros)).toList(),
        );

    final eventosLocales = <AuditoriaEvento>[
      for (var i = 0; i < locales.length && i < _filtros.limit; i++)
        _eventoDeSoporte(locales[i], -(i + 1)),
    ];

    if (backend == null) {
      if (eventosLocales.isEmpty) throw backendError!;
      return PagedResult<AuditoriaEvento>(
        data: eventosLocales,
        page: 1,
        limit: _filtros.limit,
        total: locales.length,
        totalPages: 1,
      );
    }
    if (eventosLocales.isEmpty) return backend;

    return PagedResult<AuditoriaEvento>(
      data: [...eventosLocales, ...backend.data],
      page: backend.page,
      limit: backend.limit,
      total: backend.total + locales.length,
      totalPages: backend.totalPages,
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
