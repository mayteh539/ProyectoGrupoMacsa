import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/utils/honduras_time.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/datasources/external_support_remote_datasource.dart';
import '../../data/external_support_local_store.dart';
import '../../data/repositories/external_support_remote_repository.dart';
import '../../domain/entities/external_support_models.dart';

final externalSupportLocalStoreProvider = Provider<ExternalSupportLocalStore>(
  (ref) => ExternalSupportLocalStore(),
);

final externalSupportAuditStoreProvider = Provider<ExternalSupportAuditStore>(
  (ref) => ExternalSupportAuditStore(),
);

/// Repositorio API/SQL Server. Queda nulo mientras el backend no exponga los
/// endpoints; en ese caso la app trabaja solo con el respaldo local.
final externalSupportRemoteRepositoryProvider =
    Provider<ExternalSupportRemoteRepository?>((ref) {
  if (!AppConfig.externalSupportRemoteEnabled) return null;
  return ExternalSupportRemoteRepository(
    ExternalSupportRemoteDataSource(ref.watch(apiClientProvider)),
  );
});

final externalSupportProvider =
    AsyncNotifierProvider<ExternalSupportNotifier, ExternalSupportStoreData>(
      ExternalSupportNotifier.new,
    );

final externalSupportAuditProvider =
    FutureProvider<List<ExternalSupportAuditEntry>>((ref) async {
      final remote = ref.watch(externalSupportRemoteRepositoryProvider);
      if (remote != null) {
        try {
          return await remote.loadAudit();
        } catch (_) {
          // Sin conexión: se usa únicamente el respaldo local.
        }
      }
      return ref.read(externalSupportAuditStoreProvider).load();
    });

class ExternalSupportNotifier extends AsyncNotifier<ExternalSupportStoreData> {
  @override
  Future<ExternalSupportStoreData> build() async {
    final local = ref.read(externalSupportLocalStoreProvider);
    final remote = ref.read(externalSupportRemoteRepositoryProvider);
    if (remote != null) {
      try {
        final remoto = await remote.load();
        // Se conserva como caché para que el respaldo local no quede obsoleto
        // si más adelante falla la conexión.
        await local.save(remoto);
        return remoto;
      } catch (_) {
        // Sin conexión: el respaldo local pasa a ser la fuente de datos.
      }
    }
    return local.load();
  }

  String get _actor {
    final user = ref.read(authProvider).user;
    if (user == null) return 'Sistema';
    final name = user.nombreCompleto.trim().isEmpty
        ? user.usuario
        : user.nombreCompleto.trim();
    return name;
  }

  String _id(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}';

  /// Guarda la hora de pared de Honduras sin sufijo UTC. Así los formateadores
  /// no vuelven a restar seis horas a una fecha que ya está en UTC-6.
  static String _isoHonduras(DateTime value) => DateTime(
        value.year,
        value.month,
        value.day,
        value.hour,
        value.minute,
        value.second,
        value.millisecond,
      ).toIso8601String();

  String _nowIso() => _isoHonduras(HondurasTime.now());

  Future<void> _persist(ExternalSupportStoreData next) async {
    state = AsyncData(next);
    final remote = ref.read(externalSupportRemoteRepositoryProvider);
    if (remote != null) {
      try {
        await remote.save(next);
        await ref.read(externalSupportLocalStoreProvider).save(next);
        return;
      } catch (_) {
        // Sin conexión: se guarda solo en el respaldo local.
      }
    }
    await ref.read(externalSupportLocalStoreProvider).save(next);
  }

  Future<void> _audit({
    required String accion,
    required String entidad,
    required String detalle,
    required String motivo,
  }) async {
    final entry = ExternalSupportAuditEntry(
      id: _id('aud'),
      accion: accion,
      entidad: entidad,
      detalle: detalle,
      motivo: motivo.trim(),
      actor: _actor,
      fechaIso: _nowIso(),
    );
    final remote = ref.read(externalSupportRemoteRepositoryProvider);
    if (remote != null) {
      try {
        await remote.appendAudit(entry);
        ref.invalidate(externalSupportAuditProvider);
        return;
      } catch (_) {
        // Sin conexión: la entrada queda en la bitácora local.
      }
    }
    await ref.read(externalSupportAuditStoreProvider).append(entry);
    ref.invalidate(externalSupportAuditProvider);
  }

  Future<void> addProvider({
    required String nombreSistema,
    required String proveedor,
    String contacto = '',
    String telefono = '',
    String correo = '',
    String horarioUtc6 = '',
    required String motivo,
  }) async {
    final current = state.value ?? const ExternalSupportStoreData();
    final item = ExternalProviderSystem(
      id: _id('prov'),
      nombreSistema: nombreSistema.trim(),
      proveedor: proveedor.trim(),
      contacto: contacto.trim(),
      telefono: telefono.trim(),
      correo: correo.trim(),
      horarioUtc6: horarioUtc6.trim(),
      fechaRegistro: _nowIso(),
    );
    await _persist(
      current.copyWith(providers: [item, ...current.providers]),
    );
    await _audit(
      accion: 'CREAR',
      entidad: 'PROVEEDOR',
      detalle:
          'Se registró sistema/proveedor "${item.nombreSistema}" (${item.proveedor}).',
      motivo: motivo,
    );
  }

  Future<void> updateProvider({
    required String id,
    required String nombreSistema,
    required String proveedor,
    String contacto = '',
    String telefono = '',
    String correo = '',
    String horarioUtc6 = '',
    required String motivo,
  }) async {
    final current = state.value ?? const ExternalSupportStoreData();
    final providers = current.providers.map((p) {
      if (p.id != id) return p;
      return p.copyWith(
        nombreSistema: nombreSistema.trim(),
        proveedor: proveedor.trim(),
        contacto: contacto.trim(),
        telefono: telefono.trim(),
        correo: correo.trim(),
        horarioUtc6: horarioUtc6.trim(),
      );
    }).toList();
    // also update denormalized names on escalations
    final escalations = current.escalations.map((e) {
      if (e.idProveedorSistema != id) return e;
      return e.copyWith(
        nombreSistema: nombreSistema.trim(),
        proveedor: proveedor.trim(),
      );
    }).toList();
    await _persist(current.copyWith(providers: providers, escalations: escalations));
    await _audit(
      accion: 'ACTUALIZAR',
      entidad: 'PROVEEDOR',
      detalle:
          'Se actualizó sistema/proveedor "${nombreSistema.trim()}" (${proveedor.trim()}).',
      motivo: motivo,
    );
  }

  /// Baja lógica: el proveedor no se elimina del historial, solo cambia a
  /// inactivo y conserva la fecha y el motivo que se envían a Auditoría.
  Future<void> deactivateProvider({
    required String id,
    required String motivo,
  }) async {
    final current = state.value ?? const ExternalSupportStoreData();
    ExternalProviderSystem? dadoDeBaja;
    final fechaBaja = _nowIso();
    final providers = current.providers.map((p) {
      if (p.id != id || !p.activo) return p;
      dadoDeBaja = p.copyWith(
        estado: ExternalProviderStatus.inactivo,
        fechaBajaIso: fechaBaja,
        motivoBaja: motivo.trim(),
      );
      return dadoDeBaja!;
    }).toList();

    final proveedor = dadoDeBaja;
    if (proveedor == null) return;

    await _persist(current.copyWith(providers: providers));
    await _audit(
      accion: 'BAJA',
      entidad: 'PROVEEDOR',
      detalle:
          'Se dio de baja al sistema/proveedor "${proveedor.nombreSistema}" (${proveedor.proveedor}).',
      motivo: motivo,
    );
  }

  Future<void> addEscalation({
    required int idTicket,
    required String folioTicket,
    required ExternalProviderSystem provider,
    required String folioExterno,
    required ExternalEscalationStatus estado,
    required DateTime fechaEscalacion,
    DateTime? fechaRetorno,
    String notaInicial = '',
    required String motivo,
  }) async {
    final current = state.value ?? const ExternalSupportStoreData();
    final now = _nowIso();
    final notas = <EscalationNote>[];
    if (notaInicial.trim().isNotEmpty) {
      notas.add(
        EscalationNote(
          id: _id('nota'),
          texto: notaInicial.trim(),
          fechaHoraIso: _isoHonduras(fechaEscalacion),
          autor: _actor,
        ),
      );
    }
    final item = ExternalEscalation(
      id: _id('esc'),
      idTicket: idTicket,
      folioTicket: folioTicket,
      idProveedorSistema: provider.id,
      nombreSistema: provider.nombreSistema,
      proveedor: provider.proveedor,
      folioExterno: folioExterno.trim(),
      estado: estado,
      fechaEscalacionIso: _isoHonduras(fechaEscalacion),
      fechaRetornoIso: fechaRetorno == null
          ? null
          : _isoHonduras(fechaRetorno),
      notas: notas,
      fechaCreacionIso: now,
      fechaActualizacionIso: now,
    );
    await _persist(current.copyWith(escalations: [item, ...current.escalations]));
    await _audit(
      accion: 'CREAR',
      entidad: 'ESCALACION',
      detalle:
          'Se vinculó ticket $folioTicket con caso externo "${item.folioExterno}" (${item.proveedor}/${item.nombreSistema}). Estado: ${estado.label}.',
      motivo: motivo,
    );
  }

  Future<void> updateEscalation({
    required String id,
    required ExternalProviderSystem provider,
    required String folioExterno,
    required ExternalEscalationStatus estado,
    required DateTime fechaEscalacion,
    DateTime? fechaRetorno,
    String? notaNueva,
    required String motivo,
  }) async {
    final current = state.value ?? const ExternalSupportStoreData();
    final now = _nowIso();
    ExternalEscalation? changed;
    final escalations = current.escalations.map((e) {
      if (e.id != id) return e;
      final notas = [...e.notas];
      if (notaNueva != null && notaNueva.trim().isNotEmpty) {
        notas.insert(
          0,
          EscalationNote(
            id: _id('nota'),
            texto: notaNueva.trim(),
            fechaHoraIso: now,
            autor: _actor,
          ),
        );
      }
      changed = e.copyWith(
        idProveedorSistema: provider.id,
        nombreSistema: provider.nombreSistema,
        proveedor: provider.proveedor,
        folioExterno: folioExterno.trim(),
        estado: estado,
        fechaEscalacionIso: _isoHonduras(fechaEscalacion),
        fechaRetornoIso:
            fechaRetorno == null ? null : _isoHonduras(fechaRetorno),
        clearFechaRetorno: fechaRetorno == null,
        notas: notas,
        fechaActualizacionIso: now,
      );
      return changed!;
    }).toList();
    await _persist(current.copyWith(escalations: escalations));
    final e = changed;
    final accion = estado == ExternalEscalationStatus.cerrado ? 'CERRAR' : 'ACTUALIZAR';
    await _audit(
      accion: accion,
      entidad: 'ESCALACION',
      detalle:
          'Se ${accion == 'CERRAR' ? 'cerró' : 'actualizó'} escalación ${e?.folioTicket ?? ''} / caso externo "${folioExterno.trim()}". Estado: ${estado.label}.',
      motivo: motivo,
    );
  }
}
