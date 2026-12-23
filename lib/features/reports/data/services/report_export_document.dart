import '../../../../core/export/export_models.dart';
import '../../../../core/models/ticket_catalog.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/honduras_time.dart';
import '../../domain/entities/report_models.dart';
import '../../../tickets/domain/entities/ticket.dart';

List<String> _estadosExportados(ReportSnapshot snapshot, TicketCatalog? catalog) =>
    catalog?.activeEstados.map((item) => item.clave).toList() ?? snapshot.estados;

List<String> _prioridadesExportadas(ReportSnapshot snapshot, TicketCatalog? catalog) =>
    catalog?.activePrioridades.map((item) => item.clave).toList() ?? snapshot.prioridades;

String _prettyLabel(String value) => value
    .replaceAll('_', ' ')
    .toLowerCase()
    .split(' ')
    .where((word) => word.isNotEmpty)
    .map((word) => word[0].toUpperCase() + word.substring(1))
    .join(' ');

String _estadoLabel(String estado) => _prettyLabel(estado);
String _prioridadLabel(String prioridad) => _prettyLabel(prioridad);

List<String> filterLines(ReportFilter filter) {
  final lines = <String>[];
  if (filter.desde != null || filter.hasta != null) {
    final desde = filter.desde == null ? 'Inicio' : formatFechaCorta(filter.desde!.toIso8601String());
    final hasta = filter.hasta == null ? 'Hoy' : formatFechaCorta(filter.hasta!.toIso8601String());
    lines.add('Rango de fechas: $desde - $hasta');
  }
  if (filter.estado != null) lines.add('Estado: ${_estadoLabel(filter.estado!)}');
  if (filter.prioridad != null) lines.add('Prioridad: ${_prioridadLabel(filter.prioridad!)}');
  if (filter.idDepartamento != null) {
    lines.add('Departamento: ${filter.departamentoNombre ?? 'ID ${filter.idDepartamento}'}');
  }
  if (filter.idTecnico != null) {
    lines.add('Técnico: ${filter.tecnicoNombre ?? 'ID ${filter.idTecnico}'}');
  }
  if (lines.isEmpty) lines.add('Sin filtros: todos los tickets');
  return lines;
}

ExportDocument buildReportExportDocument({
  required ReportSnapshot snapshot,
  required ReportFilter filter,
  TicketCatalog? catalog,
  String? generatedBy,
  String? department,
}) {
  final now = formatAhoraHonduras(conSegundos: true);
  final totalsByPriority = {for (final entry in snapshot.porPrioridad) entry.clave: entry.total};

  return ExportDocument(
    title: 'Reporte general de tickets',
    subtitle: 'Macsa Tickets',
    folio: 'REP-${_fileStamp()}',
    generatedAtIsoHonduras: now,
    generatedBy: (generatedBy ?? '').trim().isNotEmpty ? generatedBy!.trim() : 'Usuario del sistema',
    department: (department ?? '').trim().isNotEmpty ? department!.trim() : (filter.departamentoNombre ?? ''),
    fileBaseName: 'reporte_macsa_${_fileStamp()}',
    meta: [
      ExportMeta(label: 'Filtros aplicados', value: filterLines(filter).join(' | ')),
      ExportMeta(label: 'Total de tickets', value: '${snapshot.tickets.length}'),
      ExportMeta(label: 'Rango desde', value: filter.desde == null ? 'Inicio' : formatFechaCorta(filter.desde!.toIso8601String())),
      ExportMeta(label: 'Rango hasta', value: filter.hasta == null ? 'Hoy' : formatFechaCorta(filter.hasta!.toIso8601String())),
    ],
    sections: [
      ExportSection(
        title: 'Resumen por estado',
        columns: const [
          ExportColumn('Estado', widthFlex: 3),
          ExportColumn('Total', widthFlex: 1, numeric: true, sum: true),
        ],
        rows: [
          for (final estado in _estadosExportados(snapshot, catalog))
            [ExportCell.text(_estadoLabel(estado)), ExportCell.intNum(snapshot.totalesPorEstado[estado] ?? 0)],
        ],
      ),
      ExportSection(
        title: 'Resumen por prioridad',
        columns: const [
          ExportColumn('Prioridad', widthFlex: 3),
          ExportColumn('Total', widthFlex: 1, numeric: true, sum: true),
        ],
        rows: [
          for (final p in _prioridadesExportadas(snapshot, catalog))
            [ExportCell.text(_prioridadLabel(p)), ExportCell.intNum(totalsByPriority[p] ?? 0)],
        ],
      ),
      ExportSection(
        title: 'Tickets por centro de costo',
        columns: const [
          ExportColumn('Centro de costo', widthFlex: 3),
          ExportColumn('Total', widthFlex: 1, numeric: true, sum: true),
        ],
        rows: [
          for (final e in snapshot.porCentroCosto)
            [ExportCell.text(e.clave.isEmpty ? 'Sin datos' : e.clave), ExportCell.intNum(e.total)],
        ],
      ),
      ExportSection(
        title: 'Detalle de tickets',
        columns: const [
          ExportColumn('ID', widthFlex: 0.7, numeric: true),
          ExportColumn('Código', widthFlex: 1.1),
          ExportColumn('Fecha creación', widthFlex: 1.4),
          ExportColumn('Departamento', widthFlex: 1.4),
          ExportColumn('Solicitante', widthFlex: 1.5),
          ExportColumn('Empleado', widthFlex: 1.5),
          ExportColumn('Área / Centro de costo', widthFlex: 1.6),
          ExportColumn('Equipo afectado', widthFlex: 1.6),
          ExportColumn('Técnico', widthFlex: 1.3),
          ExportColumn('Prioridad', widthFlex: 0.9),
          ExportColumn('Estado', widthFlex: 1.0),
          ExportColumn('Asunto', widthFlex: 2.2),
          ExportColumn('Descripción', widthFlex: 2.4),
          ExportColumn('Fecha de resolución', widthFlex: 1.4),
        ],
        rows: [
          for (final t in snapshot.tickets) _ticketRow(t),
        ],
        caption: 'Total de registros: ${snapshot.tickets.length}',
      ),
    ],
  );
}

List<ExportCell> _ticketRow(Ticket t) {
  return [
    ExportCell.intNum(t.idTicket),
    ExportCell.text(t.folio.isEmpty ? '—' : t.folio),
    ExportCell.text(formatFecha(t.fechaCreacion)),
    ExportCell.text(t.nombreDepartamento.isEmpty ? '—' : t.nombreDepartamento),
    ExportCell.text(t.solicitante.isEmpty ? '—' : t.solicitante),
    ExportCell.text(t.empleadoLabel.isEmpty ? '—' : t.empleadoLabel),
    ExportCell.text(t.areaCentroCostoLabel.isEmpty ? '—' : t.areaCentroCostoLabel),
    ExportCell.text(t.nombreEquipo.isNotEmpty ? t.nombreEquipo : (t.codigoActivo.isEmpty ? '—' : t.codigoActivo)),
    ExportCell.text((t.tecnico ?? '').trim().isNotEmpty ? t.tecnico!.trim() : 'Sin asignar'),
    ExportCell.text(_prioridadLabel(t.prioridad)),
    ExportCell.text(_estadoLabel(t.estado)),
    ExportCell.text(t.asunto.isEmpty ? '—' : t.asunto),
    ExportCell.text(t.descripcionProblema.isEmpty ? '—' : t.descripcionProblema),
    ExportCell.text(t.fechaResolucion == null ? 'Sin datos' : formatFecha(t.fechaResolucion)),
  ];
}

String _fileStamp() {
  final n = HondurasTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${n.year}${two(n.month)}${two(n.day)}_${two(n.hour)}${two(n.minute)}${two(n.second)}';
}
