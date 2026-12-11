import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:universal_html/html.dart' as html;

import '../models/upload_file.dart';
import '../theme/app_theme.dart';

/// Captura una foto con la camara del navegador (Web/PC).
///
/// Usa `getUserMedia` con vista previa en vivo. Si la persona cancela o el
/// navegador no tiene camara/permiso, devuelve `null` y la pantalla conserva
/// "Seleccionar de galeria" como alternativa.
class WebCameraCapture {
  WebCameraCapture._();

  static bool get isSupported => true;

  static Future<UploadFile?> takePhoto(BuildContext context) {
    return showDialog<UploadFile>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _WebCameraDialog(),
    );
  }
}

class _WebCameraDialog extends StatefulWidget {
  const _WebCameraDialog();

  @override
  State<_WebCameraDialog> createState() => _WebCameraDialogState();
}

class _WebCameraDialogState extends State<_WebCameraDialog> {
  late final String _viewType;
  html.VideoElement? _video;
  html.MediaStream? _stream;
  bool _lista = false;
  bool _capturando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _viewType = 'macsa-camara-${DateTime.now().microsecondsSinceEpoch}';
    final video = html.VideoElement()
      ..autoplay = true
      ..muted = true
      ..setAttribute('playsinline', 'true');
    video.style
      ..width = '100%'
      ..height = '100%'
      ..backgroundColor = '#000000'
      ..setProperty('object-fit', 'cover');
    _video = video;
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (_) => video);
    _iniciar();
  }

  Future<void> _iniciar() async {
    try {
      final mediaDevices = html.window.navigator.mediaDevices;
      if (mediaDevices == null) {
        throw StateError('sin mediaDevices');
      }

      final stream = await mediaDevices.getUserMedia({
        'video': {
          'facingMode': {'ideal': 'environment'},
          'width': {'ideal': 1280},
          'height': {'ideal': 960},
        },
        'audio': false,
      });

      if (!mounted) {
        stream.getTracks().forEach((track) => track.stop());
        return;
      }

      _stream = stream;
      _video?.srcObject = stream;
      await _video?.play();
      if (mounted) setState(() => _lista = true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _mensajeError(error));
    }
  }

  Future<void> _capturar() async {
    final video = _video;
    if (video == null || !_lista || _capturando) return;

    setState(() => _capturando = true);
    try {
      final ancho = video.videoWidth;
      final alto = video.videoHeight;
      if (ancho == 0 || alto == 0) {
        throw StateError('vista previa sin imagen');
      }

      final canvas = html.CanvasElement(width: ancho, height: alto);
      canvas.context2D.drawImage(video, 0, 0);
      final dataUrl = canvas.toDataUrl('image/jpeg', 0.88);
      final coma = dataUrl.indexOf(',');
      final bytes = Uint8List.fromList(
        base64Decode(dataUrl.substring(coma + 1)),
      );

      if (!mounted) return;
      Navigator.of(context).pop(
        UploadFile(
          name: 'camara-${DateTime.now().millisecondsSinceEpoch}.jpg',
          bytes: bytes,
          mimeType: 'image/jpeg',
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _capturando = false;
        _error = 'No se pudo capturar la foto. Intenta de nuevo o usa Seleccionar de galeria.';
      });
    }
  }

  String _mensajeError(Object error) {
    final detalle = error.toString().toLowerCase();
    if (detalle.contains('notallowed') ||
        detalle.contains('permission') ||
        detalle.contains('denied')) {
      return 'Permiso de camara denegado. Habilitalo en el navegador o usa Seleccionar de galeria.';
    }
    if (detalle.contains('notfound') ||
        detalle.contains('overconstrained') ||
        detalle.contains('sin mediadevices')) {
      return 'No se encontro una camara disponible. Usa Seleccionar de galeria.';
    }
    if (detalle.contains('notreadable')) {
      return 'La camara esta en uso por otra aplicacion. Cierrala e intenta de nuevo.';
    }
    return 'No se pudo abrir la camara. Usa Seleccionar de galeria.';
  }

  void _detenerCamara() {
    _stream?.getTracks().forEach((track) => track.stop());
    _stream = null;
    _video?.srcObject = null;
  }

  @override
  void dispose() {
    _detenerCamara();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final tieneError = _error != null;

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.photo_camera_outlined,
                    color: AppTheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tomar foto',
                      style: tema.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: ColoredBox(
                    color: const Color(0xFF0F172A),
                    child: tieneError
                        ? _PanelError(mensaje: _error!)
                        : _lista
                        ? HtmlElementView(viewType: _viewType)
                        : const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                tieneError
                    ? 'La galeria sigue disponible como alternativa.'
                    : 'Enfoca el equipo o el error y captura la foto.',
                textAlign: TextAlign.center,
                style: tema.textTheme.bodySmall?.copyWith(
                  color: AppTheme.inkMuted,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(tieneError ? 'Cerrar' : 'Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: !_lista || _capturando ? null : _capturar,
                      icon: _capturando
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.camera_alt_rounded, size: 18),
                      label: Text(_capturando ? 'Capturando...' : 'Capturar'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PanelError extends StatelessWidget {
  const _PanelError({required this.mensaje});

  final String mensaje;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.videocam_off_outlined,
              color: Colors.white70,
              size: 36,
            ),
            const SizedBox(height: 10),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
