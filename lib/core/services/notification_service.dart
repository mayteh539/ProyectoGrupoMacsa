import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Servicio de notificaciones locales con alerta sonora.
///
/// El canal de Android usa el recurso `res/raw/ticket_alert.wav` y el de iOS
/// usa el archivo `ticket_alert.wav` incluido en el bundle. El mismo nombre se
/// envia desde el backend en los payloads de FCM/APNs.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String channelId = 'ticket_alerts';
  static const String channelName = 'Alertas de tickets';
  static const String channelDescription =
      'Avisos sonoros de tickets nuevos y actualizaciones';
  static const String soundResource = 'ticket_alert';
  static const String soundFile = 'ticket_alert.wav';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final StreamController<String> _tapController =
      StreamController<String>.broadcast();
  final Map<String, DateTime> _ultimasAlertas = <String, DateTime>{};

  bool _initialized = false;
  int _nextId = 1000;

  /// Web y escritorio no tienen canal de notificaciones nativo; en esas
  /// plataformas el servicio es un no-op para no romper la aplicacion.
  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Stream<String> get onNotificationTap => _tapController.stream;

  Future<void> initialize() async {
    if (!isSupported || _initialized) return;

    await _plugin.initialize(
      settings: InitializationSettings(
        android: const AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        if (response.payload != null && response.payload!.isNotEmpty) {
          _tapController.add(response.payload!);
        }
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );
    _initialized = true;
  }

  /// Solicita permisos de notificacion y sonido (Android 13+ / iOS).
  Future<bool> requestPermissions() async {
    if (!isSupported) return false;
    if (!_initialized) await initialize();

    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.requestNotificationsPermission() ?? false;
    }

    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await ios?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        ) ??
        false;
  }

  /// Muestra una notificacion con sonido.
  ///
  /// [key] evita duplicar la alerta cuando el mismo ticket llega por Socket.io
  /// y por FCM en unos segundos.
  Future<bool> showTicketAlert({
    required String title,
    required String body,
    String? key,
    String? payload,
  }) async {
    if (!isSupported) return false;
    if (!_initialized) await initialize();

    final ahora = DateTime.now();
    if (key != null && key.isNotEmpty) {
      final anterior = _ultimasAlertas[key];
      if (anterior != null &&
          ahora.difference(anterior) < const Duration(seconds: 8)) {
        return false;
      }
      _ultimasAlertas[key] = ahora;
      if (_ultimasAlertas.length > 60) {
        _ultimasAlertas.removeWhere(
          (_, fecha) => ahora.difference(fecha) > const Duration(minutes: 5),
        );
      }
    }

    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: const RawResourceAndroidNotificationSound(soundResource),
      enableVibration: true,
      ticker: title,
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: soundFile,
    );

    await _plugin.show(
      id: _nextId++,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      ),
      payload: payload,
    );
    return true;
  }

  /// Alerta usada por el boton temporal de pruebas en Perfil.
  Future<bool> playTestAlert() {
    return showTicketAlert(
      title: 'Prueba de sonido',
      body: 'Asi suena una alerta de ticket nuevo.',
      key: 'test-${DateTime.now().microsecondsSinceEpoch}',
      payload: 'test',
    );
  }
}

/// Necesario para que el plugin pueda entregar el tap en segundo plano.
@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) {
  // La navegacion se resuelve cuando la app vuelve a primer plano desde
  // `getNotificationAppLaunchDetails`; aqui solo se conserva el payload.
}
