import 'package:excel/excel.dart' as xls;
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../core/models/ticket_catalog.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/report_models.dart';

List<String> _estadosExportados(
  ReportSnapshot snapshot,
  TicketCatalog? catalog,
) =>
    catalog?.activeEstados.map((item) => item.clave).toList() ??
    snapshot.estados;

List<String> _prioridadesExportadas(
  ReportSnapshot snapshot,
  TicketCatalog? catalog,
) =>
    catalog?.activePrioridades.map((item) => item.clave).toList() ??
    snapshot.prioridades;

enum ReportFileType { excel, pdf }

class ReportFile {
  const ReportFile({
    required this.name,
    required this.bytes,
    required this.mimeType,
  });

  final String name;
  final List<int> bytes;
  final String mimeType;
}

const _excelHeaders = <String>[
  'Código de ticket',
  'Fecha',
  'Departamento',
  'Empleado',
  'Área / Centro de costo',
  'Equipo afectado',
  'Técnico',
  'Prioridad',
  'Estado',
  'Asunto',
  'Fecha de resolución',
];

ReportFile buildExcelReport(
  ReportSnapshot snapshot,
  ReportFilter filter,
  String stamp, {
  TicketCatalog? catalog,
  String? generatedBy,
  DateTime? generatedAt,
}) {
  final emision = generatedAt ?? DateTime.now();
  final responsable = (generatedBy ?? '').trim().isEmpty
      ? 'Usuario del sistema'
      : generatedBy!.trim();
  final workbook = xls.Excel.createExcel();
  workbook.rename('Sheet1', 'Tickets');
  final detail = workbook['Tickets'];
  final summary = workbook['Resumen'];
  workbook.setDefaultSheet('Tickets');

  final headerStyle = xls.CellStyle(
    bold: true,
    fontColorHex: xls.ExcelColor.white,
    backgroundColorHex: xls.ExcelColor.blue900,
    horizontalAlign: xls.HorizontalAlign.Center,
    verticalAlign: xls.VerticalAlign.Center,
  );

  detail.appendRow(_excelRow(_excelHeaders));
  for (final ticket in snapshot.tickets) {
    detail.appendRow(
      _excelRow([
        ticket.folio,
        _formatFechaCorta(ticket.fechaCreacion),
        ticket.nombreDepartamento,
        ticket.empleadoLabel,
        ticket.areaCentroCostoLabel,
        ticket.nombreEquipo.isNotEmpty
            ? ticket.nombreEquipo
            : ticket.codigoActivo,
        ticket.tecnico?.trim().isNotEmpty == true
            ? ticket.tecnico!
            : 'Sin asignar',
        _prioridadLabel(ticket.prioridad),
        _estadoLabel(ticket.estado),
        ticket.asunto,
        _formatFechaCorta(ticket.fechaResolucion),
      ]),
    );
  }
  for (var column = 0; column < _excelHeaders.length; column++) {
    detail
            .cell(
              xls.CellIndex.indexByColumnRow(columnIndex: column, rowIndex: 0),
            )
            .cellStyle =
        headerStyle;
  }
  const widths = <double>[18, 14, 20, 20, 22, 22, 22, 12, 14, 42, 18];
  for (var column = 0; column < widths.length; column++) {
    detail.setColumnWidth(column, widths[column]);
  }

  summary.appendRow(_excelRow(['GRUPO MACSA · Informe de tickets']));
  summary
      .cell(xls.CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0))
      .cellStyle = xls.CellStyle(
    bold: true,
    fontSize: 14,
    fontColorHex: xls.ExcelColor.blue900,
  );
  summary.appendRow(_excelRow(['Departamento de IT · Documento formal']));
  summary.appendRow(_excelRow(['Emitido por', responsable]));
  summary.appendRow(
    _excelRow([
      'Fecha de emisi?n',
      formatFecha(emision.toUtc().toIso8601String()),
    ]),
  );
  summary.appendRow(
    _excelRow(['Total de tickets', '${snapshot.tickets.length}']),
  );
  summary.appendRow(const []);
  summary.appendRow(_excelRow(['FILTROS APLICADOS']));
  for (final linea in _filterLines(filter)) {
    summary.appendRow(_excelRow([linea]));
  }
  summary.appendRow(const []);
  summary.appendRow(_excelRow(['TOTALES POR ESTADO']));
  summary.appendRow(_excelRow(['Estado', 'Total']));
  for (final entry in _estadosExportados(snapshot, catalog)) {
    summary.appendRow(
      _excelRow([
        _estadoLabel(entry),
        '${snapshot.totalesPorEstado[entry] ?? 0}',
      ]),
    );
  }
  summary.appendRow(const []);
  summary.appendRow(_excelRow(['TOTALES POR PRIORIDAD']));
  summary.appendRow(_excelRow(['Prioridad', 'Total']));
  final totalesPorPrioridad = {
    for (final entry in snapshot.porPrioridad) entry.clave: entry.total,
  };
  for (final entry in _prioridadesExportadas(snapshot, catalog)) {
    summary.appendRow(
      _excelRow([_estadoLabel(entry), '${totalesPorPrioridad[entry] ?? 0}']),
    );
  }
  summary.appendRow(const []);
  summary.appendRow(_excelRow(['TICKETS POR CENTRO DE COSTO']));
  summary.appendRow(_excelRow(['Centro de costo', 'Total']));
  for (final entry in snapshot.porCentroCosto) {
    summary.appendRow(_excelRow([entry.clave, '${entry.total}']));
  }
  summary.setColumnWidth(0, 48);
  summary.setColumnWidth(1, 22);

  final bytes = workbook.encode();
  if (bytes == null) {
    throw StateError('No se pudo generar el archivo Excel');
  }
  return ReportFile(
    name: 'reporte_macsa_$stamp.xlsx',
    bytes: bytes,
    mimeType:
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  );
}

Future<ReportFile> buildPdfReport(
  ReportSnapshot snapshot,
  ReportFilter filter,
  String stamp, {
  TicketCatalog? catalog,
  String? generatedBy,
  DateTime? generatedAt,
}) async {
  const labelStyle = pw.TextStyle(fontSize: 9, color: PdfColors.grey800);
  final emision = generatedAt ?? DateTime.now();
  final responsable = (generatedBy ?? '').trim().isEmpty
      ? 'Usuario del sistema'
      : generatedBy!.trim();
  final generatedAtLabel = formatFecha(emision.toUtc().toIso8601String());

  // El logo corporativo es opcional: si el asset no esta disponible (por
  // ejemplo en pruebas) el informe se genera igual con el nombre textual.
  pw.MemoryImage? logo;
  try {
    final data = await rootBundle.load('assets/images/Grupomacsa.png');
    logo = pw.MemoryImage(data.buffer.asUint8List());
  } catch (_) {
    logo = null;
  }

  pw.Font? baseFont;
  pw.Font? boldFont;
  try {
    baseFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Roboto-Regular.ttf'),
    );
    boldFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Roboto-Bold.ttf'),
    );
  } catch (_) {
    baseFont = null;
    boldFont = null;
  }

  final document = pw.Document(
    theme: (baseFont != null && boldFont != null)
        ? pw.ThemeData.withFont(base: baseFont, bold: boldFont)
        : null,
  );
  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.symmetric(horizontal: 28, vertical: 22),
      header: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              if (logo != null) ...[
                pw.Container(
                  width: 92,
                  height: 34,
                  alignment: pw.Alignment.centerLeft,
                  child: pw.Image(logo, fit: pw.BoxFit.contain),
                ),
                pw.SizedBox(width: 12),
              ] else ...[
                pw.Container(width: 6, height: 38, color: PdfColors.blue800),
                pw.SizedBox(width: 10),
              ],
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'GRUPO MACSA',
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue900,
                    ),
                  ),
                  pw.Text(
                    'Departamento de IT · Informe de tickets de soporte técnico',
                    style: const pw.TextStyle(
                      fontSize: 11,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
              pw.Spacer(),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('Emitido por: $responsable', style: labelStyle),
                  pw.Text(
                    'Fecha de emisión: $generatedAtLabel',
                    style: labelStyle,
                  ),
                  pw.Text(
                    'Total de tickets: ${snapshot.tickets.length}',
                    style: labelStyle,
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Divider(color: PdfColors.blue800, thickness: 1),
        ],
      ),
      footer: (context) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Grupo MACSA · Departamento de IT · Documento generado automáticamente',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
          pw.Text(
            'Página ${context.pageNumber} de ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ],
      ),
      build: (context) => [
        pw.Text(
          'Filtros aplicados',
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blue900,
          ),
        ),
        pw.SizedBox(height: 6),
        pw.Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final linea in _filterLines(filter))
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: pw.BoxDecoration(
                  color: PdfColors.blue50,
                  border: pw.Border.all(color: PdfColors.blue200),
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Text(linea, style: labelStyle),
              ),
          ],
        ),
        pw.SizedBox(height: 16),
        pw.Text(
          'Resumen de totales por estado',
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blue900,
          ),
        ),
        pw.SizedBox(height: 6),
        pw.TableHelper.fromTextArray(
          headers: const ['Estado', 'Total'],
          data: [
            for (final estado in _estadosExportados(snapshot, catalog))
              [
                _estadoLabel(estado),
                '${snapshot.totalesPorEstado[estado] ?? 0}',
              ],
          ],
          headerStyle: const pw.TextStyle(fontSize: 9, color: PdfColors.white),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.blue800),
          cellStyle: const pw.TextStyle(fontSize: 9),
          cellPadding: const pw.EdgeInsets.all(5),
          columnWidths: const {
            0: pw.FlexColumnWidth(4),
            1: pw.FlexColumnWidth(1),
          },
          tableWidth: pw.TableWidth.min,
        ),
        pw.SizedBox(height: 16),
        pw.Text(
          'Tickets por centro de costo',
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blue900,
          ),
        ),
        pw.SizedBox(height: 6),
        pw.TableHelper.fromTextArray(
          headers: const ['Centro de costo', 'Total'],
          data: [
            for (final entry in snapshot.porCentroCosto)
              [entry.clave, '${entry.total}'],
          ],
          headerStyle: const pw.TextStyle(fontSize: 9, color: PdfColors.white),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.blue800),
          cellStyle: const pw.TextStyle(fontSize: 9),
          cellPadding: const pw.EdgeInsets.all(5),
          columnWidths: const {
            0: pw.FlexColumnWidth(4),
            1: pw.FlexColumnWidth(1),
          },
          tableWidth: pw.TableWidth.min,
        ),
        pw.SizedBox(height: 16),
        pw.Text(
          'Detalle de tickets',
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blue900,
          ),
        ),
        pw.SizedBox(height: 6),
        if (snapshot.tickets.isEmpty)
          pw.Text(
            'No hay tickets que coincidan con los filtros seleccionados.',
            style: labelStyle,
          )
        else
          pw.TableHelper.fromTextArray(
            headers: _excelHeaders,
            data: [
              for (final ticket in snapshot.tickets)
                [
                  ticket.folio,
                  _formatFechaCorta(ticket.fechaCreacion),
                  ticket.nombreDepartamento,
                  ticket.empleadoLabel,
                  ticket.areaCentroCostoLabel,
                  ticket.nombreEquipo.isNotEmpty
                      ? ticket.nombreEquipo
                      : ticket.codigoActivo,
                  ticket.tecnico?.trim().isNotEmpty == true
                      ? ticket.tecnico!
                      : 'Sin asignar',
                  _prioridadLabel(ticket.prioridad),
                  _estadoLabel(ticket.estado),
                  ticket.asunto,
                  _formatFechaCorta(ticket.fechaResolucion),
                ],
            ],
            headerStyle: const pw.TextStyle(
              fontSize: 8,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.blue800),
            cellStyle: const pw.TextStyle(fontSize: 7.5),
            cellPadding: const pw.EdgeInsets.all(4),
            columnWidths: const {
              0: pw.FlexColumnWidth(1.2),
              1: pw.FlexColumnWidth(1),
              2: pw.FlexColumnWidth(1.2),
              3: pw.FlexColumnWidth(1.2),
              4: pw.FlexColumnWidth(1.4),
              5: pw.FlexColumnWidth(1.4),
              6: pw.FlexColumnWidth(1.3),
              7: pw.FlexColumnWidth(0.9),
              8: pw.FlexColumnWidth(1),
              9: pw.FlexColumnWidth(2.6),
              10: pw.FlexColumnWidth(1),
            },
          ),
      ],
    ),
  );

  final bytes = await document.save();
  return ReportFile(
    name: 'informe_macsa_$stamp.pdf',
    bytes: bytes,
    mimeType: 'application/pdf',
  );
}

List<xls.CellValue?> _excelRow(List<String> values) {
  return values.map((value) => xls.TextCellValue(value)).toList();
}

List<String> _filterLines(ReportFilter filter) {
  final lines = <String>[];
  if (filter.desde != null || filter.hasta != null) {
    final desde = filter.desde == null
        ? 'inicio'
        : DateFormat('dd/MM/yyyy').format(filter.desde!);
    final hasta = filter.hasta == null
        ? 'hoy'
        : DateFormat('dd/MM/yyyy').format(filter.hasta!);
    lines.add('Rango de fechas: $desde - $hasta');
  }
  if (filter.estado != null) {
    lines.add('Estado: ${_estadoLabel(filter.estado!)}');
  }
  if (filter.prioridad != null) {
    lines.add('Prioridad: ${_prioridadLabel(filter.prioridad!)}');
  }
  if (filter.idDepartamento != null) {
    lines.add(
      'Departamento: ${filter.departamentoNombre ?? 'ID ${filter.idDepartamento}'}',
    );
  }
  if (filter.idTecnico != null) {
    lines.add('Técnico: ${filter.tecnicoNombre ?? 'ID ${filter.idTecnico}'}');
  }
  if (lines.isEmpty) lines.add('Sin filtros: todos los tickets');
  return lines;
}

String _prettyLabel(String value) => value
    .replaceAll('_', ' ')
    .toLowerCase()
    .split(' ')
    .where((word) => word.isNotEmpty)
    .map((word) => word[0].toUpperCase() + word.substring(1))
    .join(' ');

String _estadoLabel(String estado) => _prettyLabel(estado);

String _prioridadLabel(String prioridad) => _prettyLabel(prioridad);

String _formatFechaCorta(String? iso) {
  return formatFechaCorta(iso);
}
