import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'export_models.dart';

class PdfExporter {
  static const _petroleum = PdfColor.fromInt(0xFF0F4C81);
  static const _border = PdfColor.fromInt(0xFFC8D8E0);
  static const _bg = PdfColor.fromInt(0xFFF1F6FB);
  static const _white = PdfColors.white;

  static Future<Uint8List> build(ExportDocument doc) async {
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
      baseFont = pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Regular.ttf'));
      boldFont = pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Bold.ttf'));
    } catch (_) {
      // Si el asset no esta disponible en una prueba, se usa la fuente base.
    }

    final maxColumns = doc.sections.fold<int>(
      0,
      (max, section) => section.columns.length > max ? section.columns.length : max,
    );
    final isWide = maxColumns > 8;

    final document = pw.Document(
      title: doc.title,
      author: 'Grupo Macsa / Macsa Tickets',
      theme: (baseFont != null && boldFont != null)
          ? pw.ThemeData.withFont(base: baseFont, bold: boldFont)
              .copyWith(overflow: pw.TextOverflow.clip)
          : pw.ThemeData(overflow: pw.TextOverflow.clip),
    );

    final metaRows = <ExportMeta>[
      ExportMeta(label: 'Folio / ID', value: doc.folio),
      ExportMeta(label: 'Fecha y hora (Honduras, UTC-6)', value: doc.generatedAtIsoHonduras),
      ExportMeta(label: 'Generado por', value: doc.generatedBy.trim().isEmpty ? '—' : doc.generatedBy),
      if (doc.department.trim().isNotEmpty)
        ExportMeta(label: 'Departamento', value: doc.department),
      ...doc.meta,
    ];

    document.addPage(
      pw.MultiPage(
        pageFormat: isWide ? PdfPageFormat.a4.landscape : PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(24, 22, 24, 26),
        header: (context) => _buildHeader(doc, logo),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          _buildMetaBlock(metaRows),
          pw.SizedBox(height: 14),
          for (final section in doc.sections) ...[
            _buildSection(section, compactCells: isWide),
            pw.SizedBox(height: 14),
          ],
          if (doc.signatureLines.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            _buildSignatures(doc.signatureLines),
          ],
        ],
      ),
    );

    return document.save();
  }

  static pw.Widget _buildHeader(ExportDocument doc, pw.MemoryImage? logo) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            if (logo != null)
              pw.Container(
                width: 56,
                height: 56,
                margin: const pw.EdgeInsets.only(right: 10),
                child: pw.Image(logo, fit: pw.BoxFit.contain),
              )
            else
              pw.Container(
                width: 56,
                height: 56,
                margin: const pw.EdgeInsets.only(right: 10),
                decoration: pw.BoxDecoration(
                  color: _bg,
                  border: pw.Border.all(color: _border),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                alignment: pw.Alignment.center,
                child: pw.Text('MACSA', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: _petroleum)),
              ),
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('GRUPO MACSA', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: _petroleum)),
                  pw.Text(doc.subtitle, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                  pw.SizedBox(height: 2),
                  pw.Text(doc.title, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.black)),
                ],
              ),
            ),
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: pw.BoxDecoration(
                color: _bg,
                border: pw.Border.all(color: _border),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('FOLIO / ID', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
                  pw.Text(doc.folio.isEmpty ? '—' : doc.folio, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: _petroleum)),
                ],
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Container(height: 2, color: _petroleum),
        pw.SizedBox(height: 10),
      ],
    );
  }

  static pw.Widget _buildMetaBlock(List<ExportMeta> meta) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: _white,
        border: pw.Border.all(color: _border),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Wrap(
        spacing: 18,
        runSpacing: 8,
        children: [
          for (final m in meta)
            pw.Container(
              width: 160,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(m.label.toUpperCase(), style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold, color: _petroleum)),
                  pw.SizedBox(height: 2),
                  pw.Text(m.value.trim().isEmpty ? '—' : m.value, style: const pw.TextStyle(fontSize: 9, color: PdfColors.black)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static pw.Widget _buildSection(ExportSection section, {bool compactCells = false}) {
    final cellPadding = compactCells
        ? const pw.EdgeInsets.symmetric(horizontal: 3.5, vertical: 3)
        : const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 4);
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: const pw.BoxDecoration(
            color: _petroleum,
            borderRadius: pw.BorderRadius.only(topLeft: pw.Radius.circular(4), topRight: pw.Radius.circular(4)),
          ),
          child: pw.Text(section.title, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: _white)),
        ),
        pw.Table(
          border: pw.TableBorder.all(color: _border, width: 0.6),
          columnWidths: {
            for (var i = 0; i < section.columns.length; i++)
              i: pw.FlexColumnWidth(section.columns[i].widthFlex),
          },
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFEAF2F8)),
              children: [
                for (final col in section.columns)
                  pw.Padding(
                    padding: cellPadding,
                    child: pw.Text(
                      col.header,
                      style: pw.TextStyle(fontSize: 7.2, fontWeight: pw.FontWeight.bold, color: _petroleum),
                      textAlign: (col.numeric || col.isCurrency) ? pw.TextAlign.right : pw.TextAlign.left,
                      overflow: pw.TextOverflow.clip,
                    ),
                  ),
              ],
            ),
            if (section.rows.isEmpty)
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: _white),
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(8),
                    child: pw.Text('Sin datos.', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
                  ),
                  for (var i = 1; i < section.columns.length; i++) pw.SizedBox(),
                ],
              )
            else
              for (final row in section.rows)
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: _white),
                  children: [
                    for (var i = 0; i < section.columns.length; i++)
                      pw.Padding(
                        padding: cellPadding,
                        child: pw.Text(
                          i < row.length ? (row[i].text.isEmpty ? '—' : row[i].text) : '—',
                          style: const pw.TextStyle(fontSize: 7.2, color: PdfColors.black),
                          textAlign: (section.columns[i].numeric || section.columns[i].isCurrency)
                              ? pw.TextAlign.right
                              : pw.TextAlign.left,
                          overflow: pw.TextOverflow.clip,
                        ),
                      ),
                  ],
                ),
            if (section.rows.isNotEmpty && section.columns.any((c) => c.sum))
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFEAF2F8)),
                children: [
                  for (var i = 0; i < section.columns.length; i++)
                    pw.Padding(
                      padding: cellPadding,
                      child: pw.Text(
                        i == 0
                            ? 'TOTAL'
                            : (section.columns[i].sum
                                ? _formatTotal(
                                    section.rows.fold<num>(
                                      0,
                                      (acc, row) =>
                                          acc +
                                          (i < row.length && row[i].isNumber
                                              ? (row[i].number ?? 0)
                                              : 0),
                                    ),
                                    currency: section.columns[i].isCurrency,
                                  )
                                : ''),
                        style: pw.TextStyle(
                          fontSize: 7.2,
                          fontWeight: pw.FontWeight.bold,
                          color: _petroleum,
                        ),
                        textAlign: (section.columns[i].numeric || section.columns[i].isCurrency)
                            ? pw.TextAlign.right
                            : pw.TextAlign.left,
                        overflow: pw.TextOverflow.clip,
                      ),
                    ),
                ],
              ),
          ],
        ),
        if (section.caption != null && section.caption!.trim().isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 4),
            child: pw.Text(section.caption!, style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
          ),
      ],
    );
  }

  static String _formatTotal(num total, {bool currency = false}) {
    if (currency) return 'L ${total.toDouble().toStringAsFixed(2)}';
    return total is int ? total.toString() : total.toDouble().toStringAsFixed(2);
  }

  static pw.Widget _buildSignatures(List<String> lines) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('FIRMAS', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: _petroleum)),
        pw.SizedBox(height: 24),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < lines.length; i++) ...[
              if (i > 0) pw.SizedBox(width: 18),
              pw.Expanded(
                child: pw.Column(
                  children: [
                    pw.Container(height: 1, color: PdfColors.black),
                    pw.SizedBox(height: 6),
                    pw.Text(lines[i], style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColors.black), textAlign: pw.TextAlign.center),
                    pw.SizedBox(height: 2),
                    pw.Text('Nombre y firma', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700), textAlign: pw.TextAlign.center),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildFooter(pw.Context context) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: _border, width: 0.6))),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text('Grupo Macsa / Macsa Tickets — Documento generado desde la plataforma', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600)),
          pw.Text('Página ${context.pageNumber} de ${context.pagesCount}', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600)),
        ],
      ),
    );
  }
}
