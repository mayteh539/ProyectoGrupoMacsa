import 'package:excel/excel.dart' as xls;
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../core/utils/honduras_time.dart';
import '../../../reports/data/services/report_exporters.dart';
import '../../domain/entities/purchase_order_models.dart';

/// Paleta corporativa oficial para reportes imprimibles de Grupo Macsa.
const PdfColor _petroleo = PdfColor.fromInt(0xFF0F4C81);
const PdfColor _petroleoSoft = PdfColor.fromInt(0xFFF0F6FA);
const PdfColor _borde = PdfColor.fromInt(0xFFC8D8E0);
const PdfColor _textoOscuro = PdfColor.fromInt(0xFF0F172A);
const PdfColor _textoSuave = PdfColor.fromInt(0xFF475569);

/// Formatea fecha y hora oficial de Honduras (UTC-6) en formato `a. m. / p. m.`.
String formatHondurasDateTimeAmPm(String? iso, {DateTime? fallback}) {
  final parsed = iso != null && iso.isNotEmpty ? DateTime.tryParse(iso) : null;
  final honduras = HondurasTime.now(reference: parsed ?? fallback);
  final fecha = HondurasTime.formatDate(honduras);
  final hora = HondurasTime.formatTime(honduras);
  final meridiano = HondurasTime.meridian(honduras);
  return '$fecha · $hora $meridiano (UTC-6)';
}

String hondurasStampNow({DateTime? reference}) {
  final now = HondurasTime.now(reference: reference);
  String two(int v) => v.toString().padLeft(2, '0');
  return '${now.year}${two(now.month)}${two(now.day)}'
      '_${two(now.hour)}${two(now.minute)}${two(now.second)}';
}

const List<String> _purchaseItemHeaders = <String>[
  'Código',
  'Material/Repuesto',
  'Categoría',
  'Unidad',
  'Stock en Bodega',
  'Cantidad solicitada',
  'Prioridad',
  'Motivo/Observaciones',
  'Estado',
];

const List<String> _warehouseReportHeaders = <String>[
  'Folio solicitud',
  'Ticket asociado',
  'Fecha (UTC-6)',
  'Solicitante',
  'Departamento',
  'Equipo afectado',
  'Código',
  'Material/Repuesto',
  'Categoría',
  'Unidad',
  'Stock en Bodega',
  'Cantidad solicitada',
  'Prioridad',
  'Motivo/Observaciones',
  'Estado',
];

/// Genera el Excel (.xlsx) del detalle de una Solicitud de orden de compra.
///
/// Las columnas numéricas (Stock en Bodega, Cantidad solicitada y totales) se
/// escriben como valores numéricos reales (`IntCellValue` y `FormulaCellValue`)
/// para permitir sumas y fórmulas directas en Excel.
ReportFile buildPurchaseOrderExcel(
  PurchaseOrderRequest request,
  String stamp, {
  DateTime? generatedAt,
}) {
  final workbook = xls.Excel.createExcel();
  workbook.rename('Sheet1', 'Solicitud');
  final sheet = workbook['Solicitud'];
  workbook.setDefaultSheet('Solicitud');

  final titleStyle = xls.CellStyle(
    bold: true,
    fontSize: 13,
    fontColorHex: xls.ExcelColor.fromHexString('#FF0F4C81'),
  );
  final labelStyle = xls.CellStyle(
    bold: true,
    fontColorHex: xls.ExcelColor.fromHexString('#FF0F172A'),
    backgroundColorHex: xls.ExcelColor.fromHexString('#FFF0F6FA'),
  );
  final headerStyle = xls.CellStyle(
    bold: true,
    fontColorHex: xls.ExcelColor.white,
    backgroundColorHex: xls.ExcelColor.fromHexString('#FF0F4C81'),
    horizontalAlign: xls.HorizontalAlign.Center,
    verticalAlign: xls.VerticalAlign.Center,
  );
  final numberStyle = xls.CellStyle(
    horizontalAlign: xls.HorizontalAlign.Right,
  );
  final totalStyle = xls.CellStyle(
    bold: true,
    fontColorHex: xls.ExcelColor.fromHexString('#FF0F4C81'),
    backgroundColorHex: xls.ExcelColor.fromHexString('#FFF0F6FA'),
    horizontalAlign: xls.HorizontalAlign.Right,
  );

  final fechaHonduras = formatHondurasDateTimeAmPm(
    request.fechaCreacionIso,
    fallback: generatedAt,
  );

  // Encabezado corporativo
  sheet.appendRow([xls.TextCellValue('GRUPO MACSA · SOLICITUD DE ORDEN DE COMPRA')]);
  sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0)).cellStyle =
      titleStyle;

  void addMeta(String label, String value, int rowIdx) {
    sheet.appendRow([xls.TextCellValue(label), xls.TextCellValue(value)]);
    sheet
            .cell(xls.CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: rowIdx))
            .cellStyle =
        labelStyle;
  }

  addMeta('Folio de solicitud', request.folioSolicitud, 1);
  addMeta('Ticket asociado', request.folioTicket, 2);
  addMeta('Fecha y hora (Honduras UTC-6)', fechaHonduras, 3);
  addMeta('Solicitante', request.solicitante, 4);
  addMeta('Departamento', request.departamento, 5);
  addMeta('Equipo afectado', request.equipoAfectado, 6);
  addMeta('Estado de solicitud', request.estado, 7);
  if (request.observacionesGenerales.trim().isNotEmpty) {
    addMeta('Observaciones generales', request.observacionesGenerales.trim(), 8);
  }
  sheet.appendRow(const []);

  final headerRowIndex = sheet.maxRows;
  sheet.appendRow(
    _purchaseItemHeaders.map((h) => xls.TextCellValue(h)).toList(),
  );
  for (var col = 0; col < _purchaseItemHeaders.length; col++) {
    sheet
            .cell(
              xls.CellIndex.indexByColumnRow(
                columnIndex: col,
                rowIndex: headerRowIndex,
              ),
            )
            .cellStyle =
        headerStyle;
  }

  final firstDataRowExcel = headerRowIndex + 2; // 1-based para fórmulas
  for (final item in request.items) {
    final currentRow = sheet.maxRows;
    sheet.appendRow([
      xls.TextCellValue(item.codigo),
      xls.TextCellValue(item.material),
      xls.TextCellValue(item.categoria),
      xls.TextCellValue(item.unidad),
      xls.IntCellValue(item.stockBodega),
      xls.IntCellValue(item.cantidadSolicitada),
      xls.TextCellValue(item.prioridad),
      xls.TextCellValue(
        item.motivoObservaciones.trim().isEmpty
            ? 'Sin observaciones'
            : item.motivoObservaciones.trim(),
      ),
      xls.TextCellValue(item.estado),
    ]);
    sheet
            .cell(
              xls.CellIndex.indexByColumnRow(
                columnIndex: 4,
                rowIndex: currentRow,
              ),
            )
            .cellStyle =
        numberStyle;
    sheet
            .cell(
              xls.CellIndex.indexByColumnRow(
                columnIndex: 5,
                rowIndex: currentRow,
              ),
            )
            .cellStyle =
        numberStyle;
  }

  final lastDataRowExcel = firstDataRowExcel + request.items.length - 1;
  final totalRowIdx = sheet.maxRows;
  sheet.appendRow([
    xls.TextCellValue('TOTALES'),
    xls.TextCellValue('${request.items.length} material(es)'),
    xls.TextCellValue(''),
    xls.TextCellValue(''),
    request.items.isEmpty
        ? xls.IntCellValue(0)
        : xls.FormulaCellValue('SUM(E$firstDataRowExcel:E$lastDataRowExcel)'),
    request.items.isEmpty
        ? xls.IntCellValue(0)
        : xls.FormulaCellValue('SUM(F$firstDataRowExcel:F$lastDataRowExcel)'),
    xls.TextCellValue(''),
    xls.TextCellValue(''),
    xls.TextCellValue(''),
  ]);
  for (var col = 0; col < _purchaseItemHeaders.length; col++) {
    sheet
            .cell(
              xls.CellIndex.indexByColumnRow(
                columnIndex: col,
                rowIndex: totalRowIdx,
              ),
            )
            .cellStyle =
        totalStyle;
  }

  const widths = <double>[14, 30, 18, 12, 18, 20, 12, 34, 18];
  for (var col = 0; col < widths.length; col++) {
    sheet.setColumnWidth(col, widths[col]);
  }

  final bytes = workbook.encode();
  if (bytes == null) {
    throw StateError('No se pudo generar el archivo Excel de la solicitud');
  }

  final safeFolio = request.folioSolicitud.replaceAll(
    RegExp(r'[^a-zA-Z0-9_-]'),
    '_',
  );
  return ReportFile(
    name: 'solicitud_compra_${safeFolio}_$stamp.xlsx',
    bytes: bytes,
    mimeType:
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  );
}

/// Genera el Excel (.xlsx) consolidado de Reportes de Bodega / Consumo.
ReportFile buildWarehouseConsumptionExcel(
  List<WarehouseConsumptionRow> rows,
  List<WarehouseMaterial> inventory,
  String stamp, {
  String? generatedBy,
  DateTime? generatedAt,
  String? filtroResumen,
}) {
  final workbook = xls.Excel.createExcel();
  workbook.rename('Sheet1', 'Consumo y Solicitudes');
  final sheet = workbook['Consumo y Solicitudes'];
  final stockSheet = workbook['Stock en Bodega'];
  workbook.setDefaultSheet('Consumo y Solicitudes');

  final headerStyle = xls.CellStyle(
    bold: true,
    fontColorHex: xls.ExcelColor.white,
    backgroundColorHex: xls.ExcelColor.fromHexString('#FF0F4C81'),
    horizontalAlign: xls.HorizontalAlign.Center,
    verticalAlign: xls.VerticalAlign.Center,
  );
  final totalStyle = xls.CellStyle(
    bold: true,
    fontColorHex: xls.ExcelColor.fromHexString('#FF0F4C81'),
    backgroundColorHex: xls.ExcelColor.fromHexString('#FFF0F6FA'),
    horizontalAlign: xls.HorizontalAlign.Right,
  );
  final numberStyle = xls.CellStyle(
    horizontalAlign: xls.HorizontalAlign.Right,
  );

  final fechaHonduras = formatHondurasDateTimeAmPm(null, fallback: generatedAt);
  final responsable = (generatedBy ?? '').trim().isEmpty
      ? 'Usuario del sistema'
      : generatedBy!.trim();

  sheet.appendRow([
    xls.TextCellValue('GRUPO MACSA · REPORTE DE BODEGA Y CONSUMO DE MATERIALES'),
  ]);
  sheet.appendRow([
    xls.TextCellValue('Emitido por'),
    xls.TextCellValue(responsable),
  ]);
  sheet.appendRow([
    xls.TextCellValue('Fecha y hora (Honduras UTC-6)'),
    xls.TextCellValue(fechaHonduras),
  ]);
  if (filtroResumen != null && filtroResumen.trim().isNotEmpty) {
    sheet.appendRow([
      xls.TextCellValue('Filtros'),
      xls.TextCellValue(filtroResumen.trim()),
    ]);
  }
  sheet.appendRow(const []);

  final headerRowIndex = sheet.maxRows;
  sheet.appendRow(
    _warehouseReportHeaders.map((h) => xls.TextCellValue(h)).toList(),
  );
  for (var col = 0; col < _warehouseReportHeaders.length; col++) {
    sheet
            .cell(
              xls.CellIndex.indexByColumnRow(
                columnIndex: col,
                rowIndex: headerRowIndex,
              ),
            )
            .cellStyle =
        headerStyle;
  }

  final firstDataRowExcel = headerRowIndex + 2;
  for (final row in rows) {
    final rIdx = sheet.maxRows;
    sheet.appendRow([
      xls.TextCellValue(row.folioSolicitud),
      xls.TextCellValue(row.folioTicket),
      xls.TextCellValue(formatHondurasDateTimeAmPm(row.fechaIso)),
      xls.TextCellValue(row.solicitante),
      xls.TextCellValue(row.departamento),
      xls.TextCellValue(row.equipoAfectado),
      xls.TextCellValue(row.item.codigo),
      xls.TextCellValue(row.item.material),
      xls.TextCellValue(row.item.categoria),
      xls.TextCellValue(row.item.unidad),
      xls.IntCellValue(row.item.stockBodega),
      xls.IntCellValue(row.item.cantidadSolicitada),
      xls.TextCellValue(row.item.prioridad),
      xls.TextCellValue(
        row.item.motivoObservaciones.trim().isEmpty
            ? 'Sin observaciones'
            : row.item.motivoObservaciones.trim(),
      ),
      xls.TextCellValue(row.item.estado),
    ]);
    sheet
            .cell(xls.CellIndex.indexByColumnRow(columnIndex: 10, rowIndex: rIdx))
            .cellStyle =
        numberStyle;
    sheet
            .cell(xls.CellIndex.indexByColumnRow(columnIndex: 11, rowIndex: rIdx))
            .cellStyle =
        numberStyle;
  }

  final lastDataRowExcel = firstDataRowExcel + rows.length - 1;
  final totalRowIdx = sheet.maxRows;
  sheet.appendRow([
    xls.TextCellValue('TOTALES'),
    xls.TextCellValue('${rows.length} movimiento(s)'),
    xls.TextCellValue(''),
    xls.TextCellValue(''),
    xls.TextCellValue(''),
    xls.TextCellValue(''),
    xls.TextCellValue(''),
    xls.TextCellValue(''),
    xls.TextCellValue(''),
    xls.TextCellValue(''),
    rows.isEmpty
        ? xls.IntCellValue(0)
        : xls.FormulaCellValue('SUM(K$firstDataRowExcel:K$lastDataRowExcel)'),
    rows.isEmpty
        ? xls.IntCellValue(0)
        : xls.FormulaCellValue('SUM(L$firstDataRowExcel:L$lastDataRowExcel)'),
    xls.TextCellValue(''),
    xls.TextCellValue(''),
    xls.TextCellValue(''),
  ]);
  for (var col = 0; col < _warehouseReportHeaders.length; col++) {
    sheet
            .cell(
              xls.CellIndex.indexByColumnRow(
                columnIndex: col,
                rowIndex: totalRowIdx,
              ),
            )
            .cellStyle =
        totalStyle;
  }

  const widths = <double>[
    16,
    16,
    28,
    22,
    20,
    24,
    12,
    28,
    16,
    12,
    16,
    18,
    12,
    30,
    16,
  ];
  for (var col = 0; col < widths.length; col++) {
    sheet.setColumnWidth(col, widths[col]);
  }

  // Segunda hoja: Stock actual en Bodega con valores numéricos reales.
  const stockHeaders = <String>[
    'Código',
    'Material/Repuesto',
    'Categoría',
    'Unidad',
    'Stock en Bodega',
  ];
  stockSheet.appendRow(
    stockHeaders.map((h) => xls.TextCellValue(h)).toList(),
  );
  for (var col = 0; col < stockHeaders.length; col++) {
    stockSheet
            .cell(xls.CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0))
            .cellStyle =
        headerStyle;
  }
  for (final mat in inventory) {
    final rIdx = stockSheet.maxRows;
    stockSheet.appendRow([
      xls.TextCellValue(mat.codigo),
      xls.TextCellValue(mat.nombre),
      xls.TextCellValue(mat.categoria),
      xls.TextCellValue(mat.unidad),
      xls.IntCellValue(mat.stockBodega),
    ]);
    stockSheet
            .cell(xls.CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: rIdx))
            .cellStyle =
        numberStyle;
  }
  final stockTotalRow = stockSheet.maxRows;
  stockSheet.appendRow([
    xls.TextCellValue('TOTAL EN BODEGA'),
    xls.TextCellValue('${inventory.length} artículo(s)'),
    xls.TextCellValue(''),
    xls.TextCellValue(''),
    inventory.isEmpty
        ? xls.IntCellValue(0)
        : xls.FormulaCellValue('SUM(E2:E${inventory.length + 1})'),
  ]);
  for (var col = 0; col < stockHeaders.length; col++) {
    stockSheet
            .cell(
              xls.CellIndex.indexByColumnRow(
                columnIndex: col,
                rowIndex: stockTotalRow,
              ),
            )
            .cellStyle =
        totalStyle;
  }
  const stockWidths = <double>[14, 34, 20, 14, 18];
  for (var col = 0; col < stockWidths.length; col++) {
    stockSheet.setColumnWidth(col, stockWidths[col]);
  }

  final bytes = workbook.encode();
  if (bytes == null) {
    throw StateError('No se pudo generar el reporte Excel de Bodega/Consumo');
  }
  return ReportFile(
    name: 'reporte_bodega_consumo_$stamp.xlsx',
    bytes: bytes,
    mimeType:
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  );
}

Future<({pw.Font regular, pw.Font bold})> _loadUnicodeFonts() async {
  try {
    final regularData = await rootBundle.load('assets/fonts/Roboto-Regular.ttf');
    final boldData = await rootBundle.load('assets/fonts/Roboto-Bold.ttf');
    return (
      regular: pw.Font.ttf(regularData),
      bold: pw.Font.ttf(boldData),
    );
  } catch (_) {
    return (
      regular: pw.Font.helvetica(),
      bold: pw.Font.helveticaBold(),
    );
  }
}

Future<pw.MemoryImage?> _loadLogo() async {
  try {
    final data = await rootBundle.load('assets/images/Grupomacsa.png');
    return pw.MemoryImage(data.buffer.asUint8List());
  } catch (_) {
    return null;
  }
}

/// Genera el PDF imprimible de una "Solicitud de orden de compra" vinculada
/// a un ticket, con tildes Unicode, paleta Azul Petróleo (#0F4C81), tarjetas
/// blancas (#FFFFFF), bordes (#C8D8E0) y líneas de firma al final.
Future<ReportFile> buildPurchaseOrderPdf(
  PurchaseOrderRequest request,
  String stamp, {
  DateTime? generatedAt,
}) async {
  final fonts = await _loadUnicodeFonts();
  final logo = await _loadLogo();
  final fechaHonduras = formatHondurasDateTimeAmPm(
    request.fechaCreacionIso,
    fallback: generatedAt,
  );
  final fechaEmision = formatHondurasDateTimeAmPm(null, fallback: generatedAt);

  final document = pw.Document(
    theme: pw.ThemeData.withFont(
      base: fonts.regular,
      bold: fonts.bold,
    ),
  );

  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.letter.landscape,
      margin: const pw.EdgeInsets.symmetric(horizontal: 26, vertical: 22),
      header: (context) => _pdfHeader(
        logo: logo,
        title: 'SOLICITUD DE ORDEN DE COMPRA',
        subtitle: 'Departamento de IT · Gestión de Materiales y Repuestos',
        folioLabel: 'Folio solicitud: ${request.folioSolicitud}',
        rightSubline: 'Ticket asociado: ${request.folioTicket}',
        dateLine: 'Fecha Honduras: $fechaHonduras',
      ),
      footer: (context) => _pdfFooter(context, fechaEmision),
      build: (context) => [
        // Tarjeta blanca con datos generales
        pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: PdfColors.white,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            border: pw.Border.all(color: _borde, width: 1),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                children: [
                  pw.Expanded(
                    child: _metaCell('Solicitante', request.solicitante),
                  ),
                  pw.SizedBox(width: 12),
                  pw.Expanded(
                    child: _metaCell('Departamento', request.departamento),
                  ),
                  pw.SizedBox(width: 12),
                  pw.Expanded(
                    child: _metaCell('Equipo afectado', request.equipoAfectado),
                  ),
                ],
              ),
              pw.SizedBox(height: 6),
              pw.Row(
                children: [
                  pw.Expanded(
                    child: _metaCell('Estado de solicitud', request.estado),
                  ),
                  pw.SizedBox(width: 12),
                  pw.Expanded(
                    child: _metaCell(
                      'Total de artículos',
                      '${request.totalArticulos}',
                    ),
                  ),
                  pw.SizedBox(width: 12),
                  pw.Expanded(
                    child: _metaCell(
                      'Unidades solicitadas',
                      '${request.totalCantidadSolicitada}',
                    ),
                  ),
                ],
              ),
              if (request.observacionesGenerales.trim().isNotEmpty) ...[
                pw.SizedBox(height: 6),
                _metaCell(
                  'Observaciones generales',
                  request.observacionesGenerales.trim(),
                ),
              ],
            ],
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Text(
          'Detalle de materiales y repuestos solicitados',
          style: pw.TextStyle(
            fontSize: 11,
            fontWeight: pw.FontWeight.bold,
            color: _petroleo,
          ),
        ),
        pw.SizedBox(height: 6),
        if (request.items.isEmpty)
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              border: pw.Border.all(color: _borde),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            ),
            child: pw.Text(
              'No hay materiales registrados en esta solicitud.',
              style: const pw.TextStyle(fontSize: 9, color: _textoSuave),
            ),
          )
        else
          pw.TableHelper.fromTextArray(
            headers: _purchaseItemHeaders,
            data: [
              for (final item in request.items)
                [
                  item.codigo,
                  item.material,
                  item.categoria,
                  item.unidad,
                  '${item.stockBodega}',
                  '${item.cantidadSolicitada}',
                  item.prioridad,
                  item.motivoObservaciones.trim().isEmpty
                      ? 'Sin observaciones'
                      : item.motivoObservaciones.trim(),
                  item.estado,
                ],
              [
                'TOTAL',
                '${request.items.length} material(es)',
                '',
                '',
                '${request.totalStockBodega}',
                '${request.totalCantidadSolicitada}',
                '',
                '',
                '',
              ],
            ],
            headerStyle: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(color: _petroleo),
            cellStyle: const pw.TextStyle(fontSize: 8, color: _textoOscuro),
            oddRowDecoration: const pw.BoxDecoration(color: _petroleoSoft),
            rowDecoration: const pw.BoxDecoration(color: PdfColors.white),
            border: pw.TableBorder.all(color: _borde, width: 0.7),
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 5,
              vertical: 5,
            ),
            cellAlignments: const {
              4: pw.Alignment.centerRight,
              5: pw.Alignment.centerRight,
            },
            columnWidths: const {
              0: pw.FlexColumnWidth(1.0),
              1: pw.FlexColumnWidth(2.1),
              2: pw.FlexColumnWidth(1.3),
              3: pw.FlexColumnWidth(0.9),
              4: pw.FlexColumnWidth(1.0),
              5: pw.FlexColumnWidth(1.1),
              6: pw.FlexColumnWidth(0.9),
              7: pw.FlexColumnWidth(2.3),
              8: pw.FlexColumnWidth(1.2),
            },
          ),
        pw.SizedBox(height: 28),
        // Líneas de firma obligatorias al final del documento
        pw.Row(
          children: [
            pw.Expanded(child: _signatureBox('Solicitado por')),
            pw.SizedBox(width: 24),
            pw.Expanded(child: _signatureBox('Aprobado por')),
            pw.SizedBox(width: 24),
            pw.Expanded(child: _signatureBox('Recibido en Bodega')),
          ],
        ),
      ],
    ),
  );

  final bytes = await document.save();
  final safeFolio = request.folioSolicitud.replaceAll(
    RegExp(r'[^a-zA-Z0-9_-]'),
    '_',
  );
  return ReportFile(
    name: 'solicitud_compra_${safeFolio}_$stamp.pdf',
    bytes: bytes,
    mimeType: 'application/pdf',
  );
}

/// Genera el PDF imprimible consolidado de Reportes de Bodega / Consumo.
Future<ReportFile> buildWarehouseConsumptionPdf(
  List<WarehouseConsumptionRow> rows,
  List<WarehouseMaterial> inventory,
  String stamp, {
  String? generatedBy,
  DateTime? generatedAt,
  String? filtroResumen,
}) async {
  final fonts = await _loadUnicodeFonts();
  final logo = await _loadLogo();
  final fechaEmision = formatHondurasDateTimeAmPm(null, fallback: generatedAt);
  final responsable = (generatedBy ?? '').trim().isEmpty
      ? 'Usuario del sistema'
      : generatedBy!.trim();

  final totalStockCatalogo = inventory.fold<int>(
    0,
    (sum, item) => sum + item.stockBodega,
  );
  final totalSolicitado = rows.fold<int>(
    0,
    (sum, row) => sum + row.item.cantidadSolicitada,
  );

  final document = pw.Document(
    theme: pw.ThemeData.withFont(
      base: fonts.regular,
      bold: fonts.bold,
    ),
  );

  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.letter.landscape,
      margin: const pw.EdgeInsets.symmetric(horizontal: 24, vertical: 22),
      header: (context) => _pdfHeader(
        logo: logo,
        title: 'REPORTE DE BODEGA Y CONSUMO',
        subtitle: 'Departamento de IT · Control de Stock y Solicitudes de Compra',
        folioLabel: 'Emitido por: $responsable',
        rightSubline: 'Solicitudes / líneas: ${rows.length}',
        dateLine: 'Fecha Honduras: $fechaEmision',
      ),
      footer: (context) => _pdfFooter(context, fechaEmision),
      build: (context) => [
        pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: PdfColors.white,
            border: pw.Border.all(color: _borde),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
          ),
          child: pw.Row(
            children: [
              pw.Expanded(
                child: _metaCell(
                  'Materiales en catálogo',
                  '${inventory.length}',
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: _metaCell(
                  'Stock total en bodega',
                  '$totalStockCatalogo',
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: _metaCell(
                  'Unidades solicitadas',
                  '$totalSolicitado',
                ),
              ),
              if (filtroResumen != null && filtroResumen.trim().isNotEmpty) ...[
                pw.SizedBox(width: 12),
                pw.Expanded(
                  flex: 2,
                  child: _metaCell('Filtros', filtroResumen.trim()),
                ),
              ],
            ],
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Text(
          'Consumo y detalle de materiales por solicitud',
          style: pw.TextStyle(
            fontSize: 11,
            fontWeight: pw.FontWeight.bold,
            color: _petroleo,
          ),
        ),
        pw.SizedBox(height: 6),
        if (rows.isEmpty)
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              border: pw.Border.all(color: _borde),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            ),
            child: pw.Text(
              'No hay movimientos o solicitudes de materiales con los filtros seleccionados.',
              style: const pw.TextStyle(fontSize: 9, color: _textoSuave),
            ),
          )
        else
          pw.TableHelper.fromTextArray(
            headers: const [
              'Solicitud',
              'Ticket',
              'Depto. / Equipo',
              'Código',
              'Material/Repuesto',
              'Categoría',
              'Unidad',
              'Stock',
              'Solicitado',
              'Prioridad',
              'Motivo/Observaciones',
              'Estado',
            ],
            data: [
              for (final row in rows)
                [
                  row.folioSolicitud,
                  row.folioTicket,
                  '${row.departamento}\n${row.equipoAfectado}',
                  row.item.codigo,
                  row.item.material,
                  row.item.categoria,
                  row.item.unidad,
                  '${row.item.stockBodega}',
                  '${row.item.cantidadSolicitada}',
                  row.item.prioridad,
                  row.item.motivoObservaciones.trim().isEmpty
                      ? 'Sin observaciones'
                      : row.item.motivoObservaciones.trim(),
                  row.item.estado,
                ],
              [
                'TOTAL',
                '${rows.length} línea(s)',
                '',
                '',
                '',
                '',
                '',
                '${rows.fold<int>(0, (s, r) => s + r.item.stockBodega)}',
                '$totalSolicitado',
                '',
                '',
                '',
              ],
            ],
            headerStyle: pw.TextStyle(
              fontSize: 7.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(color: _petroleo),
            cellStyle: const pw.TextStyle(fontSize: 7, color: _textoOscuro),
            oddRowDecoration: const pw.BoxDecoration(color: _petroleoSoft),
            rowDecoration: const pw.BoxDecoration(color: PdfColors.white),
            border: pw.TableBorder.all(color: _borde, width: 0.6),
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 4,
              vertical: 4,
            ),
            cellAlignments: const {
              7: pw.Alignment.centerRight,
              8: pw.Alignment.centerRight,
            },
            columnWidths: const {
              0: pw.FlexColumnWidth(1.1),
              1: pw.FlexColumnWidth(1.1),
              2: pw.FlexColumnWidth(1.8),
              3: pw.FlexColumnWidth(0.9),
              4: pw.FlexColumnWidth(1.6),
              5: pw.FlexColumnWidth(1.1),
              6: pw.FlexColumnWidth(0.8),
              7: pw.FlexColumnWidth(0.7),
              8: pw.FlexColumnWidth(0.8),
              9: pw.FlexColumnWidth(0.8),
              10: pw.FlexColumnWidth(1.8),
              11: pw.FlexColumnWidth(1.0),
            },
          ),
        pw.SizedBox(height: 24),
        pw.Row(
          children: [
            pw.Expanded(child: _signatureBox('Solicitado por')),
            pw.SizedBox(width: 24),
            pw.Expanded(child: _signatureBox('Aprobado por')),
            pw.SizedBox(width: 24),
            pw.Expanded(child: _signatureBox('Recibido en Bodega')),
          ],
        ),
      ],
    ),
  );

  final bytes = await document.save();
  return ReportFile(
    name: 'reporte_bodega_consumo_$stamp.pdf',
    bytes: bytes,
    mimeType: 'application/pdf',
  );
}

pw.Widget _pdfHeader({
  required pw.MemoryImage? logo,
  required String title,
  required String subtitle,
  required String folioLabel,
  required String rightSubline,
  required String dateLine,
}) {
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          if (logo != null) ...[
            pw.Container(
              width: 82,
              height: 36,
              alignment: pw.Alignment.centerLeft,
              child: pw.Image(logo, fit: pw.BoxFit.contain),
            ),
            pw.SizedBox(width: 10),
          ] else ...[
            pw.Container(width: 6, height: 36, color: _petroleo),
            pw.SizedBox(width: 10),
          ],
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'GRUPO MACSA',
                  style: pw.TextStyle(
                    fontSize: 15,
                    fontWeight: pw.FontWeight.bold,
                    color: _petroleo,
                  ),
                ),
                pw.Text(
                  title,
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                    color: _textoOscuro,
                  ),
                ),
                pw.Text(
                  subtitle,
                  style: const pw.TextStyle(fontSize: 8.5, color: _textoSuave),
                ),
              ],
            ),
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                folioLabel,
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: _petroleo,
                ),
              ),
              pw.Text(
                rightSubline,
                style: const pw.TextStyle(fontSize: 8.5, color: _textoOscuro),
              ),
              pw.Text(
                dateLine,
                style: const pw.TextStyle(fontSize: 8, color: _textoSuave),
              ),
            ],
          ),
        ],
      ),
      pw.SizedBox(height: 8),
      pw.Divider(color: _petroleo, thickness: 1.2),
      pw.SizedBox(height: 6),
    ],
  );
}

pw.Widget _pdfFooter(pw.Context context, String fechaEmision) {
  return pw.Column(
    children: [
      pw.Divider(color: _borde, thickness: 0.7),
      pw.SizedBox(height: 4),
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Grupo MACSA · Documento imprimible · Emitido: $fechaEmision',
            style: const pw.TextStyle(fontSize: 7.5, color: _textoSuave),
          ),
          pw.Text(
            'Página ${context.pageNumber} de ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 7.5, color: _textoSuave),
          ),
        ],
      ),
    ],
  );
}

pw.Widget _metaCell(String label, String value) {
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        label.toUpperCase(),
        style: pw.TextStyle(
          fontSize: 7,
          fontWeight: pw.FontWeight.bold,
          color: _textoSuave,
        ),
      ),
      pw.SizedBox(height: 2),
      pw.Text(
        value.trim().isEmpty ? '—' : value.trim(),
        style: pw.TextStyle(
          fontSize: 9,
          fontWeight: pw.FontWeight.bold,
          color: _textoOscuro,
        ),
      ),
    ],
  );
}

pw.Widget _signatureBox(String roleLabel) {
  return pw.Container(
    padding: const pw.EdgeInsets.only(top: 18),
    child: pw.Column(
      children: [
        pw.Container(height: 1, color: _petroleo),
        pw.SizedBox(height: 4),
        pw.Text(
          roleLabel,
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
            fontSize: 8.5,
            fontWeight: pw.FontWeight.bold,
            color: _textoOscuro,
          ),
        ),
        pw.Text(
          'Nombre y firma',
          textAlign: pw.TextAlign.center,
          style: const pw.TextStyle(fontSize: 7.5, color: _textoSuave),
        ),
      ],
    ),
  );
}
