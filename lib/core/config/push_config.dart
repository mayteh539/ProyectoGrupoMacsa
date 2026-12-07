import 'package:firebase_core/firebase_core.dart';

/// Configuracion opcional de FCM.
///
/// En desarrollo local no hace falta definir nada: las notificaciones de
/// ticket se prueban por Socket.io con sonido local. Para activar FCM basta
/// ejecutar con:
///
/// ```
/// flutter run \
///   --dart-define=PUSH_ENABLED=true \
///   --dart-define=FIREBASE_API_KEY=... \
///   --dart-define=FIREBASE_APP_ID=... \
///   --dart-define=FIREBASE_MESSAGING_SENDER_ID=... \
///   --dart-define=FIREBASE_PROJECT_ID=...
/// ```
class PushConfig {
  PushConfig._();

  static const bool enabled = bool.fromEnvironment(
    'PUSH_ENABLED',
    defaultValue: false,
  );

  static const String apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const String messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  static const String projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

  static FirebaseOptions? get options {
    if (!enabled) return null;
    if (apiKey.isEmpty ||
        appId.isEmpty ||
        messagingSenderId.isEmpty ||
        projectId.isEmpty) {
      return null;
    }
    return FirebaseOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: messagingSenderId,
      projectId: projectId,
    );
  }
}
