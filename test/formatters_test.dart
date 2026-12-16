import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/models/paged_result.dart';
import 'package:macsa_tickets_app/core/utils/formatters.dart';
import 'package:macsa_tickets_app/core/utils/validators.dart';
import 'package:macsa_tickets_app/features/tickets/domain/entities/ticket.dart';

void main() {
  group('formatters', () {
    test('formatFecha usa hora de Honduras con a. m. / p. m.', () {
      expect(formatFecha('2026-01-01T18:30:00Z'), '01/01/2026 12:30 p. m.');
      expect(formatFecha('2026-01-01T00:30:00Z'), '31/12/2025 06:30 p. m.');
      expect(formatFecha('2026-01-01T09:05:00'), '01/01/2026 09:05 a. m.');
      expect(formatFecha('2026-01-01'), '01/01/2026');
    });

    test('formatHora y formatFechaSegundos conservan el meridiem', () {
      expect(formatHora('2026-01-01T13:07:00Z'), '07:07 a. m.');
      expect(
        formatFechaSegundos('2026-01-01T13:07:09Z'),
        '01/01/2026 07:07:09 a. m.',
      );
      expect(formatHora('2026-01-01T13:07:09'), '01:07 p. m.');
    });

    test('formatDuracion convierte minutos a texto legible', () {
      expect(formatDuracion(null), 'Sin datos');
      expect(formatDuracion(45), '45 min');
      expect(formatDuracion(90), '1h 30m');
      expect(formatDuracion(60 * 26), '1d 2h');
    });

    test('iniciales toma la primera letra del nombre y del apellido', () {
      expect(iniciales('Juan Perez'), 'JP');
      expect(iniciales('Ana'), 'A');
      expect(iniciales('   '), '?');
    });

    test('siguienteCodigoEquipo sugiere el consecutivo con formato EQ-XXX', () {
      expect(siguienteCodigoEquipo(const []), 'EQ-001');
      expect(siguienteCodigoEquipo(const ['EQ-001', 'EQ-016']), 'EQ-017');
      expect(siguienteCodigoEquipo(const ['EQ-099', 'sin-codigo']), 'EQ-100');
    });
  });

  group('validators', () {
    test('required rechaza vacios', () {
      expect(Validators.required(''), isNotNull);
      expect(Validators.required('valor'), isNull);
    });

    test('email valida el formato', () {
      expect(Validators.email('mal-correo'), isNotNull);
      expect(Validators.email('usuario@grupomacsa.com'), isNull);
    });
  });

  group('PagedResult', () {
    test('mapea datos y metadatos', () {
      final result = PagedResult<int>.fromJson({
        'data': [
          {'valor': 1},
          {'valor': 2},
        ],
        'meta': {'page': 1, 'limit': 20, 'total': 2, 'totalPages': 1},
      }, (json) => json['valor'] as int);

      expect(result.data, [1, 2]);
      expect(result.total, 2);
      expect(result.hasMore, isFalse);
    });
  });

  group('Ticket', () {
    test('folio y pendienteEncuesta derivan del estado', () {
      const ticket = Ticket(
        idTicket: 7,
        asunto: 'Sin red',
        descripcionProblema: 'No hay conexion',
        prioridad: 'ALTA',
        estado: 'RESUELTO',
        fechaCreacion: '2026-01-01T10:00:00Z',
        fechaActualizacion: '2026-01-01T11:00:00Z',
        idSolicitante: 4,
        solicitante: 'Solicitante Uno',
        usuarioSolicitante: 'solicitante1',
        idEquipo: 1,
        codigoActivo: 'PC-001',
        nombreEquipo: 'PC Empaque',
        categoriaEquipo: 'PC',
        idCategoria: 1,
        nombreCategoria: 'Red',
        idDepartamento: 1,
        nombreDepartamento: 'Produccion',
        totalAdjuntos: 0,
      );

      expect(ticket.folio, 'TCK-7');
      expect(ticket.pendienteEncuesta, isTrue);
      expect(ticket.estaResuelto, isTrue);
      expect(ticket.estaCerrado, isFalse);
    });
  });
}
