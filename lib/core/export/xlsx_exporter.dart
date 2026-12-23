import 'dart:typed_data';
import 'package:excel/excel.dart' as xls;
import 'export_models.dart';

class XlsxExporter {
  static Uint8List build(ExportDocument doc) {
    final workbook = xls.Excel.createExcel();
    final defaultSheet = workbook.getDefaultSheet();
    if (defaultSheet != null) workbook.rename(defaultSheet, 'Resumen');
    final resumen = workbook['Resumen'];
    final headerStyle = xls.CellStyle(
      bold: true,
      fontColorHex: xls.ExcelColor.white,
      backgroundColorHex: xls.ExcelColor.fromHexString('#0F4C81'),
      horizontalAlign: xls.HorizontalAlign.Center,
      verticalAlign: xls.VerticalAlign.Center,
    );
    final titleStyle = xls.CellStyle(
      bold: true,
      fontSize: 14,
      fontColorHex: xls.ExcelColor.fromHexString('#0F4C81'),
    );
    final labelStyle = xls.CellStyle(bold: true);
    xls.TextCellValue t(String v) => xls.TextCellValue(v);
    void add(List<xls.CellValue?> row) => resumen.appendRow(row);

    add([t('GRUPO MACSA / ${doc.subtitle}')]);
    resumen.cell(xls.CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0)).cellStyle = titleStyle;
    add([t(doc.title)]);
    add([t('Folio / ID'), t(doc.folio)]);
    add([t('Fecha y hora (Honduras, UTC-6)'), t(doc.generatedAtIsoHonduras)]);
    add([t('Generado por'), t(doc.generatedBy.trim().isEmpty ? '—' : doc.generatedBy)]);
    if (doc.department.trim().isNotEmpty) add([t('Departamento'), t(doc.department)]);
    for (var r = 2; r < resumen.maxRows; r++) {
      resumen.cell(xls.CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: r)).cellStyle = labelStyle;
    }
    if (doc.meta.isNotEmpty) {
      add([]);
      add([t('INFORMACIÓN GENERAL')]);
      resumen.cell(xls.CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: resumen.maxRows - 1)).cellStyle = labelStyle;
      for (final m in doc.meta) {
        add([t(m.label), t(m.value.trim().isEmpty ? '—' : m.value)]);
      }
    }
    resumen.setColumnWidth(0, 36);
    resumen.setColumnWidth(1, 52);

    for (var i = 0; i < doc.sections.length; i++) {
      final section = doc.sections[i];
      final sheet = workbook[_safeSheetName(section.title, i)];
      sheet.appendRow([for (final c in section.columns) t(c.header)]);
      for (var col = 0; col < section.columns.length; col++) {
        sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0)).cellStyle = headerStyle;
        sheet.setColumnWidth(col, (section.columns[col].widthFlex * 10).clamp(10.0, 48.0));
      }
      if (section.rows.isEmpty) {
        sheet.appendRow([t('Sin datos')]);
      } else {
        for (final row in section.rows) {
          final cells = <xls.CellValue?>[];
          for (var col = 0; col < section.columns.length; col++) {
            final cell = col < row.length ? row[col] : const ExportCell.text('—');
            if (cell.isNumber && cell.number != null) {
              final n = cell.number!;
              cells.add(n is int ? xls.IntCellValue(n) : xls.DoubleCellValue(n.toDouble()));
            } else {
              cells.add(xls.TextCellValue(cell.text));
            }
          }
          sheet.appendRow(cells);
        }
        final sumColumns = <int>[];
        for (var col = 0; col < section.columns.length; col++) {
          if (section.columns[col].sum) sumColumns.add(col);
        }
        if (sumColumns.isNotEmpty) {
          final totalRow = <xls.CellValue?>[
            for (var col = 0; col < section.columns.length; col++)
              if (col == 0) t('TOTAL') else t(''),
          ];
          for (final col in sumColumns) {
            final letter = _columnLetter(col);
            totalRow[col] = xls.FormulaCellValue(
              'SUM($letter' '2:$letter${section.rows.length + 1})',
            );
          }
          sheet.appendRow(totalRow);
          sheet
              .cell(
                xls.CellIndex.indexByColumnRow(
                  columnIndex: 0,
                  rowIndex: section.rows.length + 1,
                ),
              )
              .cellStyle = labelStyle;
        }
      }
    }

    final bytes = workbook.encode();
    if (bytes == null) throw StateError('No se pudo generar el archivo Excel (.xlsx)');
    return Uint8List.fromList(bytes);
  }

  static String _columnLetter(int index) {
    var n = index + 1;
    final chars = <String>[];
    while (n > 0) {
      final rem = (n - 1) % 26;
      chars.insert(0, String.fromCharCode(65 + rem));
      n = (n - 1) ~/ 26;
    }
    return chars.join();
  }

  static String _safeSheetName(String title, int index) {
    var name = title.trim().isEmpty ? 'Hoja ${index + 1}' : title.trim();
    name = name.replaceAll(RegExp(r'[:\\/\?\*\[\]]'), ' ');
    if (name.length > 31) name = name.substring(0, 31).trim();
    return name.isEmpty ? 'Hoja ${index + 1}' : name;
  }
}
