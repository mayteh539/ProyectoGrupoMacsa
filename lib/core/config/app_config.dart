import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Configuracion central de la aplicacion.
///
/// La URL se resuelve en este orden:
/// 1. `--dart-define=API_URL=...` (opcional, tiene prioridad).
/// 2. Valor por defecto segun la plataforma:
///    - Web: `http://localhost:3000` (API en la misma PC).
///    - Android: `http://192.168.1.185:3000` (IP LAN de la maquina de la API).
///
/// Así `flutter run -d edge` y el APK funcionan sin parametros manuales.
class AppConfig {
  AppConfig._();

  /// Respaldo para Web/Desktop cuando no se pasa `API_URL`.
  static const String webFallbackUrl = 'http://localhost:3000';

  /// Respaldo para Android en la red local de la empresa.
  ///
  /// Si la IP del servidor cambia (DHCP), recompile el APK indicando la nueva
  /// URL con `--dart-define=API_URL=http://<IP>:3000`.
  static const String androidFallbackUrl = 'http://192.168.1.171:3000';

  static const String _override = String.fromEnvironment('API_URL');

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static String get baseUrl {
    final configured = _override.trim();
    final url = configured.isNotEmpty
        ? configured
        : (_isAndroid ? androidFallbackUrl : webFallbackUrl);
    return url.replaceAll(RegExp(r'/+$'), '');
  }

  static String get apiBaseUrl => '$baseUrl/api';
  static String get socketUrl => baseUrl;

  static const String appName = 'Macsa Tickets';
  static const String appVersion = '1.0.0';

  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 30);

  /// Persistencia remota de soporte externo (API/SQL Server).
  ///
  /// Se mantiene desactivada mientras el backend no exponga los endpoints;
  /// para habilitarla al compilar/ejecutar:
  /// `--dart-define=EXTERNAL_SUPPORT_REMOTE=true`.
  static const bool externalSupportRemoteEnabled = bool.fromEnvironment(
    'EXTERNAL_SUPPORT_REMOTE',
    defaultValue: false,
  );
}
