import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/features/tickets/domain/entities/ticket.dart';
import 'package:macsa_tickets_app/features/tickets/presentation/providers/tickets_provider.dart';
import 'package:macsa_tickets_app/features/tickets/presentation/widgets/tickets_kanban_board.dart';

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
  _ticket(
    id: 1,
    estado: 'ABIERTO',
    asunto: 'Sin técnico asignado',
    prioridad: 'BAJA',
  ),
  _ticket(
    id: 2,
    estado: 'EN_PROCESO',
    asunto: 'Equipo en revisión',
    prioridad: 'CRITICA',
    tecnico: 'Ana López',
  ),
  _ticket(
    id: 3,
    estado: 'RESUELTO',
    asunto: 'Ticket resuelto',
    prioridad: 'ALTA',
    tecnico: 'Carlos Ruiz',
  ),
  _ticket(
    id: 4,
    estado: 'CANCELADO',
    asunto: 'Ticket cancelado',
    prioridad: 'MEDIA',
  ),
];

Future<void> _pumpBoard(
  WidgetTester tester,
  Size size, {
  TicketBoardFilter filter = TicketBoardFilter.todos,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final tickets = _tickets();

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: TicketsKanbanBoard(
          items: tickets,
          filter: filter,
          onOpen: (_) {},
          hasMore: false,
          total: tickets.length,
          onLoadMore: () async {},
          onRefresh: () async {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('tablero Kanban de tickets', () {
    testWidgets('usa Pendiente y muestra las 4 columnas con su contador', (
      tester,
    ) async {
      await _pumpBoard(tester, const Size(1400, 900));

      expect(find.text('Pendiente'), findsOneWidget);
      expect(find.text('En proceso'), findsOneWidget);
      expect(find.text('Resuelto'), findsOneWidget);
      expect(find.text('Cancelado'), findsOneWidget);
      expect(find.text('TCK-1'), findsOneWidget);
      expect(find.text('Prioridad: Baja'), findsOneWidget);
      expect(find.text('Prioridad: Media'), findsOneWidget);
      expect(find.text('Prioridad: Alta'), findsOneWidget);
      expect(find.text('Prioridad: Crítica'), findsOneWidget);
      expect(find.text('Requiere asignación de técnico'), findsOneWidget);
      expect(find.text('4 ticket(s) en el tablero'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('filtra columnas visibles según la opción elegida', (
      tester,
    ) async {
      await _pumpBoard(
        tester,
        const Size(1400, 900),
        filter: TicketBoardFilter.resuelto,
      );
      expect(find.text('Resuelto'), findsOneWidget);
      expect(find.text('Pendiente'), findsNothing);
      expect(find.text('En proceso'), findsNothing);
      expect(find.text('Cancelado'), findsNothing);

      await _pumpBoard(
        tester,
        const Size(1400, 900),
        filter: TicketBoardFilter.terminados,
      );
      expect(find.text('Resuelto'), findsOneWidget);
      expect(find.text('Cancelado'), findsOneWidget);
      expect(find.text('Pendiente'), findsNothing);
      expect(find.text('En proceso'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('no desborda en pantalla angosta de Android/iOS', (
      tester,
    ) async {
      for (final size in const [
        Size(280, 600),
        Size(320, 640),
        Size(390, 844),
        Size(480, 800),
      ]) {
        await _pumpBoard(tester, size);
        expect(find.text('Pendiente'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'tamaño $size');
      }
    });

    testWidgets('no desborda al filtrar una sola columna en móvil', (
      tester,
    ) async {
      await _pumpBoard(
        tester,
        const Size(320, 640),
        filter: TicketBoardFilter.cancelado,
      );
      expect(find.text('Cancelado'), findsOneWidget);
      expect(find.text('Pendiente'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'distribuye columnas sin desbordes en el umbral de escritorio',
      (tester) async {
        for (final size in const [Size(1000, 700), Size(1024, 768)]) {
          await _pumpBoard(tester, size);
          expect(find.text('En proceso'), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'tamaño $size');
        }
      },
    );
  });
}
