import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/models/paged_result.dart';
import 'package:macsa_tickets_app/core/theme/app_theme.dart';
import 'package:macsa_tickets_app/features/audit/domain/entities/auditoria_evento.dart';
import 'package:macsa_tickets_app/features/audit/domain/repositories/auditoria_repository.dart';
import 'package:macsa_tickets_app/features/audit/presentation/pages/auditoria_page.dart';
import 'package:macsa_tickets_app/features/audit/presentation/providers/auditoria_provider.dart';
import 'package:macsa_tickets_app/features/external_support/data/external_support_local_store.dart';
import 'package:macsa_tickets_app/features/external_support/domain/entities/external_support_models.dart';
import 'package:macsa_tickets_app/features/external_support/presentation/providers/external_support_provider.dart';
import 'package:macsa_tickets_app/features/notifications/domain/entities/notificacion.dart';
import 'package:macsa_tickets_app/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:macsa_tickets_app/features/notifications/presentation/providers/notifications_provider.dart';

class _FakeAuditoriaRepository implements AuditoriaRepository {
  _FakeAuditoriaRepository(this.resultado);

  final PagedResult<AuditoriaEvento> resultado;

  @override
  Future<PagedResult<AuditoriaEvento>> list(FiltrosAuditoria filtros) async {
    return resultado;
  }
}

class _FakeNotificationsRepository implements NotificationsRepository {
  @override
  Future<NotificacionesPage> list({int limit = 30}) async {
    return const NotificacionesPage(items: [], noLeidas: 0, total: 0);
  }

  @override
  Future<Notificacion> markAsRead(int idNotificacion) {
    throw UnimplementedError();
  }

  @override
  Future<int> markAllAsRead() async => 0;
}

class _FakeExternalAuditStore extends ExternalSupportAuditStore {
  @override
  Future<List<ExternalSupportAuditEntry>> load() async => const [];
}

AuditoriaEvento _evento({
  required int id,
  required String accion,
  required String entidad,
  required int registro,
  required String resumen,
}) {
  return AuditoriaEvento(
    idAuditoria: id,
    entidad: entidad,
    registroId: registro,
    accion: accion,
    nombreActor: 'María Fernanda López',
    rolActor: 'ADMIN_IT',
    rolActorLabel: 'Administrador',
    resumenDatos: resumen,
    fechaEvento: '2026-12-03T10:20:3$id',
  );
}

final _eventos = <AuditoriaEvento>[
  _evento(
    id: 1,
    accion: 'ACTUALIZAR',
    entidad: 'Empleado',
    registro: 12,
    resumen: '{"nombre":"María Fernanda López","area_centro_costo":"Tecnología de la Información","correo":"maria.lopez@grupomacsa.local"}',
  ),
  _evento(
    id: 2,
    accion: 'ELIMINAR',
    entidad: 'Equipo',
    registro: 7,
    resumen: '{"nombre_equipo":"Laptop de diseño con nombre muy largo para probar el corte","codigo_activo":"EQ-007"}',
  ),
  _evento(
    id: 3,
    accion: 'EXPORTAR_EMPLEADOS_PDF',
    entidad: 'Empleado',
    registro: 0,
    resumen: '{"formato":"PDF","detalle":"Filtros: Estado: Activos. Registros descargados: 3.","registros_descargados":3}',
  ),
];

PagedResult<AuditoriaEvento> _resultado() {
  return PagedResult<AuditoriaEvento>(
    data: _eventos,
    page: 1,
    limit: 40,
    total: _eventos.length,
    totalPages: 1,
  );
}

Future<void> _montar(WidgetTester tester, Size tamano) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        auditoriaRepositoryProvider.overrideWith(
          (ref) => _FakeAuditoriaRepository(_resultado()),
        ),
        notificationsRepositoryProvider.overrideWith(
          (ref) => _FakeNotificationsRepository(),
        ),
        externalSupportAuditStoreProvider.overrideWithValue(
          _FakeExternalAuditStore(),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.8)),
          child: child!,
        ),
        home: const AuditoriaPage(),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('auditoría no desborda en 320 px con escala 1.8', (tester) async {
    await _montar(tester, const Size(320, 720));

    expect(tester.takeException(), isNull);
    expect(find.text('Auditoría'), findsOneWidget);
    expect(find.text('Solo eliminaciones'), findsOneWidget);

    final pie = find.textContaining('Página 1 de 1');
    for (var i = 0; i < 12 && pie.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -260));
      await tester.pump(const Duration(milliseconds: 80));
    }
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(pie, findsOneWidget);
    // En móvil el inspector no ocupa espacio hasta que se toca un evento.
    expect(find.text('Inspector del registro'), findsNothing);
  });

  testWidgets('auditoría no desborda en 400 px con escala 1.8', (tester) async {
    await _montar(tester, const Size(400, 720));

    expect(tester.takeException(), isNull);
    expect(find.textContaining('María Fernanda López'), findsWidgets);
  });

  testWidgets('auditoría divide línea de tiempo e inspector en escritorio', (
    tester,
  ) async {
    await _montar(tester, const Size(1280, 800));

    expect(tester.takeException(), isNull);
    expect(find.text('Inspector del registro'), findsOneWidget);
    expect(find.text('Datos del actor'), findsOneWidget);

    final inspector = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(
      find.text('Detalles de la operación'),
      300,
      scrollable: inspector,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Detalles de la operación'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Historial y motivo'),
      300,
      scrollable: inspector,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Historial y motivo'), findsOneWidget);
  });

  testWidgets('tocar un evento abre el inspector en pantalla estrecha', (
    tester,
  ) async {
    await _montar(tester, const Size(400, 720));

    await tester.tap(find.text('Edición').first);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Inspector del registro'), findsOneWidget);
  });

  testWidgets('el menú de Acción no desborda y muestra etiquetas distintas', (
    tester,
  ) async {
    await _montar(tester, const Size(320, 720));

    final accion = find.text('Todos').at(1);
    await tester.ensureVisible(accion);
    await tester.pumpAndSettle();
    await tester.tap(accion);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final menu = find.byType(Scrollable).last;
    for (var i = 0; i < 12; i++) {
      final pdfVisible = find.text('Exportación PDF').evaluate().isNotEmpty;
      final excelVisible = find.text('Exportación Excel').evaluate().isNotEmpty;
      if (pdfVisible && excelVisible) break;
      await tester.drag(menu, const Offset(0, -180));
      await tester.pumpAndSettle();
    }

    expect(tester.takeException(), isNull);
    // "Exportación PDF" aparece en el menú y en la línea de tiempo.
    expect(find.text('Exportación PDF'), findsWidgets);
    expect(find.text('Exportación Excel'), findsOneWidget);
    expect(find.text('Exportación de Empleados (PDF)'), findsNothing);
  });
}
