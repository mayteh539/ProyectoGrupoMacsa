import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, debugPrint, defaultTargetPlatform, kIsWeb;

import '../config/push_config.dart';
import 'notification_service.dart';

/// Puente entre FCM y el servicio de notificaciones locales.
///
/// FCM no muestra ni reproduce nada cuando la app esta en primer plano: por
/// eso los mensajes foreground se reenvian a [NotificationService], que usa el
/// canal con sonido. En segundo plano el sistema usa el canal de Android y el
/// campo `sound` del payload APNs en iOS.
class PushNotificationService {
  PushNotificationService._();

  static final PushNotificationService instance = PushNotificationService._();

  bool _initialized = false;

  bool get isConfigured => PushConfig.options != null;

  Future<void> initialize() async {
    if (!_isMobile || !isConfigured || _initialized) return;

    try {
      await _initFirebase();
      final messaging = FirebaseMessaging.instance;

      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );
      // En primer plano lo gestiona NotificationService para garantizar el
      // sonido personalizado tambien en iOS.
      await messaging.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: false,
        sound: false,
      );

      FirebaseMessaging.onMessage.listen(_onForegroundMessage);
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      _initialized = true;
      debugPrint('FCM inicializado para alertas de tickets');
    } catch (error) {
      debugPrint('No fue posible inicializar FCM: $error');
    }
  }

  Future<String?> token() async {
    await initialize();
    if (!_initialized) return null;
    try {
      // El backend envia con `messaging.send({token})`; se mantiene getToken
      // mientras firebase_messaging conserva la compatibilidad con FCM token.
      // ignore: deprecated_member_use
      return await FirebaseMessaging.instance.getToken();
    } catch (error) {
      debugPrint('No fue posible obtener el token de FCM: $error');
      return null;
    }
  }

  bool get _isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> _initFirebase() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: PushConfig.options);
    }
  }

  void _onForegroundMessage(RemoteMessage message) {
    final data = message.data;
    final title =
        message.notification?.title ??
        data['titulo']?.toString() ??
        'Nuevo ticket';
    final body =
        message.notification?.body ??
        data['mensaje']?.toString() ??
        'Actualizacion de ticket';

    unawaited(
      NotificationService.instance.showTicketAlert(
        title: title,
        body: body,
        key: data['alert_key']?.toString() ?? message.messageId,
        payload: jsonEncode({
          'id_ticket': data['id_ticket'],
          'codigo_ticket': data['codigo_ticket'],
        }),
      ),
    );
  }
}

/// Lee FCM en segundo plano y muestra la misma alerta sonora.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (kIsWeb) return;

  try {
    if (Firebase.apps.isEmpty && PushConfig.options != null) {
      await Firebase.initializeApp(options: PushConfig.options);
    }
    final data = message.data;
    await NotificationService.instance.showTicketAlert(
      title:
          message.notification?.title ??
          data['titulo']?.toString() ??
          'Nuevo ticket',
      body:
          message.notification?.body ??
          data['mensaje']?.toString() ??
          'Actualizacion de ticket',
      key: data['alert_key']?.toString() ?? message.messageId,
      payload: jsonEncode({
        'id_ticket': data['id_ticket'],
        'codigo_ticket': data['codigo_ticket'],
      }),
    );
  } catch (error) {
    debugPrint('Error al procesar notificacion FCM en segundo plano: $error');
  }
}
