/// Implementacion por defecto; sustituida en movil/escritorio y en web.
Future<String> saveReportBytes(
  List<int> bytes,
  String fileName, {
  String mimeType = 'application/octet-stream',
}) async {
  throw UnsupportedError(
    'La descarga de archivos no esta disponible en esta plataforma',
  );
}
