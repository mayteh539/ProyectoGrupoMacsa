import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../network/api_client.dart';

/// Imagen remota con carga robusta para evidencias de tickets.
///
/// - Siempre resuelve la URL contra la API actual, de modo que una foto ya
///   almacenada en el servidor no dependa de rutas temporales del dispositivo.
/// - Si la primera carga falla (red intermitente, servidor reiniciando), hace
///   un reintento automatico y luego deja un boton para reintentar a mano.
/// - Mantiene un tamano acotado para evitar desbordes en listas y dialogos.
class AppNetworkImage extends StatefulWidget {
  const AppNetworkImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.memCacheWidth,
    this.backgroundColor,
    this.foregroundColor,
    this.compactError = false,
    this.onTap,
  });

  /// Ruta o URL devuelta por la API. Puede ser absoluta o relativa.
  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;

  /// Ancho en pixeles usado por la cache en memoria. Reduce el consumo cuando
  /// la imagen se muestra como miniatura.
  final int? memCacheWidth;
  final Color? backgroundColor;
  final Color? foregroundColor;

  /// Version reducida del estado de error para miniaturas (108x108).
  final bool compactError;

  /// Accion al tocar la imagen cargada (por ejemplo, abrir visor).
  final VoidCallback? onTap;

  @override
  State<AppNetworkImage> createState() => _AppNetworkImageState();
}

class _AppNetworkImageState extends State<AppNetworkImage> {
  int _intento = 0;
  bool _reintentoProgramado = false;
  bool _mostrandoError = false;
  String? _detalleError;

  @override
  void didUpdateWidget(covariant AppNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _intento = 0;
      _reintentoProgramado = false;
      _mostrandoError = false;
      _detalleError = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ruta = widget.url.trim();
    if (ruta.isEmpty) {
      return _buildError(
        context,
        puedeReintentar: false,
        mensaje: 'El archivo de origen no está disponible.',
      );
    }

    final url = ApiClient.resolveMediaUrl(ruta);
    if (url.isEmpty) {
      return _buildError(
        context,
        puedeReintentar: false,
        mensaje: 'El archivo de origen no está disponible.',
      );
    }

    final image = CachedNetworkImage(
      key: ValueKey('$url#$_intento'),
      imageUrl: url,
      fit: widget.fit,
      width: widget.width,
      height: widget.height,
      memCacheWidth: widget.memCacheWidth,
      fadeInDuration: const Duration(milliseconds: 160),
      fadeOutDuration: const Duration(milliseconds: 120),
      placeholder: (_, _) {
        _mostrandoError = false;
        _detalleError = null;
        return _buildLoading(context);
      },
      errorWidget: (context, _, error) {
        _mostrandoError = true;
        _detalleError = _mensajeParaError(error);
        _programarReintento();
        return _buildError(
          context,
          puedeReintentar: true,
          mensaje: _detalleError,
        );
      },
      imageBuilder: widget.onTap == null
          ? null
          : (context, provider) => Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onTap,
                child: Ink.image(
                  image: provider,
                  fit: widget.fit,
                  width: widget.width,
                  height: widget.height,
                ),
              ),
            ),
    );

    return image;
  }

  String _mensajeParaError(Object error) {
    final raw = error.toString().toLowerCase();
    if (raw.contains('404') || raw.contains('not found')) {
      return 'El archivo de origen no está disponible.';
    }
    return 'No se pudo cargar la imagen.';
  }

  void _programarReintento() {
    if (_reintentoProgramado || _intento > 0) return;
    _reintentoProgramado = true;
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      _reintentoProgramado = false;
      if (!_mostrandoError) return;
      _reintentar();
    });
  }

  Future<void> _reintentar() async {
    final ruta = widget.url.trim();
    if (ruta.isNotEmpty) {
      final resolved = ApiClient.resolveMediaUrl(ruta);
      if (resolved.isNotEmpty) {
        await CachedNetworkImage.evictFromCache(resolved);
      }
    }
    if (!mounted) return;
    setState(() {
      _mostrandoError = false;
      _detalleError = null;
      _intento++;
    });
  }

  Widget _buildLoading(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Container(
      width: widget.width,
      height: widget.height,
      color: widget.backgroundColor,
      alignment: Alignment.center,
      child: SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2, color: color),
      ),
    );
  }

  Widget _buildError(
    BuildContext context, {
    required bool puedeReintentar,
    String? mensaje,
  }) {
    final theme = Theme.of(context);
    final color = widget.foregroundColor ?? theme.colorScheme.onSurfaceVariant;
    final texto = mensaje ?? 'No se pudo cargar la imagen.';

    final content = Container(
      width: widget.width,
      height: widget.height,
      color:
          widget.backgroundColor ?? theme.colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.broken_image_outlined,
            color: color,
            size: widget.compactError ? 24 : 32,
          ),
          if (!widget.compactError) ...[
            const SizedBox(height: 6),
            Text(
              texto,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: color),
            ),
          ],
          if (puedeReintentar) ...[
            SizedBox(height: widget.compactError ? 2 : 6),
            if (widget.compactError)
              Icon(Icons.refresh_rounded, color: color, size: 18)
            else
              TextButton.icon(
                onPressed: _reintentar,
                style: TextButton.styleFrom(foregroundColor: color),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reintentar'),
              ),
          ] else if (widget.compactError) ...[
            const SizedBox(height: 2),
            Text(
              'No disponible',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(color: color),
            ),
          ],
        ],
      ),
    );

    // En miniatura, el toque en cualquier parte reintenta (o informa). El
    // boton de recarga ya no queda atrapado bajo el InkWell padre.
    if (widget.compactError && puedeReintentar) {
      return Tooltip(
        message: 'Reintentar carga',
        child: Material(
          color: Colors.transparent,
          child: InkWell(onTap: _reintentar, child: content),
        ),
      );
    }
    return content;
  }
}
