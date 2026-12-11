// Captura una foto con la camara del navegador (Web/PC).
//
// En Web se usa getUserMedia con una vista previa y un boton de captura. En
// Android/iOS la camara nativa la resuelve `PhotoPickerService`.
export 'web_camera_capture_stub.dart'
    if (dart.library.html) 'web_camera_capture_web.dart';
