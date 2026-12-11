import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/features/tickets/domain/entities/ticket.dart';
import 'package:macsa_tickets_app/features/tickets/presentation/providers/tickets_provider.dart';
import 'package:macsa_tickets_app/features/tickets/presentation/widgets/tickets_board.dart';

Ticket _ticket({
  required int id,
  required String estado,
  required String asunto,
  String prioridad = 'MEDIA',
  String? tecnico,
  String fecha = '2026-11-20T09:00:00.000Z',
}) {
  return Ticket(
    idTicket: id,
    asunto: asunto,
    descripcionProblema: '',
    prioridad: prioridad,
    estado: estado,
    fechaCreacion: fecha,
    fechaActualizacion: fecha,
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
  ValueChanged<Ticket>? onOpen,
  List<Ticket>? tickets,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final items = tickets ?? _tickets();

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: TicketsBoard(
          items: items,
          filter: filter,
          onOpen: onOpen ?? (_) {},
          hasMore: false,
          total: items.length,
          onLoadMore: () async {},
          onRefresh: () async {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('vista de tickets', () {
    testWidgets('muestra el listado unificado con etiquetas y aviso', (
      tester,
    ) async {
      await _pumpBoard(tester, const Size(1400, 900));

      // Encabezado de tabla en pantallas anchas.
      expect(find.text('TICKET'), findsOneWidget);
      expect(find.text('SOLICITANTE'), findsOneWidget);
      expect(find.text('TÉCNICO'), findsOneWidget);
      expect(find.text('FECHA'), findsOneWidget);
      expect(find.text('PRIORIDAD'), findsOneWidget);

      // Datos de los tickets.
      expect(find.text('TCK-1'), findsOneWidget);
      expect(find.text('Pendiente'), findsOneWidget);
      expect(find.text('En proceso'), findsOneWidget);
      expect(find.text('Resuelto'), findsOneWidget);
      expect(find.text('Cancelado'), findsOneWidget);
      expect(find.text('Prioridad: Baja'), findsOneWidget);
      expect(find.text('Prioridad: Media'), findsOneWidget);
      expect(find.text('Prioridad: Alta'), findsOneWidget);
      expect(find.text('Prioridad: Crítica'), findsOneWidget);
      expect(find.text('Sin asignar'), findsNWidgets(2));
      expect(find.text('4 ticket(s)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ordena por llegada y agrupa por estado en Todos', (
      tester,
    ) async {
      final desordenados = [
        _ticket(
          id: 1,
          estado: 'CANCELADO',
          asunto: 'Cancelado reciente',
          fecha: '2026-11-20T12:00:00.000Z',
        ),
        _ticket(
          id: 2,
          estado: 'EN_PROCESO',
          asunto: 'En proceso antiguo',
          fecha: '2026-11-18T08:00:00.000Z',
        ),
        _ticket(
          id: 3,
          estado: 'ABIERTO',
          asunto: 'Pendiente nuevo',
          fecha: '2026-11-20T09:00:00.000Z',
        ),
        _ticket(
          id: 4,
          estado: 'ABIERTO',
          asunto: 'Pendiente antiguo',
          fecha: '2026-11-17T07:00:00.000Z',
        ),
        _ticket(
          id: 5,
          estado: 'RESUELTO',
          asunto: 'Caso resuelto',
          fecha: '2026-11-19T10:00:00.000Z',
        ),
      ];

      await _pumpBoard(tester, const Size(1400, 900), tickets: desordenados);

      // Bloques de estado en orden lógico, con su conteo.
      expect(find.text('PENDIENTES · 2'), findsOneWidget);
      expect(find.text('EN PROCESO · 1'), findsOneWidget);
      expect(find.text('RESUELTOS · 1'), findsOneWidget);
      expect(find.text('CANCELADOS · 1'), findsOneWidget);

      // Dentro de cada bloque, llegada más reciente primero.
      final pendienteAntiguo = tester
          .getTopLeft(find.text('Pendiente antiguo'))
          .dy;
      final pendienteNuevo = tester.getTopLeft(find.text('Pendiente nuevo')).dy;
      final enProceso = tester.getTopLeft(find.text('En proceso antiguo')).dy;
      final resuelto = tester.getTopLeft(find.text('Caso resuelto')).dy;
      final cancelado = tester.getTopLeft(find.text('Cancelado reciente')).dy;

      expect(pendienteNuevo, lessThan(pendienteAntiguo));
      expect(pendienteAntiguo, lessThan(enProceso));
      expect(enProceso, lessThan(resuelto));
      expect(resuelto, lessThan(cancelado));
      expect(tester.takeException(), isNull);
    });

    testWidgets('filtra el contenido según la opción elegida', (tester) async {
      await _pumpBoard(
        tester,
        const Size(1400, 900),
        filter: TicketBoardFilter.resuelto,
      );
      expect(find.text('Resuelto'), findsOneWidget);
      expect(find.text('Ticket resuelto'), findsOneWidget);
      expect(find.text('Sin técnico asignado'), findsNothing);
      expect(find.text('Equipo en revisión'), findsNothing);
      expect(find.text('Ticket cancelado'), findsNothing);

      await _pumpBoard(
        tester,
        const Size(1400, 900),
        filter: TicketBoardFilter.terminados,
      );
      expect(find.text('Ticket resuelto'), findsOneWidget);
      expect(find.text('Ticket cancelado'), findsOneWidget);
      expect(find.text('Sin técnico asignado'), findsNothing);
      expect(find.text('Equipo en revisión'), findsNothing);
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
        expect(find.text('Sin técnico asignado'), findsOneWidget);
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

    testWidgets('distribuye filas sin desbordes en escritorio', (tester) async {
      for (final size in const [
        Size(860, 700),
        Size(1000, 700),
        Size(1024, 768),
        Size(1400, 900),
      ]) {
        await _pumpBoard(tester, size);
        expect(find.text('En proceso'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'tamaño $size');
      }
    });

    testWidgets('el menú de acciones abre el ticket', (tester) async {
      Ticket? abierto;
      await _pumpBoard(
        tester,
        const Size(1400, 900),
        onOpen: (ticket) => abierto = ticket,
      );

      await tester.tap(find.byTooltip('Acciones del ticket').first);
      await tester.pumpAndSettle();

      expect(find.text('Abrir ticket'), findsOneWidget);
      expect(find.text('Copiar folio'), findsOneWidget);
      expect(find.text('Asignar técnico'), findsOneWidget);

      await tester.tap(find.text('Abrir ticket'));
      await tester.pumpAndSettle();
      expect(abierto?.idTicket, 1);
      expect(tester.takeException(), isNull);
    });
  });
}
