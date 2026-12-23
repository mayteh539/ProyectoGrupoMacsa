enum ExportAction { print, pdf, xlsx }

class ExportColumn {
  const ExportColumn(
    this.header, {
    this.widthFlex = 1,
    this.numeric = false,
    this.isCurrency = false,
    this.sum = false,
  });
  final String header;
  final double widthFlex;
  final bool numeric;
  final bool isCurrency;
  /// When true, Excel adds a SUM formula row for this numeric column.
  final bool sum;
}

/// A cell value. [number] is used for numeric Excel cells (IDs/stock/qty/prices/totals).
/// [text] is always the display value.
class ExportCell {
  const ExportCell.text(this.text)
      : number = null,
        isNumber = false;
  const ExportCell.number(this.number, this.text) : isNumber = true;
  final String text;
  final num? number;
  final bool isNumber;

  static ExportCell money(num? value) {
    if (value == null) return const ExportCell.text('—');
    final rounded = (value is int) ? value.toDouble() : (value as double);
    final fixed = rounded.toStringAsFixed(2);
    return ExportCell.number(rounded, 'L $fixed');
  }

  static ExportCell intNum(int? value) {
    if (value == null) return const ExportCell.text('—');
    return ExportCell.number(value, value.toString());
  }

  static ExportCell doubleNum(double? value, {int decimals = 2}) {
    if (value == null) return const ExportCell.text('—');
    return ExportCell.number(value, value.toStringAsFixed(decimals));
  }

  static ExportCell fromDynamic(Object? value) {
    if (value == null) return const ExportCell.text('—');
    if (value is int) return ExportCell.intNum(value);
    if (value is double) return ExportCell.doubleNum(value);
    final s = value.toString().trim();
    if (s.isEmpty) return const ExportCell.text('—');
    return ExportCell.text(s);
  }
}

class ExportSection {
  const ExportSection({
    required this.title,
    required this.columns,
    required this.rows,
    this.caption,
  });
  final String title;
  final List<ExportColumn> columns;
  final List<List<ExportCell>> rows;
  final String? caption;
}

class ExportMeta {
  const ExportMeta({
    required this.label,
    required this.value,
  });
  final String label;
  final String value;
}

class ExportDocument {
  const ExportDocument({
    required this.title,
    required this.subtitle,
    required this.folio,
    required this.generatedAtIsoHonduras,
    required this.generatedBy,
    this.department = '',
    this.meta = const [],
    this.sections = const [],
    this.signatureLines = const [],
    this.fileBaseName = 'documento_macsa',
  });

  final String title;
  final String subtitle; // e.g. Grupo Macsa / Macsa Tickets
  final String folio;
  /// Already formatted display string in Honduras time (UTC-6) a.m./p.m.
  final String generatedAtIsoHonduras;
  final String generatedBy;
  final String department;
  final List<ExportMeta> meta;
  final List<ExportSection> sections;
  /// When non-empty, PDF/print renders signature lines at the end.
  final List<String> signatureLines;
  final String fileBaseName;
}
