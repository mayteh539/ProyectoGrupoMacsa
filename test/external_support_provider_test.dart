import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/network/api_client.dart';
import 'package:macsa_tickets_app/core/network/api_exception.dart';
import 'package:macsa_tickets_app/features/external_support/data/datasources/external_support_remote_datasource.dart';
import 'package:macsa_tickets_app/features/external_support/data/external_support_local_store.dart';
import 'package:macsa_tickets_app/features/external_support/data/repositories/external_support_remote_repository.dart';
import 'package:macsa_tickets_app/features/external_support/domain/entities/external_support_models.dart';
import 'package:macsa_tickets_app/features/external_support/presentation/providers/external_support_provider.dart';

class _MemoryLocalStore extends ExternalSupportLocalStore {
  ExternalSupportStoreData data = const ExternalSupportStoreData();

  @override
  Future<ExternalSupportStoreData> load() async => data;

  @override
  Future<void> save(ExternalSupportStoreData store) async => data = store;
}

class _MemoryAuditStore extends ExternalSupportAuditStore {
  final List<ExternalSupportAuditEntry> entries = [];

  @override
  Future<List<ExternalSupportAuditEntry>> load() async =>
      List.unmodifiable(entries);

  @override
  Future<void> append(ExternalSupportAuditEntry entry) async {
    entries.insert(0, entry);
  }
}

class _FailingRemoteRepository extends ExternalSupportRemoteRepository {
  _FailingRemoteRepository()
      : super(
          ExternalSupportRemoteDataSource(ApiClient(Dio())),
        );

  @override
  Future<ExternalSupportStoreData> load() async =>
      throw const ApiException('Sin conexión con la API');

  @override
  Future<void> save(ExternalSupportStoreData store) async =>
      throw const ApiException('Sin conexión con la API');

  @override
  Future<List<ExternalSupportAuditEntry>> loadAudit() async =>
      throw const ApiException('Sin conexión con la API');

  @override
  Future<void> appendAudit(ExternalSupportAuditEntry entry) async =>
      throw const ApiException('Sin conexión con la API');
}

void main() {
  group('Soporte externo · operaciones locales', () {
    test('alta, escalación y cierre quedan persistidos y auditados', () async {
      final local = _MemoryLocalStore();
      final audit = _MemoryAuditStore();
      final container = ProviderContainer(
        overrides: [
          externalSupportLocalStoreProvider.overrideWithValue(local),
          externalSupportAuditStoreProvider.overrideWithValue(audit),
        ],
      );
      addTearDown(container.dispose);

      await container.read(externalSupportProvider.future);
      final notifier = container.read(externalSupportProvider.notifier);

      await notifier.addProvider(
        nombreSistema: ' ERP ',
        proveedor: ' Proveedor Delta ',
        contacto: 'Ana',
        telefono: '504 9999 0000',
        correo: 'soporte@delta.example',
        horarioUtc6: 'Lun-Vie 8:00 a. m. - 5:00 p. m. (UTC-6)',
        motivo: 'Alta del catálogo',
      );

      var data = container.read(externalSupportProvider).value!;
      expect(data.providers.single.nombreSistema, 'ERP');
      expect(data.providers.single.horarioUtc6, contains('8:00 a. m.'));

      await notifier.addEscalation(
        idTicket: 42,
        folioTicket: 'TCK-0042',
        provider: data.providers.single,
        folioExterno: 'CASE-778',
        estado: ExternalEscalationStatus.escalado,
        fechaEscalacion: DateTime(2026, 12, 18, 9, 0),
        notaInicial: 'Caso enviado',
        motivo: 'Falla reportada por el usuario',
      );

      data = container.read(externalSupportProvider).value!;
      final creada = data.escalations.single;
      expect(creada.folioTicket, 'TCK-0042');
      expect(creada.folioExterno, 'CASE-778');
      expect(creada.estado, ExternalEscalationStatus.escalado);
      expect(creada.fechaEscalacionIso, '2026-12-18T09:00:00.000');
      expect(creada.notas.single.texto, 'Caso enviado');
      expect(creada.minutosExternos, isNull);

      await notifier.updateEscalation(
        id: creada.id,
        provider: data.providers.single,
        folioExterno: 'CASE-778',
        estado: ExternalEscalationStatus.cerrado,
        fechaEscalacion: DateTime(2026, 12, 18, 9, 0),
        fechaRetorno: DateTime(2026, 12, 18, 11, 30),
        notaNueva: 'Proveedor respondió',
        motivo: 'Cierre con respuesta externa',
      );

      data = container.read(externalSupportProvider).value!;
      final cerrada = data.escalations.single;
      expect(cerrada.estado, ExternalEscalationStatus.cerrado);
      expect(cerrada.minutosExternos, 150);
      expect(cerrada.notas.first.texto, 'Proveedor respondió');
      expect(cerrada.notas.last.texto, 'Caso enviado');
      expect(cerrada.fechaRetornoIso, '2026-12-18T11:30:00.000');

      expect(local.data.escalations.single.minutosExternos, 150);
      expect(
        audit.entries.map((entry) => entry.accion).toList(),
        ['CERRAR', 'CREAR', 'CREAR'],
      );
      expect(
        audit.entries.map((entry) => entry.motivo).toList(),
        [
          'Cierre con respuesta externa',
          'Falla reportada por el usuario',
          'Alta del catálogo',
        ],
      );
      expect(audit.entries.every((entry) => entry.fechaIso.endsWith('Z')), isFalse);
    });

    test('la baja lógica registra fecha, motivo y evento de auditoría', () async {
      final local = _MemoryLocalStore();
      final audit = _MemoryAuditStore();
      final container = ProviderContainer(
        overrides: [
          externalSupportLocalStoreProvider.overrideWithValue(local),
          externalSupportAuditStoreProvider.overrideWithValue(audit),
        ],
      );
      addTearDown(container.dispose);

      await container.read(externalSupportProvider.future);
      final notifier = container.read(externalSupportProvider.notifier);
      await notifier.addProvider(
        nombreSistema: 'CRM',
        proveedor: 'Proveedor Épsilon',
        motivo: 'Alta inicial',
      );
      final id = container
          .read(externalSupportProvider)
          .value!
          .providers
          .single
          .id;

      await notifier.deactivateProvider(
        id: id,
        motivo: 'Cambio de contrato',
      );

      final data = container.read(externalSupportProvider).value!;
      final dadoDeBaja = data.providers.single;
      expect(dadoDeBaja.estado, ExternalProviderStatus.inactivo);
      expect(dadoDeBaja.activo, isFalse);
      expect(dadoDeBaja.fechaBajaIso, isNotNull);
      expect(dadoDeBaja.fechaBajaIso, isNot(endsWith('Z')));
      expect(dadoDeBaja.motivoBaja, 'Cambio de contrato');

      expect(local.data.providers.single.estado, ExternalProviderStatus.inactivo);
      expect(local.data.providers.single.motivoBaja, 'Cambio de contrato');
      expect(audit.entries.first.accion, 'BAJA');
      expect(audit.entries.first.motivo, 'Cambio de contrato');
      expect(audit.entries.first.detalle, contains('CRM'));
    });

    test('sin conexión con la API se usa el respaldo local', () async {
      final local = _MemoryLocalStore();
      local.data = ExternalSupportStoreData(
        providers: [
          ExternalProviderSystem(
            id: 'prov_local',
            nombreSistema: 'ERP local',
            proveedor: 'Proveedor local',
            fechaRegistro: '2026-12-18T09:00:00.000',
          ),
        ],
      );
      final audit = _MemoryAuditStore();
      final container = ProviderContainer(
        overrides: [
          externalSupportLocalStoreProvider.overrideWithValue(local),
          externalSupportAuditStoreProvider.overrideWithValue(audit),
          externalSupportRemoteRepositoryProvider.overrideWithValue(
            _FailingRemoteRepository(),
          ),
        ],
      );
      addTearDown(container.dispose);

      final data = await container.read(externalSupportProvider.future);
      expect(data.providers.single.nombreSistema, 'ERP local');

      await container.read(externalSupportProvider.notifier).addProvider(
            nombreSistema: 'CRM local',
            proveedor: 'Proveedor local',
            motivo: 'Alta sin conexión',
          );

      expect(local.data.providers, hasLength(2));
      expect(local.data.providers.first.nombreSistema, 'CRM local');
      expect(audit.entries.first.motivo, 'Alta sin conexión');
    });
  });
}
