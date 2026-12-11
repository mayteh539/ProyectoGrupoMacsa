import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/catalogs_provider.dart';
import '../theme/app_theme.dart';

/// Etiqueta legible para codigos de catalogo, sin listas fijas.
String catalogLabel(String value) => value
    .replaceAll('_', ' ')
    .toLowerCase()
    .split(' ')
    .where((word) => word.isNotEmpty)
    .map((word) => word[0].toUpperCase() + word.substring(1))
    .join(' ');

Color? catalogColor(String? hex) {
  if (hex == null || hex.isEmpty) return null;
  final value = hex.replaceAll('#', '');
  if (value.length != 6 && value.length != 8) return null;
  return Color(int.parse(value.length == 6 ? 'FF$value' : value, radix: 16));
}

class StatusBadge extends ConsumerWidget {
  const StatusBadge(this.estado, {super.key, this.compact = false});

  final String estado;
  final bool compact;

  /// Se mantiene para textos fuera de widgets (exportadores, notificaciones).
  static String labelFor(String estado) => catalogLabel(estado);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(ticketCatalogProvider).value;
    // "Resuelto" usa un morado suave y fijo para que el solicitante reconozca
    // el aviso de confirmacion sin depender del catalogo del backend.
    final resuelto = estado.toUpperCase() == 'RESUELTO';
    final color = resuelto
        ? AppTheme.resolved
        : (catalogColor(catalog?.colorForEstado(estado)) ?? AppTheme.primary);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: resuelto ? AppTheme.resolvedSoft : color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: resuelto
              ? AppTheme.resolvedBorder
              : color.withValues(alpha: 0.28),
        ),
      ),
      child: Text(
        catalog?.labelForEstado(estado) ?? labelFor(estado),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: compact ? 11 : 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class PriorityBadge extends ConsumerWidget {
  const PriorityBadge(this.prioridad, {super.key});

  final String prioridad;

  static String labelFor(String prioridad) => catalogLabel(prioridad);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(ticketCatalogProvider).value;
    final palette = AppTheme.priorityColors(prioridad);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.flag_outlined, size: 13, color: palette.foreground),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              catalog?.labelForPrioridad(prioridad) ?? labelFor(prioridad),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.foreground,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
