import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/models/ticket_catalog.dart';
import 'package:macsa_tickets_app/core/providers/catalogs_provider.dart';
import 'package:macsa_tickets_app/core/theme/app_theme.dart';
import 'package:macsa_tickets_app/features/assets/domain/entities/equipo.dart';
import 'package:macsa_tickets_app/features/assets/presentation/providers/assets_provider.dart';
import 'package:macsa_tickets_app/features/notifications/domain/entities/notificacion.dart';
import 'package:macsa_tickets_app/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:macsa_tickets_app/features/notifications/presentation/providers/notifications_provider.dart';
import 'package:macsa_tickets_app/features/reports/domain/entities/report_models.dart';
import 'package:macsa_tickets_app/features/reports/presentation/pages/reports_page.dart';
import 'package:macsa_tickets_app/features/reports/presentation/providers/reports_provider.dart';
import 'package:macsa_tickets_app/features/tickets/data/models/ticket_models.dart';
import 'package:macsa_tickets_app/features/tickets/domain/entities/ticket.dart';
import 'package:macsa_tickets_app/features/tickets/presentation/providers/tickets_provider.dart';

Ticket _ticket({
  required int id,
  required String estado,
  required String prioridad,
  required String departamento,
  required String equipo,
  required String tecnico,
  int? nivelSatisfaccion,
}) {
  return TicketModel.fromJson({
    'id_ticket': id,
    'codigo_ticket': 'TK-2026-${id.toString().padLeft(4, '0')}',
    'asunto': 'Falla de sensor en línea de producción',
    'descripcion_problema':
        'El sensor no responde desde el turno de la mañana.',
    'prioridad': prioridad,
    'estado': estado,
    'fecha_creacion': '2026-11-2${id % 9}T08:15:00',
    'fecha_actualizacion': '2026-11-2${id % 9}T10:30:00',
    'id_solicitante': 10 + id,
    'solicitante': 'María Fernanda López Hernández',
    'usuario_solicitante': 'mlopez',
    'id_tecnico_asignado': 20 + id,
    'tecnico': tecnico,
    'usuario_tecnico': 'tecnico$id',
    'id_equipo': 30 + id,
    'codigo_activo': 'ACT-${1000 + id}',
    'nombre_equipo': equipo,
    'categoria_equipo': 'Sensores industriales',
    'id_categoria': 3,
    'nombre_categoria': 'Cámaras y sensores de seguridad industrial',
    'id_departamento': 4,
    'nombre_departamento': departamento,
    'area_centro_costo': 'Centro de costo de mantenimiento preventivo',
    'total_adjuntos': 2,
    'minutos_resolucion': 125,
    'nivel_satisfaccion': nivelSatisfaccion,
    'soluciono_problema': nivelSatisfaccion == null ? null : true,
    'id_encuesta': nivelSatisfaccion == null ? null : 1,
  });
}

final _tickets = <Ticket>[
  _ticket(
    id: 1,
    estado: 'ABIERTO',
    prioridad: 'ALTA',
    departamento: 'Producción y mantenimiento industrial',
    equipo: 'Cámara de seguridad perimetral línea 3',
    tecnico: 'Carlos Alberto Ramírez Mejía',
  ),
  _ticket(
    id: 2,
    estado: 'EN_PROCESO',
    prioridad: 'MEDIA',
    departamento: 'Bodega central de repuestos',
    equipo: 'Sensor de proximidad empaquetadora',
    tecnico: 'José Antonio Hernández Cruz',
  ),
  _ticket(
    id: 3,
    estado: 'RESUELTO',
    prioridad: 'BAJA',
    departamento: 'Administración y finanzas',
    equipo: 'Cámara de videovigilancia recepción',
    tecnico: 'Ana Lucía Martínez Flores',
    nivelSatisfaccion: 4,
  ),
  _ticket(
    id: 4,
    estado: 'CERRADO',
    prioridad: 'CRITICA',
    departamento: 'Producción y mantenimiento industrial',
    equipo: 'Controlador lógico programable línea 1',
    tecnico: 'Carlos Alberto Ramírez Mejía',
    nivelSatisfaccion: 5,
  ),
];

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

void main() {
  for (final ancho in <double>[320, 360, 600, 900, 1200, 1400]) {
    testWidgets('Reportes no desborda a $ancho px', (tester) async {
      tester.view.physicalSize = Size(ancho, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            reportSnapshotProvider.overrideWith(
              (ref) async => ReportSnapshot.fromTickets(_tickets),
            ),
            departamentosProvider.overrideWith((ref) async => <Departamento>[]),
            techniciansProvider.overrideWith((ref) async => []),
            ticketCatalogProvider.overrideWith(
              (ref) async => const TicketCatalog(
                estados: [],
                prioridades: [],
                categoriasEquipo: [],
                estadosOperativos: [],
                roles: [],
              ),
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
            home: const ReportsPage(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  }
}
