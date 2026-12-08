import 'dart:typed_data';

import '../models/upload_file.dart';

/// Reglas de validacion y deteccion de tipo para la evidencia fotografica.
///
/// El backend solo acepta `image/jpeg`, `image/png` e `image/webp` hasta un
/// tamano maximo configurable (5 MB por defecto). Detectar el tipo por los
/// bytes evita que un archivo renombrado o un HEIC de camara provoquen un
/// rechazo del servidor despues de subir toda la imagen.
class ImageUploadValidator {
  ImageUploadValidator._();

  static const int maxBytes = 5 * 1024 * 1024;

  static const Set<String> allowedMimeTypes = <String>{
    'image/jpeg',
    'image/png',
    'image/webp',
  };

  /// Devuelve el MIME real segun la firma del archivo; cae al nombre solo si
  /// los bytes no permiten identificarlo.
  static String? detectMimeType(Uint8List bytes, {String? fileName}) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A) {
      return 'image/png';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 && // R
        bytes[1] == 0x49 && // I
        bytes[2] == 0x46 && // F
        bytes[3] == 0x46 && // F
        bytes[8] == 0x57 && // W
        bytes[9] == 0x45 && // E
        bytes[10] == 0x42 && // B
        bytes[11] == 0x50) {
      return 'image/webp';
    }

    final extension = fileName?.toLowerCase().split('.').lastOrNull;
    switch (extension) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return null;
    }
  }

  /// `null` si la imagen es valida; si no, un mensaje listo para el usuario.
  static String? validate(UploadFile file) {
    final mime = detectMimeType(file.bytes, fileName: file.name);
    if (mime == null || !allowedMimeTypes.contains(mime)) {
      return 'Formato no permitido. Usa una imagen JPG, PNG o WEBP.';
    }
    if (file.bytes.isEmpty) {
      return 'La imagen esta vacia. Selecciona otro archivo.';
    }
    if (file.bytes.length > maxBytes) {
      return 'La imagen supera los 5 MB. Elige una mas ligera.';
    }
    return null;
  }

  /// Devuelve una copia del archivo con el MIME detectado.
  static UploadFile normalize(UploadFile file) {
    final mime = detectMimeType(file.bytes, fileName: file.name);
    if (mime == null || mime == file.mimeType) return file;
    return UploadFile(name: file.name, bytes: file.bytes, mimeType: mime);
  }
}
