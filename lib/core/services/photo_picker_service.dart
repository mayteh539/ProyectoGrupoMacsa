import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../models/upload_file.dart';

/// Origenes disponibles para la evidencia fotografica.
enum PhotoSource { camera, gallery }

/// Captura o selecciona una imagen con la configuracion corporativa.
///
/// En Web solo se permite la galeria: `ImageSource.camera` no esta disponible
/// en el navegador. En movil se comprime para no saturar la red ni el servidor.
class PhotoPickerService {
  PhotoPickerService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  static const int imageQuality = 80;
  static const double maxWidth = 1280;

  /// La camara solo existe en Android/iOS; en Web se oculta la opcion.
  static bool get supportsCamera => !kIsWeb;

  Future<UploadFile?> pick(PhotoSource source) async {
    if (source == PhotoSource.camera && kIsWeb) return null;

    final picked = await _picker.pickImage(
      source: source == PhotoSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      imageQuality: imageQuality,
      maxWidth: maxWidth,
    );
    if (picked == null) return null;

    final bytes = await picked.readAsBytes();
    return UploadFile(name: picked.name, bytes: bytes);
  }

  /// Mensaje operativo, sin exponer excepciones tecnicas al usuario.
  static String errorMessage(Object error, PhotoSource source) {
    final detalle = error.toString().toLowerCase();
    if (source == PhotoSource.camera &&
        (detalle.contains('permission') || detalle.contains('camera'))) {
      return 'Permiso de camara denegado. Habilitalo en los ajustes de la aplicacion.';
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
