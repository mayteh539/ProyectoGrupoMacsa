// Guarda el informe en Descargas/Documentos (movil y escritorio) o lo entrega
// al navegador como descarga (web). La implementacion se elige en tiempo de
// compilacion para que el codigo de una plataforma no se mezcle con el de otra.
export 'report_downloader_stub.dart'
    if (dart.library.io) 'report_downloader_io.dart'
    if (dart.library.html) 'report_downloader_web.dart';
