import 'package:universal_html/html.dart' as html;

/// Sonido suave de tickets nuevos para Web/PC.
///
/// Los navegadores bloquean el audio hasta que la persona interactua con la
/// pagina. El servicio instala escuchas silenciosas de `pointerdown` y
/// `touchstart`: en el primer toque habilita el audio sin que se escuche nada.
/// Si aun asi el navegador bloquea la reproduccion, [play] devuelve `false`
/// para que la pantalla muestre un aviso visual limpio, sin errores en consola.
class TicketAlertSound {
  TicketAlertSound._() {
    _instalarDesbloqueo();
  }

  static final TicketAlertSound instance = TicketAlertSound._();

  /// Ruta publica del asset declarado en `pubspec.yaml`.
  static const String assetPath = 'assets/assets/sounds/ticket_alert.wav';
  static const double _volumen = 0.65;

  html.AudioElement? _audio;
  bool _desbloqueado = false;
  bool _bloqueado = false;
  void Function(html.Event)? _escuchaDesbloqueo;

  bool get isSupported => true;

  bool get isBlocked => _bloqueado;

  html.AudioElement get _reproductor {
    return _audio ??= html.AudioElement(assetPath)
      ..preload = 'auto'
      ..volume = _volumen;
  }

  /// Intenta reproducir la alerta. Devuelve `false` si el navegador la bloquea.
  Future<bool> play() async {
    try {
      final player = _reproductor;
      player.pause();
      player.currentTime = 0;
      await player.play();
      _desbloqueado = true;
      _bloqueado = false;
      return true;
    } catch (_) {
      _bloqueado = true;
      return false;
    }
  }

  void _instalarDesbloqueo() {
    void escucha(html.Event event) => _intentarDesbloqueo();

    _escuchaDesbloqueo = escucha;
    html.document.addEventListener('pointerdown', escucha);
    html.document.addEventListener('touchstart', escucha);
    html.document.addEventListener('keydown', escucha);
  }

  /// Reproduce en silencio durante el primer gesto para habilitar el audio.
  void _intentarDesbloqueo() {
    if (_desbloqueado) {
      _quitarEscuchas();
      return;
    }

    final player = _reproductor;
    final volumenAnterior = player.volume;
    player.volume = 0;

    player
        .play()
        .then((_) {
          player.pause();
          player.currentTime = 0;
          player.volume = volumenAnterior;
          _desbloqueado = true;
          _quitarEscuchas();
        })
        .catchError((_) {
          player.volume = volumenAnterior;
        });
  }

  void _quitarEscuchas() {
    final escucha = _escuchaDesbloqueo;
    if (escucha == null) return;
    html.document.removeEventListener('pointerdown', escucha);
    html.document.removeEventListener('touchstart', escucha);
    html.document.removeEventListener('keydown', escucha);
    _escuchaDesbloqueo = null;
  }
}
