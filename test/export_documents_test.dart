import 'package:excel/excel.dart' as xls;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/export/export_action.dart';
import 'package:macsa_tickets_app/core/export/export_models.dart';
import 'package:macsa_tickets_app/core/export/pdf_exporter.dart';
import 'package:macsa_tickets_app/core/export/xlsx_exporter.dart';
import 'package:macsa_tickets_app/features/assets/data/services/asset_export_document.dart';
import 'package:macsa_tickets_app/features/external_support/data/services/external_support_export_document.dart';
import 'package:macsa_tickets_app/features/external_support/domain/entities/external_support_models.dart';
import 'package:macsa_tickets_app/features/reports/data/services/report_export_document.dart';
import 'package:macsa_tickets_app/features/reports/domain/entities/report_models.dart';
import 'package:macsa_tickets_app/features/tickets/data/services/ticket_export_document.dart';
import 'package:macsa_tickets_app/features/tickets/domain/entities/ticket.dart';

Ticket _ticket() => const Ticket(
      idTicket: 17,
      asunto: 'No enciende',
      descripcionProblema: 'El equipo no enciende tras corte eléctrico',
      prioridad: 'ALTA',
      estado: 'RESUELTO',
      fechaCreacion: '2026-03-01T15:00:00.000Z',
      fechaActualizacion: '2026-03-01T16:00:00.000Z',
      idSolicitante: 10,
      solicitante: 'Juan Pérez',
      usuarioSolicitante: 'jperez',
      idEquipo: 5,
      codigoActivo: 'EQ-001',
      nombreEquipo: 'Laptop',
      categoriaEquipo: 'Cómputo',
      idCategoria: 1,
      nombreCategoria: 'Hardware',
      idDepartamento: 3,
      nombreDepartamento: 'Sistemas',
      totalAdjuntos: 1,
      tecnico: 'Ana López',
      idTecnicoAsignado: 100,
      fechaResolucion: '2026-03-01T16:00:00.000Z',
    );

void main() {
  test('buildReportExportDocument incluye todos los tickets y totales numéricos', () {
    final doc = buildReportExportDocument(
      snapshot: ReportSnapshot.fromTickets([_ticket()]),
      filter: const ReportFilter(estado: 'RESUELTO'),
      generatedBy: 'María García',
    );

    expect(doc.title, 'Reporte general de tickets');
    expect(doc.subtitle, 'Macsa Tickets');
    expect(doc.generatedBy, 'María García');
    expect(doc.generatedAtIsoHonduras, matches(RegExp(r'\d{2}/\d{2}/\d{4} \d{2}:\d{2}(:\d{2})? (a\. m\.|p\. m\.)')));
    final detail = doc.sections.last;
    expect(detail.rows, hasLength(1));
    expect(detail.rows.first.first.number, 17);
    expect(detail.rows.first[1].text, 'TCK-17');
  });

  test('XlsxExporter conserva IDs como números y texto como texto, con fórmula SUM', () {
    final doc = ExportDocument(
      title: 'Prueba',
      subtitle: 'Macsa Tickets',
      folio: 'PR-1',
      generatedAtIsoHonduras: '01/03/2026 09:00 a. m.',
      generatedBy: 'Tester',
      sections: [
        ExportSection(
          title: 'Totales',
          columns: const [
            ExportColumn('ID', numeric: true),
            ExportColumn('Total', numeric: true, sum: true),
            ExportColumn('Nombre'),
          ],
          rows: [
            [ExportCell.intNum(5), ExportCell.intNum(10), ExportCell.text('Tornillo')],
            [ExportCell.intNum(6), ExportCell.doubleNum(3.5), ExportCell.text('Cable')],
          ],
        ),
      ],
    );

    final bytes = XlsxExporter.build(doc);
    final workbook = xls.Excel.decodeBytes(bytes);
    final sheet = workbook['Totales'];
    expect(sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 1)).value, isA<xls.IntCellValue>());
    expect(sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: 1)).value, isA<xls.IntCellValue>());
    expect(sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: 1)).value, isA<xls.TextCellValue>());
    final formula = sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: 3)).value;
    expect(formula, isA<xls.FormulaCellValue>());
    expect((formula! as xls.FormulaCellValue).formula, 'SUM(B2:B3)');
  });

  test('PdfExporter genera un PDF válido con fuente Unicode', () async {
    final doc = buildReportExportDocument(
      snapshot: ReportSnapshot.fromTickets([_ticket()]),
      filter: const ReportFilter(),
      generatedBy: 'María García',
    );
    final bytes = await PdfExporter.build(doc);
    expect(bytes.sublist(0, 4), asciiEncode('%PDF'));
  });

  test('Ticket export incluye líneas de firma y datos completos', () {
    final detail = TicketDetail(
      ticket: _ticket(),
      adjuntos: const [],
      historial: [
        KardexEntry(
          idHistorial: 1,
          idTicket: 17,
          idUsuarioAccion: 100,
          usuarioAccion: 'Ana López',
          usuarioLogin: 'alopez',
          accion: 'CAMBIO_ESTADO',
          fechaRegistro: '2026-03-01T16:00:00.000Z',
          observacion: 'Reparación completada',
        ),
      ],
    );
    final doc = buildTicketExportDocument(detail: detail, generatedBy: 'Juan Pérez');
    expect(doc.signatureLines, ['Solicitado por', 'Aprobado por', 'Recibido en Bodega']);
    expect(doc.sections.map((s) => s.title), contains('Historial / kardex del ticket'));
    expect(doc.sections.first.rows.length, greaterThan(30));
  });

  test('Equipos y soporte externo generan documentos con sus listados completos', () {
    final equiposDoc = buildAssetsExportDocument(
      equipos: const [],
      generatedBy: 'Admin',
    );
    expect(equiposDoc.sections.single.columns.length, 13);

    final supportDoc = buildExternalSupportExportDocument(
      providers: [
        ExternalProviderSystem(
          id: 'p1',
          nombreSistema: 'ERP',
          proveedor: 'Proveedor S.A.',
          fechaRegistro: '2026-03-01T09:00:00',
        ),
      ],
      escalations: const [],
      audit: [
        ExternalSupportAuditEntry(
          id: 'a1',
          accion: 'CREAR',
          entidad: 'Proveedor',
          detalle: 'Alta de ERP',
          motivo: '',
          actor: 'Admin',
          fechaIso: '2026-03-01T09:00:00',
        ),
      ],
    );
    expect(supportDoc.sections, hasLength(3));
    expect(supportDoc.sections.first.rows, hasLength(1));
    expect(supportDoc.sections.last.rows, hasLength(1));
  });

  testWidgets('panel Imprimir / Exportar ofrece las tres opciones sin desbordar', (tester) async {
    final doc = ExportDocument(
      title: 'Prueba',
      subtitle: 'Macsa Tickets',
      folio: 'PR-1',
      generatedAtIsoHonduras: '01/03/2026 09:00 a. m.',
      generatedBy: 'Tester',
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showExportDialog(
              context: context,
              buildDocument: (_) async => doc,
            ),
            child: const Text('Abrir'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Imprimir'), findsOneWidget);
    expect(find.text('Exportar PDF'), findsOneWidget);
    expect(find.text('Exportar Excel (.xlsx)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

List<int> asciiEncode(String s) => s.codeUnits;
