import 'package:flutter_test/flutter_test.dart';

import 'package:macsa_tickets_app/features/reports/domain/entities/dashboard_snapshot.dart';
import 'package:macsa_tickets_app/features/tickets/domain/entities/ticket.dart';

Ticket _ticket({
  required int id,
  required String fecha,
  required int idDepartamento,
  required String estado,
}) {
  return Ticket(
    idTicket: id,
    codigoTicket: 'TCK-$id',
    asunto: 'Ticket $id',
    descripcionProblema: 'Descripcion de prueba',
    prioridad: 'ALTA',
    estado: estado,
    fechaCreacion: fecha,
    fechaActualizacion: fecha,
    idSolicitante: 4,
    solicitante: 'Solicitante',
    usuarioSolicitante: 'solicitante1',
    idEquipo: 16,
    codigoActivo: 'EQ-011',
    nombreEquipo: 'Bascula',
    categoriaEquipo: 'Falla',
    idCategoria: 14,
    nombreCategoria: 'Falla de telefonia',
    idDepartamento: idDepartamento,
    nombreDepartamento: idDepartamento == 1 ? 'Produccion' : 'Recepcion',
    totalAdjuntos: 0,
  );
}

void main() {
  final ahora = DateTime(2026, 11, 30, 12);
  final tickets = [
    _ticket(
      id: 1,
      fecha: '2026-11-30T09:00:00',
      idDepartamento: 1,
      estado: 'ABIERTO',
    ),
    _ticket(
      id: 2,
      fecha: '2026-11-20T09:00:00',
      idDepartamento: 1,
      estado: 'RESUELTO',
    ),
    _ticket(
      id: 3,
      fecha: '2026-10-15T09:00:00',
      idDepartamento: 2,
      estado: 'ABIERTO',
    ),
  ];

  test('Dashboard filtra por periodo de creacion', () {
    final snapshot = DashboardSnapshot.fromTickets(
      tickets,
      desde: DashboardPeriod.hoy.startOf(ahora),
      hasta: ahora,
      period: DashboardPeriod.hoy,
    );
    expect(snapshot.kpis.total, 1);
    expect(snapshot.kpis.pendientes, 1);
  });

  test('Dashboard filtra por id de departamento', () {
    final snapshot = DashboardSnapshot.fromTickets(
      tickets,
      desde: DashboardPeriod.esteAnio.startOf(ahora),
      hasta: ahora,
      period: DashboardPeriod.esteAnio,
      idDepartamento: 1,
      departamentoNombre: 'Produccion',
    );
    expect(snapshot.kpis.total, 2);
    expect(snapshot.porDepartamento.map((item) => item.nombre), ['Produccion']);
  });

  test('Dashboard sin tickets en el rango devuelve cero y tendencia', () {
    final snapshot = DashboardSnapshot.fromTickets(
      const [],
      desde: DashboardPeriod.sieteDias.startOf(ahora),
      hasta: ahora,
      period: DashboardPeriod.sieteDias,
    );
    expect(snapshot.kpis.total, 0);
    expect(snapshot.tendencia, hasLength(7));
  });

  test('Dashboard en vivo no restringe por rango historico', () {
    expect(DashboardPeriod.enVivo.label, '● En vivo');
    expect(DashboardPeriod.enVivo.startOfOrNull(ahora), isNull);

    final snapshot = DashboardSnapshot.fromTickets(
      tickets,
      period: DashboardPeriod.enVivo,
    );
    expect(snapshot.desde, isNull);
    expect(snapshot.hasta, isNull);
    expect(snapshot.kpis.total, 3);
    expect(snapshot.tendencia, hasLength(12));
  });
}
