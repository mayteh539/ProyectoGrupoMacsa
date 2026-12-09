import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Guarda los bytes del informe y devuelve la ruta final del archivo.
///
/// No se usan rutas fijas: en escritorio se prefiere Descargas y en movil el
/// directorio de documentos de la aplicacion.
Future<String> saveReportBytes(
  List<int> bytes,
  String fileName, {
  String mimeType = 'application/octet-stream',
}) async {
  final Directory directory;
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    directory =
        await getDownloadsDirectory() ??
        await getApplicationDocumentsDirectory();
  } else {
    directory = await getApplicationDocumentsDirectory();
  }

  final file = File('${directory.path}${Platform.pathSeparator}$fileName');
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
