import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../models/upload_file.dart';
import 'image_upload_validator.dart';

/// Origenes disponibles para la evidencia fotografica.
enum PhotoSource { camera, gallery }

/// Captura o selecciona una imagen con la configuracion corporativa.
///
/// En Web se usa el selector nativo del navegador: los moviles abren la camara
/// directamente (atributo `capture`) y el escritorio conserva la galeria como
/// alternativa. En movil se comprime para no saturar la red ni el servidor.
class PhotoPickerService {
  PhotoPickerService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;
  bool _picking = false;

  static const int imageQuality = 80;
  static const double maxWidth = 1280;

  /// La camara esta disponible en Android, iOS y Web (captura nativa del
  /// navegador). La galeria queda siempre como alternativa.
  static bool get supportsCamera => true;

  /// `true` mientras hay una captura o seleccion en curso. Evita que dos
  /// toques seguidos disparen `pickImage` en paralelo (Android lanza
  /// "already_active" y deja de responder a nuevas cargas).
  bool get isPicking => _picking;

  Future<UploadFile?> pick(PhotoSource source) async {
    // Serializa las llamadas: si ya hay una seleccion activa no se lanza otra.
    if (_picking) return null;

    _picking = true;
    try {
      final picked = await _picker.pickImage(
        source: source == PhotoSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        imageQuality: imageQuality,
        maxWidth: maxWidth,
      );
      if (picked == null) return null;
      return await _fromXFile(picked);
    } finally {
      _picking = false;
    }
  }

  /// Seleccion multiple desde la galeria (Web y movil).
  ///
  /// Devuelve solo archivos validos; los rechazados se informan aparte para
  /// que la pantalla pueda mostrar el motivo sin perder el resto del lote.
  Future<({List<UploadFile> validas, List<String> errores})> pickMultiple({
    int max = 5,
  }) async {
    if (_picking) {
      return (validas: const <UploadFile>[], errores: const <String>[]);
    }

    _picking = true;
    try {
      final picked = await _picker.pickMultiImage(
        imageQuality: imageQuality,
        maxWidth: maxWidth,
        limit: max,
      );
      final validas = <UploadFile>[];
      final errores = <String>[];
      for (final file in picked) {
        final upload = await _fromXFile(file);
        final error = ImageUploadValidator.validate(upload);
        if (error != null) {
          errores.add('${upload.name}: $error');
        } else {
          validas.add(ImageUploadValidator.normalize(upload));
        }
      }
      return (validas: validas, errores: errores);
    } finally {
      _picking = false;
    }
  }

  /// Recupera la imagen que Android conservo cuando el sistema destruyo la
  /// actividad durante la captura. Sin esto la siguiente carga parece "no
  /// hacer nada" hasta reiniciar la aplicacion.
  Future<UploadFile?> retrieveLost() async {
    if (kIsWeb) return null;
    try {
      final response = await _picker.retrieveLostData();
      if (response.isEmpty) return null;
      final file =
          response.file ??
          (response.files != null && response.files!.isNotEmpty
              ? response.files!.first
              : null);
      if (file == null) return null;
      return await _fromXFile(file);
    } catch (_) {
      return null;
    }
  }

  Future<UploadFile> _fromXFile(XFile picked) async {
    final bytes = await picked.readAsBytes();
    final mime =
        ImageUploadValidator.detectMimeType(bytes, fileName: picked.name) ??
        'application/octet-stream';
    return UploadFile(name: picked.name, bytes: bytes, mimeType: mime);
  }

  /// Mensaje operativo, sin exponer excepciones tecnicas al usuario.
  static String errorMessage(Object error, PhotoSource source) {
    final detalle = error.toString().toLowerCase();
    if (detalle.contains('already_active') ||
        detalle.contains('already active')) {
      return 'Ya hay una seleccion en curso. Espera un momento e intenta de nuevo.';
    }
    if (source == PhotoSource.camera &&
        (detalle.contains('permission') ||
            detalle.contains('camera') ||
            detalle.contains('notallowed'))) {
      return kIsWeb
          ? 'No se pudo abrir la camara. Revisa el permiso del navegador o usa Seleccionar de galeria.'
          : 'Permiso de camara denegado. Habilitalo en los ajustes de la aplicacion.';
    }
    if (source == PhotoSource.gallery &&
        (detalle.contains('permission') ||
            detalle.contains('gallery') ||
            detalle.contains('storage'))) {
      return 'No se pudo acceder a la galeria. Revisa los permisos de almacenamiento.';
    }
    return 'No se pudo cargar la imagen. Intenta nuevamente.';
  }
}
