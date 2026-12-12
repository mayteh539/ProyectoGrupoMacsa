# Notificaciones con sonido (tickets)

## Que se implemento

- Canal de Android `ticket_alerts` con `Importance.max`, `Priority.high`,
  `playSound: true` y sonido personalizado
  `android/app/src/main/res/raw/ticket_alert.wav`.
- Notificaciones de iOS con `DarwinNotificationDetails(sound:
  'ticket_alert.wav', presentSound: true)`.
- Servicio `NotificationService` que muestra la alerta tanto cuando la app
  esta en primer plano (eventos Socket.io y mensajes FCM foreground) como
  cuando el sistema entrega la notificacion en segundo plano.
- Servicio opcional `PushNotificationService` para FCM. Si no hay credenciales,
  la app funciona igual con Socket.io + notificaciones locales.
- Boton temporal **Probar sonido de notificacion** en `Mi perfil`.

## Archivo de sonido

El alerta es un ping corporativo de dos notas (A#5 -> D#6), WAV PCM mono a
44.1 kHz y 0.75 s. Esta repetido en:

```
assets/sounds/ticket_alert.wav
android/app/src/main/res/raw/ticket_alert.wav
ios/Runner/Assets/ticket_alert.wav
```

En iOS, al generar la plataforma, `ticket_alert.wav` debe anadirse a
**Copy Bundle Resources** del target `Runner` (ver
`ios/Runner/Assets/README.md`).

## Prueba rapida en desarrollo local

1. Ejecutar la API y la app (`flutter run`).
2. Entrar a **Mi perfil** y pulsar **Probar sonido de notificacion**.
3. Tambien se reproduce la alerta al crear/actualizar un ticket con la app
   abierta, porque `AppShell` reenvia los eventos Socket.io al canal sonoro.

No hace falta compilar un APK ni configurar Firebase para esta prueba.

## Activar FCM (cuando haya credenciales)

Colocar `google-services.json` en `android/app/` (el plugin de Gradle se aplica
automaticamente solo si el archivo existe) y ejecutar:

```bash
flutter run \
  --dart-define=PUSH_ENABLED=true \
  --dart-define=FIREBASE_API_KEY=... \
  --dart-define=FIREBASE_APP_ID=... \
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=... \
  --dart-define=FIREBASE_PROJECT_ID=...
```

En la API (`ApiGrupoMacsa`):

1. Ejecutar `npm run db:setup` para crear `dbo.DispositivosToken` (script
   `database/13_push_tokens.sql`).
2. Definir `FCM_ENABLED=true` y las credenciales de Firebase en `.env`
   (`GOOGLE_APPLICATION_CREDENTIALS` o `FIREBASE_PROJECT_ID`,
   `FIREBASE_CLIENT_EMAIL` y `FIREBASE_PRIVATE_KEY`). Sin estos valores el
   envio push es un no-op y la app sigue funcionando por Socket.io.
3. La app registra automaticamente su token con `POST /api/push/token` cuando
   FCM esta activo.

El payload construido por `src/modules/push/push-payload.ts` es:

```json
{
  "notification": { "title": "Nuevo ticket TKT-123", "body": "Impresora sin conexion" },
  "android": {
    "notification": {
      "channelId": "ticket_alerts",
      "sound": "ticket_alert",
      "priority": "high"
    }
  },
  "apns": {
    "payload": {
      "aps": {
        "sound": "ticket_alert.wav",
        "badge": 1,
        "content-available": 1
      }
    }
  },
  "data": {
    "event": "ticket:creado",
    "id_ticket": "123",
    "codigo_ticket": "TKT-123",
    "id_notificacion": "7",
    "alert_key": "ticket:creado:123:7",
    "sound": "ticket_alert"
  }
}
```

Notas:

- En Android 8+ el sonido lo define el canal; por eso `channelId` debe ser
  `ticket_alerts`, el mismo canal usado por `flutter_local_notifications`.
- FCM HTTP v1 no admite `sound` dentro de `notification`; el valor se envia en
  `data.sound` y, de forma efectiva, en `android.notification.sound` y
  `apns.payload.aps.sound`.
- Los eventos Socket.io (`notificacion:nueva`, `ticket:creado`,
  `ticket:asignado`, `ticket:actualizado`) llevan `sound` y `alert_key`.

## Deduplicacion

Si un mismo ticket llega por Socket.io y por FCM, `NotificationService` evita
reproducir dos alertas usando `alert_key` (o el id del evento) durante 8
segundos.

## Aviso de ticket resuelto al solicitante

Cuando el tecnico marca el ticket como `RESUELTO`:

- `AppShell` consulta el detalle y solo emite la alerta si el usuario es el
  solicitante dueno del ticket. La firma `id_ticket:fecha_resolucion` evita
  repetir el aviso para el mismo cambio.
- Se reproduce el sonido configurado (Web con `AudioElement`; Android/iOS con
  notificacion local y `ticket_alert.wav`) y se muestra un aviso morado en
  pantalla (`#F5F3FF` de fondo, borde `#DDD6FE`, texto `#6D28D9`).
- Se agrega a la bandeja un aviso provisional `TICKET_RESUELTO`. Si el backend
  tambien envia su notificacion, el aviso local se reemplaza para no duplicar
  filas.
- La tarjeta de confirmacion del detalle invita a **Si, quedo bien** (cierra el
  ticket y abre la encuesta de satisfaccion) o **No, sigue el problema**
  (reabre el ticket con el motivo indicado).

