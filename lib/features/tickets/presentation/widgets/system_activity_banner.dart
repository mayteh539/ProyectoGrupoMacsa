import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/formatters.dart';
import '../providers/tickets_provider.dart';

/// Muestra la fecha y hora del ultimo movimiento del sistema y, si aplica,
/// la informacion correspondiente al departamento Administracion.
class SystemActivityBanner extends ConsumerWidget {
  const SystemActivityBanner({
    super.key,
    this.administracion = false,
    this.compact = false,
  });

  final bool administracion;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(systemActivityProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final primaryText = colorScheme.onSurface;
    final secondaryText = colorScheme.onSurfaceVariant;

    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (activity) {
        final ultimo = activity.ultimoTicket;
        final admin = activity.administracion;

        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(compact ? 12 : 14),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colorScheme.outlineVariant),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.update_rounded,
                size: compact ? 20 : 24,
                color: secondaryText,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ultima actualizacion del sistema',
                      style: textTheme.labelLarge?.copyWith(
                        color: primaryText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatFecha(activity.ultimaActualizacion),
                      style: textTheme.bodyMedium?.copyWith(
                        color: primaryText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (ultimo != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Ultimo reporte: ${ultimo.folio} · ${ultimo.asunto}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: secondaryText,
                        ),
                      ),
                    ],
                    if (administracion) ...[
                      const SizedBox(height: 8),
                      Divider(height: 1, color: colorScheme.outlineVariant),
                      const SizedBox(height: 8),
                      Text(
                        'Actualizacion de Administracion',
                        style: textTheme.labelLarge?.copyWith(
                          color: primaryText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        admin.ultimaActualizacion != null
                            ? formatFecha(admin.ultimaActualizacion)
                            : 'Sin reportes registrados',
                        style: textTheme.bodyMedium?.copyWith(
                          color: primaryText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (admin.ultimoTicket != null)
                        Text(
                          'Ultimo reporte: ${admin.ultimoTicket!.folio} · ${admin.ultimoTicket!.asunto}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: secondaryText,
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
