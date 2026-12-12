import 'package:flutter/widgets.dart';

import 'photo_picker_service.dart';

/// En Android/iOS la captura la resuelve la camara nativa de `image_picker`.
class WebCameraCapture {
  WebCameraCapture._();

  static bool get isSupported => false;

  static Future<PhotoCaptureResult> takePhoto(BuildContext context) async {
    return const PhotoCaptureResult.failed(PhotoFailure.cameraUnavailable);
  }
}
