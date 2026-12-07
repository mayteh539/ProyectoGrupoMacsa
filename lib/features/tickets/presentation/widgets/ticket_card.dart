import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../domain/entities/ticket.dart';

class TicketCard extends StatelessWidget {
  const TicketCard({
    super.key,
    required this.ticket,
    required this.onTap,
    this.showSolicitante = true,
  });

  final Ticket ticket;
  final VoidCallback onTap;
  final bool showSolicitante;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compacto = constraints.maxWidth < 600;

        final detalles = <Widget>[
          _DetalleFila(
            icon: Icons.terminal,
            etiqueta: 'Terminal',
            valor: ticket.nombreEquipo,
          ),
          _DetalleFila(
            icon: Icons.category_outlined,
            etiqueta: 'Categoría/Canal',
            valor: ticket.nombreCategoria,
          ),
          _DetalleFila(
            icon: Icons.build_outlined,
            etiqueta: 'Asignado a',
            valor: ticket.tecnico ?? 'Sin asignar',
          ),
          if (showSolicitante)
            _DetalleFila(
              icon: Icons.person_outline_rounded,
              etiqueta: 'Solicitante',
              valor: ticket.solicitante,
            ),
        ];

        final encuestaBadge = ticket.pendienteEncuesta
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9A825).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Encuesta pendiente',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF8D6E00),
                  ),
                ),
              )
            : null;

        final fecha = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.schedule_rounded,
              size: 14,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                formatFecha(ticket.fechaCreacion),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        );

        final accesoDetalle = IgnorePointer(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Ver detalle',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: colorScheme.primary,
              ),
            ],
          ),
        );

        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.all(compacto ? 16 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          ticket.folio,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                      if (ticket.totalAdjuntos > 0) ...[
                        const SizedBox(width: 8),
                        Icon(
                          Icons.attach_file_rounded,
                          size: 14,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${ticket.totalAdjuntos}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      PriorityBadge(ticket.prioridad),
                      StatusBadge(ticket.estado, compact: compacto),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    ticket.asunto,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (encuestaBadge != null) ...[
                    const SizedBox(height: 10),
                    encuestaBadge,
                  ],
                  SizedBox(height: compacto ? 16 : 18),
                  if (compacto)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < detalles.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          detalles[i],
                        ],
                      ],
                    )
                  else
                    Wrap(
                      spacing: 20,
                      runSpacing: 12,
                      children: [
                        for (final detalle in detalles)
                          SizedBox(width: 240, child: detalle),
                      ],
                    ),
                  const SizedBox(height: 16),
                  Divider(height: 1, color: colorScheme.outlineVariant),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Flexible(child: fecha),
                      const SizedBox(width: 12),
                      accesoDetalle,
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Fila de datos de la tarjeta: etiqueta sobria y valor legible.
class _DetalleFila extends StatelessWidget {
  const _DetalleFila({
    required this.icon,
    required this.etiqueta,
    required this.valor,
  });

  final IconData icon;
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: colorScheme.primary),
        const SizedBox(width: 6),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$etiqueta: ',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                TextSpan(
                  text: valor,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
