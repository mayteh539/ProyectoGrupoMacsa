# Macsa Tickets - Aplicacion Flutter

Aplicacion web y Android del sistema de tickets de soporte tecnico de
**Grupo Macsa**, construida con Flutter y Clean Architecture.

Consume la API del proyecto hermano `ApiGrupoMacsa`
(Node.js + TypeScript + SQL Server + Socket.io).

## Funcionalidades

### Por rol

- **ADMIN_IT**
  - Ve todos los tickets y sus indicadores.
  - Asigna y reasigna tecnicos.
  - Cambia estados, agrega notas y evidencias.
  - Acceso al dashboard y a los reportes.
  - Consulta la auditoria de acciones y eliminaciones (pestana exclusiva).
- **TECNICO_IT**
  - Ve los tickets del departamento de IT.
  - Inicia y resuelve los tickets que tiene asignados.
  - Agrega notas y evidencias.
- **SOLICITANTE**
  - Crea tickets con evidencia fotografica.
  - Consulta el estado y el kardex de sus tickets.
  - Cancela tickets en `ABIERTO` o `ASIGNADO`.
  - Responde la encuesta obligatoria cuando el ticket esta `RESUELTO`.

### Generales

- Login con JWT y almacenamiento seguro del token.
- Listado con busqueda, filtros por estado/prioridad y paginacion infinita.
- Detalle con linea de tiempo del kardex y galeria de evidencias.
- Dashboard con KPIs, tendencia, distribucion por estado y satisfaccion.
- Reportes por categoria, prioridad, departamento, equipos, solicitantes y
  tiempos de resolucion (graficas con `fl_chart`).
- Catalogo de equipos con filtro por departamento.
- Auditoria corporativa (solo `ADMIN_IT`): que se elimino/cambio, quien lo hizo,
  rol, datos principales y fecha/hora, con filtros por entidad, accion, rol,
  actor y rango de fechas.
- Perfil con cambio de contrasena y cierre de sesion.
- Notificaciones y actualizacion en tiempo real con Socket.io.
- Tema claro, interfaz en espanol y diseno responsive (movil, tablet, web).

## Arquitectura

Clean Architecture estricta por funcionalidad:

```
lib/
├── main.dart
├── app.dart
├── core/
│   ├── config/        AppConfig (URL de API, timeouts)
│   ├── models/        PagedResult, UploadFile
│   ├── network/       ApiClient (Dio), ApiException
│   ├── providers/     Providers base (cliente, storage, socket)
│   ├── router/        GoRouter, AppShell con navegacion inferior
│   ├── sockets/       SocketService
│   ├── storage/       TokenStorage (flutter_secure_storage)
│   ├── theme/         AppTheme
│   ├── utils/         Formatters, Validators
│   └── widgets/       Widgets compartidos (cards, estados, badges)
└── features/
    ├── auth/
    ├── audit/
    ├── assets/
    ├── tickets/
    ├── survey/
    └── reports/
        ├── domain/         Entidades y contratos de repositorio
        ├── data/           Modelos JSON, datasources y repositorios
        └── presentation/   Providers, paginas y widgets
```

Reglas de dependencia:

- `domain` no importa `data` ni `presentation`.
- `data` implementa los contratos de `domain`.
- `presentation` solo conoce `domain` (y providers de Riverpod).
- La subida de archivos usa `UploadFile` (`name` + `bytes`) en `domain`,
  de modo que el dominio no dependa de `XFile` ni de `dart:io`.

### Stack

| Area | Paquete |
| --- | --- |
| Estado | `flutter_riverpod` 3.x |
| Navegacion | `go_router` 16.x |
| HTTP | `dio` 5.x |
| Tiempo real | `socket_io_client` 3.x |
| Token seguro | `flutter_secure_storage` 9.x |
| Imagenes | `image_picker`, `cached_network_image` |
| Graficas | `fl_chart` 0.69.x |
| Formatos | `intl` |

Los modelos JSON se escriben a mano (sin `build_runner`).

## Requisitos

- Flutter 3.47 o superior (canal stable).
- Android SDK para compilar el APK.
- API `ApiGrupoMacsa` en ejecucion.

## Configuracion de la API

La URL se resuelve en `lib/core/config/app_config.dart`. El parametro
`--dart-define=API_URL` es **opcional**: si no se pasa, la app usa un respaldo
automatico segun la plataforma:

| Plataforma | URL por defecto |
| --- | --- |
| Web / Desktop | `http://localhost:3000` |
| Android (APK en la red local) | `http://192.168.1.185:3000` |

La misma URL alimenta `Dio`, Socket.io y las resoluciones de evidencias. Si el
servidor cambia de IP (DHCP), recompile pasando el define:

```powershell
flutter build apk --release --dart-define=API_URL=http://<IP_NUEVA>:3000
```

## Ejecucion

```powershell
cd C:\Users\mayte\Documents\ProyectoGrupoMacsa
flutter pub get
flutter run -d edge
flutter run -d chrome
flutter run -d <device-id>
```

## Auditoria

La pestana **Auditoria** solo aparece para `ADMIN_IT` y consume
`GET /api/auditoria`. Cada fila muestra entidad, registro, accion, actor, rol,
resumen de datos y fecha/hora. Los filtros disponibles son entidad, accion,
rol, id de usuario actor, texto libre, rango de fechas y solo eliminaciones.

Antes de probarla, aplicar en la API el script
`ApiGrupoMacsa\database\12_auditoria.sql` (o `npm run db:setup`) para crear la
tabla `dbo.AuditoriaAcciones`, sus indices y el trigger de inmutabilidad. El
propio login escribe el evento `INICIAR_SESION`, así que sin esa migración el
ingreso al sistema falla con `INTERNAL_ERROR`.

## Compilacion

```powershell
# Web (build\web) - usa localhost:3000 por defecto
flutter build web --release

# Android (build\app\outputs\flutter-apk\app-release.apk)
# usa 192.168.1.185:3000 por defecto
flutter build apk --release

# Solo si la IP del servidor cambio:
flutter build apk --release --dart-define=API_URL=http://<IP_NUEVA>:3000
```

## Calidad

```powershell
flutter analyze    # 0 issues
flutter test       # pruebas unitarias de formatters, validators, modelos
```

## Camara y galeria

`lib/core/services/photo_picker_service.dart` centraliza la captura:
`ImageSource.camera` y `ImageSource.gallery`, compresion `imageQuality: 80` y
`maxWidth: 1280`. En Web solo aparece "Seleccionar de galeria"; en Android e iOS
aparecen ambas opciones. Los permisos Android estan declarados en
`AndroidManifest.xml`. Si se genera el proyecto iOS, agregar en `Info.plist`
`NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription` y
`NSMicrophoneUsageDescription`.

Los selectores de estados, prioridades, categorias de equipo y roles vienen de
`GET /api/catalogos/tickets`; no hay listas fijas en la app.

## Usuarios demo

Las cuentas demo se crean con `npm run seed:users` en la API con contrasenas
**fijas** definidas en el `.env` de la API y guardadas solo como hash bcrypt:

| Usuario | Contrasena | Rol |
| --- | --- | --- |
| `admin` | `ADMIN_DEMO_PASSWORD` (ej. `Macsa2026!`) | Administrador |
| `tecnico1`, `tecnico2` | `TECNICO_DEMO_PASSWORD` (ej. `Tecnico2026!`) | Tecnico |
| `solicitante1`–`solicitante3` | `USUARIO_DEMO_PASSWORD` (ej. `Usuario2026!`) | Usuario |

El campo de login es **Usuario** (no correo). El administrador puede asignar o
cambiar la contrasena de cualquier tecnico/usuario en **Perfil → Usuarios →
Asignar o cambiar contrasena** (icono de llave). No existe pantalla para "ver"
contrasenas: en SQL Server solo existe `password_hash`. Cada cambio se registra
en Auditoria con hora de Honduras (UTC-6).

## Flujo de un ticket

1. El solicitante crea el ticket (`ABIERTO`) con asunto, descripcion,
   categoria, prioridad y evidencia opcional.
2. El administrador lo asigna a un tecnico (`ASIGNADO`).
3. El tecnico inicia la atencion (`EN_PROCESO`).
4. El tecnico lo marca como resuelto (`RESUELTO`).
5. El solicitante responde la encuesta (solucion, 1-5 estrellas, comentarios)
   y el ticket pasa a `CERRADO`.
6. Cada paso genera una entrada en el kardex visible en el detalle.

## APK

El APK compilado se copia a `..\ApiGrupoMacsa\apk\MacsaTickets-v1.0.0.apk`
para su distribucion en planta y se publica en `http://<servidor>:3000/apk/`.

> El build release usa la clave de debug de Flutter. Antes de una distribucion
> formal, configure un keystore propio (ver `DEPLOY.md`).

## Despliegue

Consulte `DEPLOY.md` para la puesta en marcha completa (base de datos, API,
servicio de Windows, red, web y APK).
