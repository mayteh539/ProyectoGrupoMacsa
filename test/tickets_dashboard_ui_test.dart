import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/theme/app_theme.dart';
import 'package:macsa_tickets_app/features/assets/domain/entities/equipo.dart';
import 'package:macsa_tickets_app/features/assets/presentation/providers/assets_provider.dart';
import 'package:macsa_tickets_app/features/auth/domain/entities/usuario.dart';
import 'package:macsa_tickets_app/features/auth/presentation/providers/auth_provider.dart';
import 'package:macsa_tickets_app/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:macsa_tickets_app/features/notifications/domain/entities/notificacion.dart';
import 'package:macsa_tickets_app/features/notifications/presentation/providers/notifications_provider.dart';
import 'package:macsa_tickets_app/features/reports/presentation/pages/dashboard_page.dart';
import 'package:macsa_tickets_app/features/reports/presentation/providers/reports_provider.dart';
import 'package:macsa_tickets_app/features/tickets/domain/entities/ticket.dart';
import 'package:macsa_tickets_app/features/tickets/presentation/pages/tickets_page.dart';
import 'package:macsa_tickets_app/features/tickets/presentation/providers/tickets_provider.dart';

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

class _FakeTicketsNotifier extends TicketsNotifier {
  _FakeTicketsNotifier(this._items);

  final List<Ticket> _items;

  @override
  Future<TicketsPageData> build() async {
    final boardFilter = ref.watch(ticketBoardFilterProvider);
    final filtrados = ordenarTicketsPorLlegada(
      _items.where(boardFilter.matches),
    );
    return TicketsPageData(
      items: filtrados,
      page: 1,
      totalPages: 1,
      total: filtrados.length,
    );
  }
}

class _FakeAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => const AuthState(
    status: AuthStatus.authenticated,
    user: Usuario(
      idUsuario: 1,
      nombreCompleto: 'Admin TI',
      usuario: 'admin',
      rol: 'ADMIN_IT',
      idRol: 1,
      idDepartamento: 1,
      departamento: 'TI',
      activo: true,
    ),
  );
}

Ticket _ticket({
  required int id,
  required String estado,
  required String prioridad,
  String? tecnico,
}) {
  return Ticket(
    idTicket: id,
    codigoTicket: 'TCK-2026-000$id',
    asunto: 'Incidencia $id ($estado)',
    descripcionProblema: 'Detalle de prueba',
    prioridad: prioridad,
    estado: estado,
    fechaCreacion: '2026-12-10T09:0$id:00.000Z',
    fechaActualizacion: '2026-12-10T09:0$id:00.000Z',
    idSolicitante: 4,
    solicitante: 'María López',
    usuarioSolicitante: 'mlopez',
    idEquipo: 10,
    codigoActivo: 'EQ-010',
    nombreEquipo: 'Laptop',
    categoriaEquipo: 'Laptop',
    idCategoria: 1,
    nombreCategoria: 'Hardware',
    idDepartamento: 1,
    nombreDepartamento: 'Producción',
    tecnico: tecnico,
    totalAdjuntos: 0,
  );
}

final _sampleTickets = <Ticket>[
  _ticket(id: 1, estado: 'ABIERTO', prioridad: 'BAJA'),
  _ticket(
    id: 2,
    estado: 'EN_PROCESO',
    prioridad: 'MEDIA',
    tecnico: 'Carlos Ruiz',
  ),
  _ticket(id: 3, estado: 'RESUELTO', prioridad: 'ALTA', tecnico: 'Carlos Ruiz'),
  _ticket(id: 4, estado: 'CANCELADO', prioridad: 'CRITICA'),
];

Future<void> _mountTickets(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(_FakeAuthNotifier.new),
        ticketsProvider.overrideWith(
          () => _FakeTicketsNotifier(_sampleTickets),
        ),
        ticketSummaryProvider.overrideWith(
          (ref) async => const TicketSummary(
            total: 4,
            abiertos: 1,
            asignados: 0,
            enProceso: 1,
            resueltos: 1,
            cerrados: 0,
            cancelados: 1,
            pendientesEncuesta: 1,
          ),
        ),
        notificationsRepositoryProvider.overrideWith(
          (ref) => _FakeNotificationsRepository(),
        ),
      ],
      child: MaterialApp(theme: AppTheme.light, home: const TicketsPage()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('colores corporativos de prioridad coinciden con la especificacion', () {
    final baja = AppTheme.priorityColors('BAJA');
    expect(baja.background, const Color(0xFFDCFCE7));
    expect(baja.border, const Color(0xFF4ADE80));
    expect(baja.foreground, const Color(0xFF166534));
    expect(AppTheme.priorityAccent('BAJA'), const Color(0xFF22C55E));

    final media = AppTheme.priorityColors('MEDIA');
    expect(media.background, const Color(0xFFFEF9C3));
    expect(media.border, const Color(0xFFFACC15));
    expect(media.foreground, const Color(0xFF854D0E));
    expect(AppTheme.priorityAccent('MEDIA'), const Color(0xFFEAB308));

    final alta = AppTheme.priorityColors('ALTA');
    expect(alta.background, const Color(0xFFFFEDD5));
    expect(alta.border, const Color(0xFFFB923C));
    expect(alta.foreground, const Color(0xFF9A3412));
    expect(AppTheme.priorityAccent('ALTA'), const Color(0xFFF97316));

    final critica = AppTheme.priorityColors('CRITICA');
    expect(critica.background, const Color(0xFFFEE2E2));
    expect(critica.border, const Color(0xFFF87171));
    expect(critica.foreground, const Color(0xFF991B1B));
    expect(AppTheme.priorityAccent('CRITICA'), const Color(0xFFEF4444));
  });

  test('el aviso de ticket resuelto usa la paleta morada', () {
    expect(AppTheme.resolved, const Color(0xFF6D28D9));
    expect(AppTheme.resolvedSoft, const Color(0xFFF5F3FF));
    expect(AppTheme.resolvedBorder, const Color(0xFFDDD6FE));
  });

  test('las graficas de barras usan azul petroleo unificado', () {
    expect(AppTheme.chartBar, const Color(0xFF0F4C81));
    expect(AppTheme.chartBarSoft, const Color(0xFF4A7FB3));
    expect(AppTheme.chartBarTrack, const Color(0xFFE6EFF8));
  });

  testWidgets('Tickets muestra filtros horizontales sin desbordar en 320 px', (
    tester,
  ) async {
    await _mountTickets(tester, const Size(320, 720));

    expect(tester.takeException(), isNull);
    for (final label in [
      'Todos',
      'Pendiente',
      'En proceso',
      'Resuelto',
      'Cancelado',
      'Terminados',
    ]) {
      expect(find.text(label), findsWidgets);
    }
    expect(find.text('Sin asignar'), findsWidgets);

    final terminados = find.text('Terminados').first;
    await tester.ensureVisible(terminados);
    await tester.pumpAndSettle();
    await tester.tap(terminados);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Incidencia 3 (RESUELTO)'), findsOneWidget);
    expect(find.text('Incidencia 4 (CANCELADO)'), findsOneWidget);
    expect(find.text('Incidencia 1 (ABIERTO)'), findsNothing);
  });

  testWidgets('Tickets muestra filas compactas y filtro en escritorio', (
    tester,
  ) async {
    await _mountTickets(tester, const Size(1280, 800));

    expect(tester.takeException(), isNull);
    expect(find.text('TÉCNICO'), findsOneWidget);
    expect(find.text('Sin asignar'), findsWidgets);
    expect(find.text('Prioridad: Baja'), findsOneWidget);
    expect(find.text('Prioridad: Media'), findsOneWidget);
    expect(find.text('Prioridad: Alta'), findsOneWidget);
    expect(find.text('Prioridad: Crítica'), findsOneWidget);
  });

  testWidgets('Dashboard omite hora suelta redundante junto al area', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardTicketsProvider.overrideWith((ref) async => _sampleTickets),
          departamentosProvider.overrideWith(
            (ref) async => const <Departamento>[
              Departamento(
                idDepartamento: 1,
                nombreDepartamento: 'TI',
                activo: true,
              ),
            ],
          ),
          notificationsRepositoryProvider.overrideWith(
            (ref) => _FakeNotificationsRepository(),
          ),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const DashboardPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Área: Todos'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^\d{2}:\d{2}$')), findsNothing);
  });
}
