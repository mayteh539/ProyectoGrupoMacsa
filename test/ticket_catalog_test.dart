import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/models/ticket_catalog.dart';
import 'package:macsa_tickets_app/core/services/photo_picker_service.dart';
import 'package:macsa_tickets_app/core/widgets/status_badge.dart';

TicketCatalog _catalog() => TicketCatalog.fromJson({
  'estados': [
    {'clave': 'ABIERTO', 'etiqueta': 'Abierto', 'color': '#1B4965', 'orden': 1},
    {'clave': 'CERRADO', 'etiqueta': 'Cerrado', 'color': '#54697A', 'orden': 2},
    {'clave': 'OCULTO', 'etiqueta': 'Oculto', 'activo': false, 'orden': 3},
  ],
  'prioridades': [
    {
      'clave': 'BAJA',
      'etiqueta': 'Baja',
      'color': '#6B7B88',
      'orden': 1,
      'es_predeterminada': false,
    },
    {
      'clave': 'MEDIA',
      'etiqueta': 'Media',
      'color': '#1B4965',
      'orden': 2,
      'es_predeterminada': true,
    },
  ],
  'categoriasEquipo': [
    {'id': 1, 'nombre': 'PC', 'orden': 1},
  ],
  'estadosOperativos': [
    {'clave': 'OPERATIVO', 'etiqueta': 'Operativo', 'orden': 1},
  ],
  'roles': [
    {'id': 1, 'clave': 'ADMIN_IT', 'etiqueta': 'Administrador de IT'},
  ],
});

void main() {
  group('TicketCatalog', () {
    final catalog = _catalog();

    test('mapea catalogos, etiquetas y color desde la API', () {
      expect(catalog.activeEstados.map((item) => item.clave), [
        'ABIERTO',
        'CERRADO',
      ]);
      expect(catalog.labelForEstado('ABIERTO'), 'Abierto');
      expect(catalog.colorForPrioridad('MEDIA'), '#1B4965');
      expect(catalog.activeCategoriasEquipo.single.nombre, 'PC');
      expect(catalog.clavePrioridadPredeterminada, 'MEDIA');
    });

    test('no conoce listas fijas de estados ni prioridades', () {
      expect(catalog.labelForEstado('NUEVO_ESTADO'), 'NUEVO_ESTADO');
      expect(StatusBadge.labelFor('EN_REVISION'), 'En Revision');
      expect(PriorityBadge.labelFor('CRITICA'), 'Critica');
    });
  });

  group('PhotoPickerService', () {
    test('usa compresion corporativa centralizada', () {
      expect(PhotoPickerService.imageQuality, 80);
      expect(PhotoPickerService.maxWidth, 1280);
    });

    test('la camara esta disponible tambien en Web y conserva la galeria', () {
      expect(PhotoPickerService.supportsCamera, isTrue);
    });

    test('mensajes de error no exponen excepciones tecnicas', () {
      expect(
        PhotoPickerService.errorMessage(
          Exception('Permission denied'),
          PhotoSource.camera,
        ),
        contains('Permiso de camara'),
      );
      expect(
        PhotoPickerService.errorMessage(
          Exception('unknown'),
          PhotoSource.gallery,
        ),
        'No se pudo cargar la imagen. Intenta nuevamente.',
      );
    });

    test('los fallos de camara ofrecen la galeria como alternativa', () {
      for (final failure in [
        PhotoFailure.permissionDenied,
        PhotoFailure.cameraUnavailable,
        PhotoFailure.failed,
      ]) {
        expect(
          PhotoPickerException.messageFor(failure, PhotoSource.camera),
          contains('galeria'),
        );
      }
    });

    test('el resultado de captura distingue cancelacion y fallo', () {
      expect(const PhotoCaptureResult.cancelled().isCancelled, isTrue);

      const failed = PhotoCaptureResult.failed(PhotoFailure.cameraUnavailable);
      expect(failed.file, isNull);
      expect(failed.failure, PhotoFailure.cameraUnavailable);
      expect(failed.isCancelled, isFalse);

      const fallback = PhotoCaptureResult.galleryFallback(
        PhotoFailure.permissionDenied,
      );
      expect(fallback.galleryRequested, isTrue);
      expect(fallback.isCancelled, isFalse);
    });
  });
}
