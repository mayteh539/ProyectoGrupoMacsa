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
  group('pestanas de tickets', () {
    test('Todos incluye cualquier estado', () {
      for (final estado in [
        'ABIERTO',
        'ASIGNADO',
        'EN_PROCESO',
        'RESUELTO',
        'CERRADO',
        'CANCELADO',
      ]) {
        expect(TicketTab.todos.matches(_ticket(estado)), isTrue);
      }
    });

    test('Pendientes agrupa abiertos y asignados', () {
      expect(TicketTab.pendientes.matches(_ticket('ABIERTO')), isTrue);
      expect(TicketTab.pendientes.matches(_ticket('ASIGNADO')), isTrue);
      expect(TicketTab.pendientes.matches(_ticket('EN_PROCESO')), isFalse);
      expect(TicketTab.pendientes.matches(_ticket('RESUELTO')), isFalse);
    });

    test('En proceso y Terminados son excluyentes', () {
      expect(TicketTab.enProceso.matches(_ticket('EN_PROCESO')), isTrue);
      expect(TicketTab.enProceso.matches(_ticket('ABIERTO')), isFalse);

      for (final estado in ['RESUELTO', 'CERRADO', 'CANCELADO']) {
        expect(TicketTab.terminados.matches(_ticket(estado)), isTrue);
        expect(TicketTab.enProceso.matches(_ticket(estado)), isFalse);
      }
      expect(TicketTab.terminados.matches(_ticket('ABIERTO')), isFalse);
    });
  });
}
