import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../providers/notifications_provider.dart';

/// Campana con contador de avisos sin leer y lista de notificaciones recientes.
class NotificationsBell extends ConsumerWidget {
  const NotificationsBell({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final noLeidas = ref.watch(notificationsProvider).value?.noLeidas ?? 0;

    return Padding(
      padding: EdgeInsets.only(right: compact ? 8 : 12, left: 4),
      child: AppHeaderActionButton(
        tooltip: 'Notificaciones',
        compact: compact,
        onPressed: () => _showSheet(context),
        icon: Badge(
          isLabelVisible: noLeidas > 0,
          backgroundColor: AppTheme.accentTeal,
          textColor: Colors.white,
          label: Text(noLeidas > 99 ? '99+' : '$noLeidas'),
          child: Icon(
            Icons.notifications_none_rounded,
            size: compact ? 20 : 21,
          ),
        ),
      ),
    );
  }

  void _showSheet(BuildContext appContext) {
    showModalBottomSheet<void>(
      context: appContext,
      isScrollControlled: true,
      backgroundColor: Theme.of(appContext).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        builder: (_, scrollController) => Consumer(
          builder: (sheetContext, ref, _) {
            final async = ref.watch(notificationsProvider);
            final noLeidas = async.value?.noLeidas ?? 0;
            final colorScheme = Theme.of(sheetContext).colorScheme;
            final textTheme = Theme.of(sheetContext).textTheme;

            return Column(
              children: [
                Center(
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 10),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Notificaciones',
                              style: textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              noLeidas == 1
                                  ? '1 aviso sin leer'
                                  : '$noLeidas avisos sin leer',
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (noLeidas > 0)
                        TextButton.icon(
                          onPressed: () => ref
                              .read(notificationsProvider.notifier)
                              .markAllAsRead(),
                          icon: const Icon(Icons.done_all_rounded, size: 18),
                          label: const Text('Marcar todas'),
                        ),
                      IconButton(
                        tooltip: 'Actualizar',
                        onPressed: () =>
                            ref.read(notificationsProvider.notifier).refresh(),
                        icon: const Icon(Icons.refresh_rounded),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: async.when(
                    loading: () => const AppLoadingView(
                      message: 'Cargando notificaciones...',
                    ),
                    error: (error, _) => AppErrorView(
                      message: error.toString(),
                      onRetry: () =>
                          ref.read(notificationsProvider.notifier).refresh(),
                    ),
                    data: (data) {
                      if (data.items.isEmpty) {
                        return const EmptyState(
                          title: 'Sin notificaciones',
                          message: 'Aqui veras los avisos de nuevos reportes y cambios de estado.',
                          icon: Icons.notifications_off_outlined,
                        );
                      }
                      return ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                        itemCount: data.items.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final item = data.items[index];
                          final resuelto = item.tipo.toUpperCase().contains(
                            'RESUELTO',
                          );
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            leading: CircleAvatar(
                              backgroundColor: resuelto
                                  ? AppTheme.resolvedSoft
                                  : item.leida
                                  ? colorScheme.surfaceContainerHighest
                                  : colorScheme.primaryContainer,
                              child: Icon(
                                resuelto
                                    ? Icons.mark_email_read_outlined
                                    : item.esTicketCreado
                                    ? Icons.add_circle_outline_rounded
                                    : Icons.change_circle_outlined,
                                color: resuelto
                                    ? AppTheme.resolved
                                    : item.leida
                                    ? colorScheme.onSurfaceVariant
                                    : colorScheme.onPrimaryContainer,
                              ),
                            ),
                            title: Text(
                              item.titulo,
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: item.leida
                                    ? FontWeight.w500
                                    : FontWeight.w800,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.mensaje,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${item.tipoLabel} · ${formatFecha(item.fechaCreacion)}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.labelSmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            trailing: item.leida
                                ? const Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: 18,
                                  )
                                : Icon(
                                    Icons.circle,
                                    size: 10,
                                    color: colorScheme.primary,
                                  ),
                            onTap: () async {
                              if (!item.leida) {
                                await ref
                                    .read(notificationsProvider.notifier)
                                    .markAsRead(item.idNotificacion);
                              }
                              if (!sheetContext.mounted ||
                                  !appContext.mounted) {
                                return;
                              }
                              final idTicket = item.idTicket;
                              if (idTicket == null) return;
                              Navigator.of(sheetContext).pop();
                              final folio = item.codigoTicket;
                              final query = folio == null || folio.isEmpty
                                  ? ''
                                  : '?folio=${Uri.encodeComponent(folio)}';
                              appContext.push('/tickets/$idTicket$query');
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
