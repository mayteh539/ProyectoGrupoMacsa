import 'package:flutter/widgets.dart';

import '../models/upload_file.dart';

/// En Android/iOS la captura la resuelve la camara nativa de `image_picker`.
class WebCameraCapture {
  WebCameraCapture._();

  static bool get isSupported => false;

  static Future<UploadFile?> takePhoto(BuildContext context) async => null;
}
