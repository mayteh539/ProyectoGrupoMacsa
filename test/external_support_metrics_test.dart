import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/utils/formatters.dart';
import 'package:macsa_tickets_app/features/external_support/domain/entities/external_support_models.dart';
import 'package:macsa_tickets_app/features/reports/domain/entities/dashboard_snapshot.dart';
import 'package:macsa_tickets_app/features/reports/domain/entities/report_models.dart';
import 'package:macsa_tickets_app/features/tickets/domain/entities/ticket.dart';

Ticket _ticket(int id) {
  return Ticket(
    idTicket: id,
    asunto: 'Asunto $id',
    descripcionProblema: 'Descripción $id',
    prioridad: 'MEDIA',
    estado: 'RESUELTO',
    fechaCreacion: '2026-03-01T09:00:00.000',
    fechaActualizacion: '2026-03-01T11:00:00.000',
    fechaInicioAtencion: '2026-03-01T09:30:00.000',
    fechaResolucion: '2026-03-01T11:00:00.000',
    idSolicitante: 10,
    solicitante: 'Solicitante',
    usuarioSolicitante: 'user10',
    idEquipo: 1,
    codigoActivo: 'EQ-001',
    nombreEquipo: 'Laptop',
    categoriaEquipo: 'Cómputo',
    idCategoria: 1,
    nombreCategoria: 'Hardware',
    idDepartamento: 1,
    nombreDepartamento: 'Sistemas',
    areaCentroCosto: 'Administración',
    totalAdjuntos: 0,
  );
}

ExternalEscalation _escalacion({
  required int idTicket,
  required String folio,
  required String inicio,
  String? retorno,
  String proveedor = 'Proveedor Delta',
}) {
  return ExternalEscalation(
    id: 'esc_$folio',
    idTicket: idTicket,
    folioTicket: 'TCK-00$idTicket',
    idProveedorSistema: 'prov_1',
    nombreSistema: 'ERP',
    proveedor: proveedor,
    folioExterno: folio,
    estado: retorno == null
        ? ExternalEscalationStatus.enRevisionExterna
        : ExternalEscalationStatus.cerrado,
    fechaEscalacionIso: inicio,
    fechaRetornoIso: retorno,
    fechaCreacionIso: inicio,
    fechaActualizacionIso: inicio,
  );
}

void main() {
  group('Tiempo externo en métricas', () {
    test('ReportSnapshot separa el tiempo del proveedor del tiempo interno', () {
      final snapshot = ReportSnapshot.fromTickets(
        [_ticket(7)],
        escalaciones: [
          _escalacion(
            idTicket: 7,
            folio: 'CASE-778',
            inicio: '2026-03-01T10:00:00.000',
            retorno: '2026-03-01T11:40:00.000',
          ),
          // Ticket fuera del informe: no debe mezclarse en el promedio.
          _escalacion(
            idTicket: 8,
            folio: 'CASE-779',
            inicio: '2026-03-01T10:00:00.000',
            retorno: '2026-03-01T12:00:00.000',
          ),
        ],
      );

      expect(snapshot.resumen.promedioMinutosPrimeraRespuesta, 30);
      expect(snapshot.resumen.promedioMinutosResolucion, 120);
      expect(snapshot.resumen.promedioMinutosExterno, 100);
      expect(snapshot.resumen.muestrasExternas, 1);
      expect(snapshot.tiemposExternos, hasLength(1));
      expect(snapshot.tiemposExternos.single.label, 'Proveedor Delta — ERP');
      expect(snapshot.tiemposExternos.single.promedioMinutos, 100);
      expect(snapshot.tiemposExternos.single.muestras, 1);
    });

    test('sin fecha de retorno no hay promedio externo', () {
      final snapshot = ReportSnapshot.fromTickets(
        [_ticket(7)],
        escalaciones: [
          _escalacion(
            idTicket: 7,
            folio: 'CASE-780',
            inicio: '2026-03-01T10:00:00.000',
          ),
        ],
      );

      expect(snapshot.resumen.promedioMinutosExterno, isNull);
      expect(snapshot.resumen.muestrasExternas, 0);
      expect(formatDuracion(snapshot.resumen.promedioMinutosExterno), 'Sin datos');
    });

    test('DashboardSnapshot respeta el rango y los tickets visibles', () {
      final snapshot = DashboardSnapshot.fromTickets(
        [_ticket(7)],
        desde: DateTime(2026, 3, 1),
        hasta: DateTime(2026, 3, 31, 23, 59),
        period: DashboardPeriod.esteMes,
        escalaciones: [
          _escalacion(
            idTicket: 7,
            folio: 'CASE-778',
            inicio: '2026-03-01T10:00:00.000',
            retorno: '2026-03-01T11:40:00.000',
          ),
          // Fuera del rango del dashboard.
          _escalacion(
            idTicket: 7,
            folio: 'CASE-781',
            inicio: '2026-02-01T10:00:00.000',
            retorno: '2026-02-01T13:00:00.000',
          ),
          // Ticket que el dashboard no está mostrando.
          _escalacion(
            idTicket: 8,
            folio: 'CASE-782',
            inicio: '2026-03-01T10:00:00.000',
            retorno: '2026-03-01T13:00:00.000',
          ),
        ],
      );

      expect(snapshot.kpis.promedioMinutosExterno, 100);
      expect(snapshot.kpis.muestrasExternas, 1);
    });
  });
}
