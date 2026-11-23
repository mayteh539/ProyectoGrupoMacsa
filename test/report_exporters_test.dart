import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/features/reports/data/services/report_exporters.dart';
import 'package:macsa_tickets_app/features/reports/domain/entities/report_models.dart';
import 'package:macsa_tickets_app/features/tickets/domain/entities/ticket.dart';

Ticket _ticket() {
  return const Ticket(
    idTicket: 1,
    asunto: 'No enciende',
    descripcionProblema: 'El equipo no enciende',
    prioridad: 'ALTA',
    estado: 'RESUELTO',
    fechaCreacion: '2026-03-01T09:00:00.000Z',
    fechaActualizacion: '2026-03-01T10:00:00.000Z',
    idSolicitante: 10,
    solicitante: 'Juan Perez',
    usuarioSolicitante: 'jperez',
    idEquipo: 1,
    codigoActivo: 'EQ-001',
    nombreEquipo: 'Laptop',
    categoriaEquipo: 'Computo',
    idCategoria: 1,
    nombreCategoria: 'Hardware',
    idDepartamento: 1,
    nombreDepartamento: 'Sistemas',
    totalAdjuntos: 0,
    tecnico: 'Ana Lopez',
    idTecnicoAsignado: 100,
    fechaResolucion: '2026-03-01T10:00:00.000Z',
    minutosResolucion: 60,
    nivelSatisfaccion: 5,
  );
}

void main() {
  group('report exporters', () {
    final filter = ReportFilter(
      desde: DateTime(2026, 3, 1),
      hasta: DateTime(2026, 3, 31),
      estado: 'RESUELTO',
    );
    final snapshot = ReportSnapshot.fromTickets([_ticket()]);

    test('buildExcelReport genera un xlsx con bytes y nombre validos', () {
      final file = buildExcelReport(snapshot, filter, '20260301_090000');

      expect(file.name, 'reporte_macsa_20260301_090000.xlsx');
      expect(file.mimeType, contains('spreadsheetml.sheet'));
      expect(file.bytes, isNotEmpty);
    });

    test('buildPdfReport genera un pdf con bytes y nombre validos', () async {
      final file = await buildPdfReport(snapshot, filter, '20260301_090000');

      expect(file.name, 'informe_macsa_20260301_090000.pdf');
      expect(file.mimeType, 'application/pdf');
      expect(file.bytes, isNotEmpty);
    });
  });
}
