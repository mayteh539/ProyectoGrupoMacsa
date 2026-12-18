import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/theme/app_theme.dart';
import 'package:macsa_tickets_app/features/external_support/data/external_support_local_store.dart';
import 'package:macsa_tickets_app/features/external_support/domain/entities/external_support_models.dart';
import 'package:macsa_tickets_app/features/external_support/presentation/pages/external_support_page.dart';
import 'package:macsa_tickets_app/features/external_support/presentation/providers/external_support_provider.dart';
import 'package:macsa_tickets_app/features/notifications/domain/entities/notificacion.dart';
import 'package:macsa_tickets_app/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:macsa_tickets_app/features/notifications/presentation/providers/notifications_provider.dart';

class _FakeLocalStore extends ExternalSupportLocalStore {
  static final provider = ExternalProviderSystem(
    id: 'prov_1',
    nombreSistema: 'ERP',
    proveedor: 'Proveedor Delta',
    contacto: 'Ana',
    telefono: '504 9999 0000',
    correo: 'soporte@delta.example',
    horarioUtc6: 'Lun-Vie 8:00 a. m. - 5:00 p. m. (UTC-6)',
    fechaRegistro: '2026-12-18T09:00:00.000',
  );

  static final escalation = ExternalEscalation(
    id: 'esc_1',
    idTicket: 42,
    folioTicket: 'TCK-0042',
    idProveedorSistema: provider.id,
    nombreSistema: provider.nombreSistema,
    proveedor: provider.proveedor,
    folioExterno: 'CASE-778',
    estado: ExternalEscalationStatus.enRevisionExterna,
    fechaEscalacionIso: '2026-12-18T09:00:00.000',
    fechaCreacionIso: '2026-12-18T09:00:00.000',
    fechaActualizacionIso: '2026-12-18T09:00:00.000',
  );

  @override
  Future<ExternalSupportStoreData> load() async => ExternalSupportStoreData(
    providers: [provider],
    escalations: [escalation],
  );

  @override
  Future<void> save(ExternalSupportStoreData store) async {}
}

class _FakeAuditStore extends ExternalSupportAuditStore {
  @override
  Future<List<ExternalSupportAuditEntry>> load() async => [
    ExternalSupportAuditEntry(
      id: 'aud_1',
      accion: 'CREAR',
      entidad: 'ESCALACION',
      detalle: 'Se vinculó TCK-0042 con CASE-778',
      motivo: 'Falla reportada',
      actor: 'Técnico',
      fechaIso: '2026-12-18T09:00:00.000',
    ),
  ];
}

class _FakeNotificationsRepository implements NotificationsRepository {
  @override
  Future<NotificacionesPage> list({int limit = 30}) async =>
      const NotificacionesPage(items: [], noLeidas: 0, total: 0);

  @override
  Future<Notificacion> markAsRead(int idNotificacion) =>
      throw UnimplementedError();

  @override
  Future<int> markAllAsRead() async => 0;
}

void main() {
  for (final ancho in <double>[320, 400, 1200]) {
    testWidgets('Soporte externo no desborda a $ancho px', (tester) async {
      tester.view.physicalSize = Size(ancho, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            externalSupportLocalStoreProvider.overrideWithValue(
              _FakeLocalStore(),
            ),
            externalSupportAuditStoreProvider.overrideWithValue(
              _FakeAuditStore(),
            ),
            notificationsRepositoryProvider.overrideWithValue(
              _FakeNotificationsRepository(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.4)),
              child: child ?? const SizedBox.shrink(),
            ),
            home: const ExternalSupportPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.text('Escalaciones a proveedores externos'),
        findsOneWidget,
      );

      await tester.tap(find.text('Escalaciones de tickets'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.textContaining('CASE-778'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('CASE-778'), findsWidgets);

      await tester.tap(find.text('Bitácora local'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('Bitácora local de soporte externo'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Bitácora local de soporte externo'), findsOneWidget);
    });
  }
}
