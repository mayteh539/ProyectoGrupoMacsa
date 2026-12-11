import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/features/tickets/domain/entities/ticket.dart';
import 'package:macsa_tickets_app/features/tickets/presentation/providers/tickets_provider.dart';

Ticket _ticket(int id, String estado, String fecha) {
  return Ticket(
    idTicket: id,
    asunto: 'Ticket $id',
    descripcionProblema: '',
    prioridad: 'MEDIA',
    estado: estado,
    fechaCreacion: fecha,
    fechaActualizacion: fecha,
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
  group('orden de llegada del tablero', () {
    test('agrupa por estado y ordena por fecha de creación', () {
      final desordenados = [
        _ticket(1, 'CANCELADO', '2026-11-20T12:00:00.000Z'),
        _ticket(2, 'EN_PROCESO', '2026-11-18T08:00:00.000Z'),
        _ticket(3, 'ABIERTO', '2026-11-20T09:00:00.000Z'),
        _ticket(4, 'ABIERTO', '2026-11-17T07:00:00.000Z'),
        _ticket(5, 'RESUELTO', '2026-11-19T10:00:00.000Z'),
      ];

      final ordenados = ordenarTicketsPorLlegada(desordenados);

      expect(ordenados.map((t) => t.idTicket).toList(), [3, 4, 2, 5, 1]);
    });

    test('mantiene cancelado al final aunque sea el más reciente', () {
      final items = [
        _ticket(1, 'CANCELADO', '2026-12-01T00:00:00.000Z'),
        _ticket(2, 'ASIGNADO', '2026-11-01T00:00:00.000Z'),
        _ticket(3, 'CERRADO', '2026-11-15T00:00:00.000Z'),
      ];

      final ordenados = ordenarTicketsPorLlegada(items);

      expect(ordenados.map((t) => t.estado).toList(), [
        'ASIGNADO',
        'CERRADO',
        'CANCELADO',
      ]);
    });

    test('las fechas inválidas quedan al final del bloque, por folio', () {
      final items = [
        _ticket(9, 'ABIERTO', ''),
        _ticket(7, 'ABIERTO', '2026-11-20T09:00:00.000Z'),
        _ticket(8, 'ABIERTO', ''),
      ];

      final ordenados = ordenarTicketsPorLlegada(items);

      expect(ordenados.map((t) => t.idTicket).toList(), [7, 8, 9]);
    });

    test(
      'los grupos siguen el orden pendiente, proceso, resuelto, cancelado',
      () {
        expect(grupoEstadoTicket('ABIERTO'), 0);
        expect(grupoEstadoTicket('ASIGNADO'), 0);
        expect(grupoEstadoTicket('EN_PROCESO'), 1);
        expect(grupoEstadoTicket('RESUELTO'), 2);
        expect(grupoEstadoTicket('CERRADO'), 2);
        expect(grupoEstadoTicket('CANCELADO'), 3);
        expect(grupoEstadoTicket('OTRO'), 4);
      },
    );

    test('detecta solo los tickets que llegaron desde la ultima consulta', () {
      final anteriores = [
        _ticket(1, 'ABIERTO', '2026-11-20T09:00:00.000Z'),
        _ticket(2, 'EN_PROCESO', '2026-11-19T09:00:00.000Z'),
      ];
      final actuales = [
        _ticket(3, 'ABIERTO', '2026-11-21T09:00:00.000Z'),
        ...anteriores,
      ];

      expect(
        ticketsNuevos(
          anteriores,
          actuales,
        ).map((ticket) => ticket.idTicket).toList(),
        [3],
      );
      expect(ticketsNuevos(anteriores, anteriores), isEmpty);
      expect(ticketsNuevos(const [], actuales), hasLength(3));
    });
  });
}
