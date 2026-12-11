import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/constants/roles.dart';
import 'package:macsa_tickets_app/core/models/paged_result.dart';
import 'package:macsa_tickets_app/core/theme/app_theme.dart';
import 'package:macsa_tickets_app/features/auth/domain/entities/usuario.dart';
import 'package:macsa_tickets_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:macsa_tickets_app/features/notifications/domain/entities/notificacion.dart';
import 'package:macsa_tickets_app/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:macsa_tickets_app/features/notifications/presentation/providers/notifications_provider.dart';
import 'package:macsa_tickets_app/features/tickets/domain/entities/ticket.dart';
import 'package:macsa_tickets_app/features/tickets/domain/repositories/tickets_repository.dart';
import 'package:macsa_tickets_app/features/tickets/presentation/pages/tickets_page.dart';
import 'package:macsa_tickets_app/features/tickets/presentation/providers/tickets_provider.dart';
import 'package:macsa_tickets_app/features/tickets/presentation/widgets/tickets_board.dart';

class _FakeAuthNotifier extends AuthNotifier {
  @override
  AuthState build() {
    return AuthState(
      status: AuthStatus.authenticated,
      token: 'test-token',
      user: const Usuario(
        idUsuario: 1,
        nombreCompleto: 'Admin Macsa',
        usuario: 'admin',
        rol: AppRoles.admin,
        idRol: 1,
        idDepartamento: 1,
        departamento: 'TI',
        activo: true,
      ),
    );
  }
}

class _FakeTicketsRepository implements TicketsRepository {
  _FakeTicketsRepository(this._tickets);

  final List<Ticket> _tickets;

  @override
  Future<PagedResult<Ticket>> list({
    TicketFilter filter = const TicketFilter(),
    int page = 1,
    int limit = 20,
  }) async {
    return PagedResult<Ticket>(
      data: _tickets,
      page: 1,
      limit: limit,
      total: _tickets.length,
      totalPages: 1,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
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

Ticket _ticket({
  required int id,
  required String estado,
  required String asunto,
  String prioridad = 'MEDIA',
  String? tecnico,
}) {
  return Ticket(
    idTicket: id,
    asunto: asunto,
    descripcionProblema: '',
    prioridad: prioridad,
    estado: estado,
    fechaCreacion: '2026-11-20T09:00:00.000Z',
    fechaActualizacion: '2026-11-20T09:00:00.000Z',
    idSolicitante: 1,
    solicitante: 'Juan Pérez',
    usuarioSolicitante: 'jperez',
    idEquipo: 1,
    codigoActivo: 'EQ-001',
    nombreEquipo: 'Impresora',
    categoriaEquipo: 'Impresora',
    idCategoria: 1,
    nombreCategoria: 'Hardware',
    idDepartamento: 1,
    nombreDepartamento: 'Administración',
    totalAdjuntos: 0,
    idTecnicoAsignado: tecnico == null ? null : 5,
    tecnico: tecnico,
  );
}

List<Ticket> _tickets() => [
  _ticket(id: 1, estado: 'ABIERTO', asunto: 'Sin técnico asignado'),
  _ticket(
    id: 2,
    estado: 'EN_PROCESO',
    asunto: 'Equipo en revisión',
    prioridad: 'CRITICA',
    tecnico: 'Ana López',
  ),
];

Future<void> _pumpPage(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(_FakeAuthNotifier.new),
        ticketsRepositoryProvider.overrideWithValue(
          _FakeTicketsRepository(_tickets()),
        ),
        notificationsRepositoryProvider.overrideWithValue(
          _FakeNotificationsRepository(),
        ),
      ],
      child: MaterialApp(theme: AppTheme.light, home: const TicketsPage()),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 250));
}

void main() {
  group('página de tickets', () {
    testWidgets('muestra título, contador y acciones del encabezado', (
      tester,
    ) async {
      await _pumpPage(tester, const Size(1200, 800));

      expect(find.text('Tickets'), findsOneWidget);
      expect(find.byTooltip('2 tickets'), findsOneWidget);
      expect(find.text('Actualizar'), findsOneWidget);
      expect(find.text('Nuevo ticket'), findsOneWidget);
      expect(find.byType(TicketsBoard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('no desborda en anchos de Web, Android e iOS', (tester) async {
      for (final size in const [
        Size(280, 600),
        Size(320, 640),
        Size(390, 844),
        Size(480, 800),
        Size(600, 800),
        Size(700, 800),
        Size(860, 700),
        Size(1000, 700),
        Size(1400, 900),
      ]) {
        await _pumpPage(tester, size);
        expect(find.text('Tickets'), findsOneWidget);
        expect(find.byType(TicketsBoard), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'tamaño $size');
      }
    });
  });
}
