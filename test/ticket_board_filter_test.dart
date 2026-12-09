import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/features/tickets/domain/entities/ticket.dart';
import 'package:macsa_tickets_app/features/tickets/presentation/providers/tickets_provider.dart';

Ticket _ticket(String estado) {
  return Ticket(
    idTicket: 1,
    asunto: 'Impresora sin tinta',
    descripcionProblema: 'La impresora no imprime',
    prioridad: 'MEDIA',
    estado: estado,
    fechaCreacion: '2026-11-20T09:00:00.000Z',
    fechaActualizacion: '2026-11-20T09:00:00.000Z',
    idSolicitante: 1,
    solicitante: 'Juan Perez',
    usuarioSolicitante: 'jperez',
    idEquipo: 1,
    codigoActivo: 'EQ-001',
    nombreEquipo: 'Impresora',
    categoriaEquipo: 'Impresora',
    idCategoria: 1,
    nombreCategoria: 'Hardware',
    idDepartamento: 1,
    nombreDepartamento: 'Administracion',
    totalAdjuntos: 0,
  );
}

void main() {
  group('filtros del tablero de tickets', () {
    test('Todos incluye cualquier estado', () {
      for (final estado in [
        'ABIERTO',
        'ASIGNADO',
        'EN_PROCESO',
        'RESUELTO',
        'CERRADO',
        'CANCELADO',
      ]) {
        expect(TicketBoardFilter.todos.matches(_ticket(estado)), isTrue);
      }
    });

    test('Pendiente agrupa abiertos y asignados', () {
      expect(TicketBoardFilter.pendiente.matches(_ticket('ABIERTO')), isTrue);
      expect(TicketBoardFilter.pendiente.matches(_ticket('ASIGNADO')), isTrue);
      expect(
        TicketBoardFilter.pendiente.matches(_ticket('EN_PROCESO')),
        isFalse,
      );
      expect(TicketBoardFilter.pendiente.matches(_ticket('RESUELTO')), isFalse);
    });

    test('Resuelto y Cancelado corresponden a sus columnas', () {
      for (final estado in ['RESUELTO', 'CERRADO']) {
        expect(TicketBoardFilter.resuelto.matches(_ticket(estado)), isTrue);
      }
      expect(TicketBoardFilter.resuelto.matches(_ticket('CANCELADO')), isFalse);
      expect(TicketBoardFilter.cancelado.matches(_ticket('CANCELADO')), isTrue);
      expect(TicketBoardFilter.cancelado.matches(_ticket('RESUELTO')), isFalse);
    });

    test('Terminados agrupa resueltos, cerrados y cancelados', () {
      for (final estado in ['RESUELTO', 'CERRADO', 'CANCELADO']) {
        expect(TicketBoardFilter.terminados.matches(_ticket(estado)), isTrue);
      }
      expect(TicketBoardFilter.terminados.matches(_ticket('ABIERTO')), isFalse);
      expect(
        TicketBoardFilter.terminados.matches(_ticket('EN_PROCESO')),
        isFalse,
      );
    });

    test('En proceso solo incluye el estado EN_PROCESO', () {
      expect(
        TicketBoardFilter.enProceso.matches(_ticket('EN_PROCESO')),
        isTrue,
      );
      expect(TicketBoardFilter.enProceso.matches(_ticket('ABIERTO')), isFalse);
      expect(TicketBoardFilter.enProceso.matches(_ticket('RESUELTO')), isFalse);
    });
  });
}
