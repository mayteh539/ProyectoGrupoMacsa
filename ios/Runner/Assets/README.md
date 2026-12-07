# Sonido de notificacion (iOS)

Este directorio contiene `ticket_alert.wav`, el mismo alerto usado en Android
(`android/app/src/main/res/raw/`) y en los payloads de FCM/APNs.

Cuando se genere la plataforma iOS (`flutter create --platforms=ios .`), el
archivo debe quedar incluido en **Build Phases → Copy Bundle Resources** del
target `Runner`. El nombre que se usa en el payload APNs y en
`DarwinNotificationDetails(sound: ...)` es exactamente:

```
ticket_alert.wav
```

El archivo es WAV PCM mono de 44.1 kHz y 0.75 s (dentro del limite de 30 s de
Apple para sonidos de notificacion).
