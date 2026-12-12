import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/upload_file.dart';
import 'image_upload_validator.dart';

/// Origenes disponibles para la evidencia fotografica.
enum PhotoSource { camera, gallery }

/// Motivos por los que una captura o seleccion no pudo completarse.
///
/// La pantalla usa este valor para explicar el problema y ofrecer la galeria
/// como alternativa, sin exponer codigos tecnicos al usuario.
enum PhotoFailure {
  permissionDenied,
  cameraUnavailable,
  cameraBusy,
  galleryUnavailable,
  busy,
  failed,
}

/// Error controlado del flujo de evidencia fotografica.
class PhotoPickerException implements Exception {
  const PhotoPickerException(
    this.failure, {
    this.source = PhotoSource.camera,
    this.cause,
  });

  final PhotoFailure failure;
  final PhotoSource source;
  final Object? cause;

  String get message => messageFor(failure, source);

  @override
  String toString() => message;

  /// Mensaje operativo listo para mostrar en un SnackBar o dialogo.
  static String messageFor(PhotoFailure failure, PhotoSource source) {
    final esCamara = source == PhotoSource.camera;
    return switch (failure) {
      PhotoFailure.permissionDenied =>
        esCamara
            ? 'Permiso de camara denegado. Habilitalo en los ajustes del dispositivo o selecciona la foto de la galeria.'
            : 'Permiso de galeria denegado. Habilitalo en los ajustes del dispositivo e intenta de nuevo.',
      PhotoFailure.cameraUnavailable => 'Este equipo no tiene una camara disponible. Puedes adjuntar la evidencia desde la galeria.',
      PhotoFailure.cameraBusy => 'La camara esta en uso por otra aplicacion. Cierrala e intenta de nuevo o usa la galeria.',
      PhotoFailure.galleryUnavailable => 'No se pudo abrir la galeria. Revisa los permisos de fotos e intenta de nuevo.',
      PhotoFailure.busy =>
        'Ya hay una seleccion en curso. Espera un momento e intenta de nuevo.',
      PhotoFailure.failed =>
        esCamara
            ? 'No se pudo tomar la foto. Intenta de nuevo o adjunta la evidencia desde la galeria.'
            : 'No se pudo cargar la imagen. Intenta nuevamente.',
    };
  }
}

/// Resultado de la captura con la camara del navegador.
///
/// `cancelled` representa una accion deliberada del usuario; `failed` indica
/// un problema real que la pantalla debe explicar y resolver con la galeria.
class PhotoCaptureResult {
  const PhotoCaptureResult._(this.file, this.failure, this.galleryRequested);

  const PhotoCaptureResult.captured(UploadFile file)
    : this._(file, null, false);

  const PhotoCaptureResult.cancelled() : this._(null, null, false);

  const PhotoCaptureResult.failed(PhotoFailure failure)
    : this._(null, failure, false);

  /// El usuario pidio continuar con la galeria desde el dialogo de la camara.
  const PhotoCaptureResult.galleryFallback(PhotoFailure failure)
    : this._(null, failure, true);

  final UploadFile? file;
  final PhotoFailure? failure;
  final bool galleryRequested;

  bool get isCancelled => file == null && failure == null && !galleryRequested;
}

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

  static const MethodChannel _cameraChannel = MethodChannel(
    'com.grupomacsa.macsa_tickets_app/camera',
  );

  /// La camara esta disponible en Android, iOS y Web (captura nativa del
  /// navegador). La galeria queda siempre como alternativa.
  static bool get supportsCamera => true;

  /// `true` mientras hay una captura o seleccion en curso. Evita que dos
  /// toques seguidos disparen `pickImage` en paralelo (Android lanza
  /// "already_active" y deja de responder a nuevas cargas).
  bool get isPicking => _picking;

  /// Confirma con la plataforma que existe hardware de camara antes de abrir
  /// el selector. En Android consulta el PackageManager; en iOS devuelve
  /// `true` y `image_picker` informa `no_available_camera` si no existe. En
  /// Web la comprobacion la hace `WebCameraCapture` enumerando dispositivos.
  Future<bool> hasCamera() async {
    if (kIsWeb) return _picker.supportsImageSource(ImageSource.camera);
    if (defaultTargetPlatform != TargetPlatform.android) return true;
    try {
      return await _cameraChannel.invokeMethod<bool>('hasCamera') ?? true;
    } on MissingPluginException {
      // Sin canal nativo disponible: la captura seguira el flujo normal y
      // cualquier ausencia real de camara se informa como error controlado.
      return true;
    } catch (_) {
      return true;
    }
  }

  Future<UploadFile?> pick(PhotoSource source) async {
    // Serializa las llamadas: si ya hay una seleccion activa no se lanza otra.
    if (_picking) {
      throw PhotoPickerException(PhotoFailure.busy, source: source);
    }

    final imageSource = source == PhotoSource.camera
        ? ImageSource.camera
        : ImageSource.gallery;

    _picking = true;
    try {
      if (!_picker.supportsImageSource(imageSource)) {
        throw PhotoPickerException(
          source == PhotoSource.camera
              ? PhotoFailure.cameraUnavailable
              : PhotoFailure.galleryUnavailable,
          source: source,
        );
      }

      final picked = await _picker.pickImage(
        source: imageSource,
        imageQuality: imageQuality,
        maxWidth: maxWidth,
      );
      // `null` es una cancelacion deliberada del selector: la pantalla decide
      // si muestra un aviso neutral, nunca un error tecnico.
      if (picked == null) return null;
      return await _fromXFile(picked);
    } catch (error) {
      throw _mapError(error, source);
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
      throw const PhotoPickerException(
        PhotoFailure.busy,
        source: PhotoSource.gallery,
      );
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
    } catch (error) {
      throw _mapError(error, PhotoSource.gallery);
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

  PhotoPickerException _mapError(Object error, PhotoSource source) {
    if (error is PhotoPickerException) return error;

    final codigo = error is PlatformException ? error.code.toLowerCase() : '';
    final detalle = '${error.toString().toLowerCase()} $codigo';

    if (codigo.contains('camera_access_denied') ||
        codigo.contains('photo_access_denied') ||
        detalle.contains('permission denied') ||
        detalle.contains('notallowed') ||
        detalle.contains('access_denied')) {
      return PhotoPickerException(
        PhotoFailure.permissionDenied,
        source: source,
        cause: error,
      );
    }
    if (codigo.contains('no_available_camera') ||
        detalle.contains('no camera') ||
        detalle.contains('camera not available') ||
        detalle.contains('unimplemented')) {
      return PhotoPickerException(
        source == PhotoSource.camera
            ? PhotoFailure.cameraUnavailable
            : PhotoFailure.galleryUnavailable,
        source: source,
        cause: error,
      );
    }
    if (codigo.contains('already_active') ||
        detalle.contains('already active')) {
      return PhotoPickerException(
        PhotoFailure.busy,
        source: source,
        cause: error,
      );
    }
    if (source == PhotoSource.gallery && detalle.contains('permission')) {
      return PhotoPickerException(
        PhotoFailure.permissionDenied,
        source: source,
        cause: error,
      );
    }
    return PhotoPickerException(
      PhotoFailure.failed,
      source: source,
      cause: error,
    );
  }

  /// Mensaje operativo, sin exponer excepciones tecnicas al usuario.
  static String errorMessage(Object error, PhotoSource source) {
    if (error is PhotoPickerException) return error.message;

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
