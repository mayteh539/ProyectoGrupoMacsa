// Reproduce un aviso sonoro corto al detectar un ticket nuevo.
//
// En Web se usa un elemento de audio del navegador (la implementacion se elige
// en tiempo de compilacion). En Android/iOS el sonido lo entrega el servicio de
// notificaciones locales, por lo que esta implementacion es un no-op.
export 'ticket_alert_sound_stub.dart'
    if (dart.library.html) 'ticket_alert_sound_web.dart';
