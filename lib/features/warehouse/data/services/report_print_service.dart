import 'dart:typed_data';

import 'package:printing/printing.dart';

import '../../../../core/services/report_downloader.dart';
import '../../../reports/data/services/report_exporters.dart';

/// Abre la vista previa/diálogo de impresión en Web, Android e iOS para un PDF
/// imprimible, con respaldo automático a descarga local si no está disponible.
Future<String> printOrSavePdfReport(ReportFile file) async {
  try {
    final printed = await Printing.layoutPdf(
      name: file.name,
      onLayout: (_) async => Uint8List.fromList(file.bytes),
    );
    if (printed) {
      return 'Documento listo para imprimir (${file.name})';
    }
    return 'Vista de impresión cerrada';
  } catch (_) {
    return saveReportBytes(file.bytes, file.name, mimeType: file.mimeType);
  }
}
