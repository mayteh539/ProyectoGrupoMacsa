import 'dart:typed_data';

/// Archivo listo para enviarse en un formulario multipart.
class UploadFile {
  const UploadFile({
    required this.name,
    required this.bytes,
    this.mimeType = 'application/octet-stream',
  });

  final String name;
  final Uint8List bytes;

  /// Tipo MIME real del archivo. El backend rechaza cualquier envio que no
  /// declare `image/jpeg`, `image/png` o `image/webp`.
  final String mimeType;

  int get sizeBytes => bytes.length;
}
