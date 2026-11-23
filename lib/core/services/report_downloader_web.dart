import 'dart:async';
import 'dart:typed_data';

import 'package:universal_html/html.dart' as html;

/// Dispara la descarga directa en el navegador sin escribir en el dispositivo.
Future<String> saveReportBytes(
  List<int> bytes,
  String fileName, {
  String mimeType = 'application/octet-stream',
}) async {
  final blob = html.Blob([Uint8List.fromList(bytes)], mimeType);
  final url = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement(href: url)
    ..download = fileName
    ..style.display = 'none';
  html.document.body?.children.add(anchor);
  anchor.click();
  anchor.remove();
  unawaited(
    Future<void>.delayed(
      const Duration(seconds: 2),
      () => html.Url.revokeObjectUrl(url),
    ),
  );
  return 'Descarga iniciada en el navegador';
}
