import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/features/reports/domain/entities/report_models.dart';
import 'package:macsa_tickets_app/features/tickets/domain/entities/ticket.dart';

Ticket _ticket({
  required int id,
  required String estado,
  String prioridad = 'MEDIA',
  String departamento = 'Sistemas',
  String areaCentroCosto = 'Administracion',
  String equipo = 'Laptop',
  int idEquipo = 1,
  int idSolicitante = 10,
  String? tecnico,
  int? minutosResolucion,
  int? nivelSatisfaccion,
}) {
  return Ticket(
    idTicket: id,
    asunto: 'Asunto $id',
    descripcionProblema: 'Descripcion $id',
    prioridad: prioridad,
    estado: estado,
    fechaCreacion:
        '2026-03-0$id'
        'T09:00:00.000Z',
    fechaActualizacion:
        '2026-03-0$id'
        'T10:00:00.000Z',
    idSolicitante: idSolicitante,
    solicitante: 'Solicitante $idSolicitante',
    usuarioSolicitante: 'user$idSolicitante',
    idEquipo: idEquipo,
    codigoActivo: 'EQ-00$idEquipo',
    nombreEquipo: equipo,
    categoriaEquipo: 'Computo',
    idCategoria: 1,
    nombreCategoria: 'Hardware',
    idDepartamento: 1,
    nombreDepartamento: departamento,
    areaCentroCosto: areaCentroCosto,
    totalAdjuntos: 0,
    idTecnicoAsignado: tecnico == null ? null : 100,
    tecnico: tecnico,
    minutosResolucion: minutosResolucion,
    nivelSatisfaccion: nivelSatisfaccion,
    solucionoProblema: nivelSatisfaccion == null
        ? null
        : nivelSatisfaccion >= 4,
    fechaResolucion: minutosResolucion == null
        ? null
        : DateTime.parse('2026-03-0${id}T09:00:00.000Z')
              .add(Duration(minutes: minutosResolucion))
              .toIso8601String(),
  );
}

void main() {
  group('ReportFilter', () {
    test('toQueryParameters envia solo los filtros soportados por la API', () {
      const filter = ReportFilter(
        desde: null,
        hasta: null,
        estado: null,
        idDepartamento: null,
        departamentoNombre: null,
        prioridad: null,
        idTecnico: null,
        tecnicoNombre: null,
      );
      expect(filter.toQueryParameters(), isEmpty);
      expect(filter.tieneFiltros, isFalse);

      final conFiltros = ReportFilter(
        desde: DateTime(2026, 3, 1),
        hasta: DateTime(2026, 3, 31, 23, 59),
        estado: 'RESUELTO',
        idDepartamento: 5,
        departamentoNombre: 'Sistemas',
        prioridad: 'ALTA',
        idTecnico: 7,
        tecnicoNombre: 'Ana Lopez',
      );

      expect(conFiltros.tieneFiltros, isTrue);
      expect(conFiltros.toQueryParameters(), {
        'desde': '2026-03-01',
        'hasta': '2026-03-31',
        'estado': 'RESUELTO',
        'prioridad': 'ALTA',
        'id_departamento': 5,
        'id_tecnico': 7,
      });
    });

    test('copyWith permite limpiar cada filtro', () {
      final filter = ReportFilter(
        desde: DateTime(2026, 3, 1),
        estado: 'ABIERTO',
        idDepartamento: 2,
        departamentoNombre: 'Redes',
        idTecnico: 3,
        tecnicoNombre: 'Juan',
      );

      final sinFecha = filter.copyWith(clearDesde: true);
      expect(sinFecha.desde, isNull);
      expect(sinFecha.estado, 'ABIERTO');

      final limpio = filter.copyWith(
        clearEstado: true,
        clearDepartamento: true,
        clearTecnico: true,
      );
      expect(limpio.estado, isNull);
      expect(limpio.idDepartamento, isNull);
      expect(limpio.departamentoNombre, isNull);
      expect(limpio.idTecnico, isNull);
      expect(limpio.tecnicoNombre, isNull);
    });
  });

  group('ReportSnapshot.fromTickets', () {
    test('consolida totales, agrupaciones y resumen de los mismos tickets', () {
      final tickets = [
        _ticket(id: 1, estado: 'ABIERTO', prioridad: 'ALTA'),
        _ticket(
          id: 2,
          estado: 'RESUELTO',
          prioridad: 'ALTA',
          tecnico: 'Ana',
          minutosResolucion: 60,
          nivelSatisfaccion: 5,
        ),
        _ticket(
          id: 3,
          estado: 'CERRADO',
          prioridad: 'BAJA',
          tecnico: 'Ana',
          minutosResolucion: 120,
          nivelSatisfaccion: 4,
          areaCentroCosto: 'Produccion',
        ),
        _ticket(
          id: 4,
          estado: 'ABIERTO',
          prioridad: 'ALTA',
          departamento: 'Redes',
          equipo: 'Switch',
          idEquipo: 2,
          idSolicitante: 11,
          areaCentroCosto: 'Produccion',
        ),
      ];

      final snapshot = ReportSnapshot.fromTickets(tickets);

      expect(snapshot.tickets, hasLength(4));
      expect(snapshot.totalesPorEstado['ABIERTO'], 2);
      expect(snapshot.totalesPorEstado['RESUELTO'], 1);
      expect(snapshot.totalesPorEstado['CERRADO'], 1);
      expect(snapshot.totalesPorEstado['CANCELADO'], isNull);
      expect(snapshot.estados, containsAll(['ABIERTO', 'RESUELTO', 'CERRADO']));
      expect(snapshot.prioridades, containsAll(['ALTA', 'BAJA']));
      expect(snapshot.resumen.totalTickets, 4);
      expect(snapshot.resumen.activos, 2);
      expect(snapshot.resumen.resueltos, 1);
      expect(snapshot.resumen.cerrados, 1);
      expect(snapshot.resumen.promedioMinutosResolucion, 90);
      expect(snapshot.satisfaccion.totalEncuestas, 2);
      expect(snapshot.satisfaccion.promedioSatisfaccion, 4.5);
      expect(snapshot.satisfaccion.solucionados, 2);

      expect(snapshot.porPrioridad.first.clave, 'ALTA');
      expect(snapshot.porPrioridad.first.total, 3);
      expect(
        snapshot.porDepartamento.map((e) => e.clave),
        containsAll(['Sistemas', 'Redes']),
      );
      expect(
        snapshot.porCentroCosto.map((e) => e.clave),
        containsAll(['Administracion', 'Produccion']),
      );
      expect(snapshot.porCentroCosto.first.total, 2);
      expect(snapshot.topEquipos.first.nombreEquipo, 'Laptop');
      expect(snapshot.topEquipos.first.totalTickets, 3);
      expect(snapshot.topRequesters.first.totalTickets, 3);
      expect(snapshot.tiemposResolucion, hasLength(1));
      expect(snapshot.tiemposResolucion.single.promedioMinutos, 90);
      expect(snapshot.tiemposResolucion.single.label, 'Hardware');
      expect(snapshot.tiemposResolucion.single.muestras, 2);
      expect(snapshot.tiemposResolucionPorPrioridad, hasLength(4));
      final alta = snapshot.tiemposResolucionPorPrioridad.firstWhere(
        (item) => item.key == 'ALTA',
      );
      final baja = snapshot.tiemposResolucionPorPrioridad.firstWhere(
        (item) => item.key == 'BAJA',
      );
      expect(alta.promedioMinutos, 60);
      expect(alta.muestras, 1);
      expect(baja.promedioMinutos, 120);
      expect(baja.muestras, 1);
    });

    test('un snapshot vacio no genera promedios ni agrupaciones', () {
      final snapshot = ReportSnapshot.fromTickets(const []);

      expect(snapshot.tickets, isEmpty);
      expect(snapshot.porEstado, isEmpty);
      expect(snapshot.topEquipos, isEmpty);
      expect(snapshot.tiemposResolucion, isEmpty);
      expect(snapshot.resumen.promedioMinutosResolucion, isNull);
      expect(snapshot.satisfaccion.promedioSatisfaccion, isNull);
      expect(
        snapshot.totalesPorEstado.values.every((total) => total == 0),
        isTrue,
      );
    });
  });
}
