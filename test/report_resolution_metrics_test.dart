import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/features/reports/domain/entities/report_models.dart';
import 'package:macsa_tickets_app/features/tickets/domain/entities/ticket.dart';

Ticket _ticket({
  required int id,
  required String prioridad,
  required String categoria,
  required String estado,
  required String creado,
  String? inicioAtencion,
  String? resolucion,
}) {
  return Ticket(
    idTicket: id,
    asunto: 't$id',
    descripcionProblema: 'd',
    prioridad: prioridad,
    estado: estado,
    fechaCreacion: creado,
    fechaActualizacion: creado,
    idSolicitante: 1,
    solicitante: 'Solicitante',
    usuarioSolicitante: 'sol',
    idEquipo: 1,
    codigoActivo: 'EQ-1',
    nombreEquipo: 'PC',
    categoriaEquipo: 'TI',
    idCategoria: 1,
    nombreCategoria: categoria,
    idDepartamento: 1,
    nombreDepartamento: 'TI',
    totalAdjuntos: 0,
    fechaInicioAtencion: inicioAtencion,
    fechaResolucion: resolucion,
  );
}

void main() {
  group('ReportSnapshot tiempos de atención/resolución', () {
    test('calcula promedios con marcas reales en Honduras y omite faltantes', () {
      final snapshot = ReportSnapshot.fromTickets([
        _ticket(
          id: 1,
          prioridad: 'ALTA',
          categoria: 'Hardware',
          estado: 'RESUELTO',
          creado: '2026-06-10T14:00:00Z', // 08:00 HN
          inicioAtencion: '2026-06-10T14:30:00Z', // 30 min
          resolucion: '2026-06-10T16:00:00Z', // 120 min
        ),
        _ticket(
          id: 2,
          prioridad: 'CRITICA',
          categoria: 'Software',
          estado: 'CERRADO',
          creado: '2026-06-10T08:00:00-06:00',
          inicioAtencion: '2026-06-10T08:10:00-06:00', // 10 min
          resolucion: '2026-06-10T09:00:00-06:00', // 60 min
        ),
        _ticket(
          id: 3,
          prioridad: 'MEDIA',
          categoria: 'Hardware',
          estado: 'EN_PROCESO',
          creado: '2026-06-10T10:00:00-06:00',
          inicioAtencion: null, // sin primera respuesta
          resolucion: null,
        ),
      ]);

      expect(snapshot.resumen.promedioMinutosPrimeraRespuesta, 20); // (30+10)/2
      expect(snapshot.resumen.muestrasPrimeraRespuesta, 2);
      expect(snapshot.resumen.promedioMinutosResolucion, 90); // (120+60)/2
      expect(snapshot.resumen.muestrasResolucion, 2);

      final porPrioridad = {for (final m in snapshot.tiemposResolucionPorPrioridad) m.key: m};
      expect(porPrioridad['CRITICA']!.promedioMinutos, 60);
      expect(porPrioridad['ALTA']!.promedioMinutos, 120);
      expect(porPrioridad['MEDIA']!.promedioMinutos, isNull);
      expect(porPrioridad['MEDIA']!.muestras, 0);
      expect(porPrioridad['BAJA']!.promedioMinutos, isNull);

      final hardware = snapshot.tiemposResolucion.firstWhere((m) => m.label == 'Hardware');
      expect(hardware.promedioMinutos, 120);
      expect(hardware.muestras, 1);
    });

    test('sin datos devuelve nulls y no falla', () {
      final snapshot = ReportSnapshot.fromTickets([
        _ticket(
          id: 1,
          prioridad: 'BAJA',
          categoria: 'Red',
          estado: 'ABIERTO',
          creado: '2026-06-10T10:00:00-06:00',
        ),
      ]);

      expect(snapshot.resumen.promedioMinutosPrimeraRespuesta, isNull);
      expect(snapshot.resumen.promedioMinutosResolucion, isNull);
      expect(snapshot.resumen.muestrasPrimeraRespuesta, 0);
      expect(snapshot.resumen.muestrasResolucion, 0);
      expect(snapshot.tiemposResolucionPorPrioridad, hasLength(4));
    });
  });
}
