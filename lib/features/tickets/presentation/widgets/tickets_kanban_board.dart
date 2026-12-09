import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../domain/entities/ticket.dart';
import '../providers/tickets_provider.dart';

/// Columnas del tablero Kanban. Agrupan todos los estados que maneja la API
/// para que ningun ticket quede fuera de la vista.
enum _KanbanColumn {
  pendiente('Pendiente', Icons.inbox_rounded, AppTheme.primary, {
    'ABIERTO',
    'ASIGNADO',
  }),
  enProceso('En proceso', Icons.autorenew_rounded, AppTheme.accentTeal, {
    'EN_PROCESO',
  }),
  resuelto('Resuelto', Icons.task_alt_rounded, AppTheme.accentBlue, {
    'RESUELTO',
    'CERRADO',
  }),
  cancelado('Cancelado', Icons.cancel_outlined, AppTheme.secondary, {
    'CANCELADO',
  });

  const _KanbanColumn(this.label, this.icon, this.color, this.estados);

  final String label;
  final IconData icon;
  final Color color;
  final Set<String> estados;

  bool contiene(String estado) => estados.contains(estado);
}

/// Tablero de tickets por estado, con columnas de ancho flexible en Web y
/// desplazamiento horizontal en pantallas angostas de Android/iOS.
///
/// No usa anchos fijos fuera de la columna: cada tarjeta ajusta su contenido
/// con `Expanded`, `Flexible` y saltos de linea para evitar desbordes.
class TicketsKanbanBoard extends StatefulWidget {
  const TicketsKanbanBoard({
    super.key,
    required this.items,
    required this.filter,
    required this.onOpen,
    required this.hasMore,
    required this.total,
    required this.onLoadMore,
    required this.onRefresh,
  });

  final List<Ticket> items;
  final TicketBoardFilter filter;
  final ValueChanged<Ticket> onOpen;
  final bool hasMore;
  final int total;
  final Future<void> Function() onLoadMore;
  final Future<void> Function() onRefresh;

  @override
  State<TicketsKanbanBoard> createState() => _TicketsKanbanBoardState();
}

class _TicketsKanbanBoardState extends State<TicketsKanbanBoard> {
  final _horizontalController = ScrollController();
  bool _cargandoMas = false;

  @override
  void dispose() {
    _horizontalController.dispose();
    super.dispose();
  }

  List<_KanbanColumn> get _columnasVisibles => switch (widget.filter) {
    TicketBoardFilter.todos => _KanbanColumn.values,
    TicketBoardFilter.pendiente => const [_KanbanColumn.pendiente],
    TicketBoardFilter.enProceso => const [_KanbanColumn.enProceso],
    TicketBoardFilter.resuelto => const [_KanbanColumn.resuelto],
    TicketBoardFilter.cancelado => const [_KanbanColumn.cancelado],
    TicketBoardFilter.terminados => const [
      _KanbanColumn.resuelto,
      _KanbanColumn.cancelado,
    ],
  };

  Map<_KanbanColumn, List<Ticket>> _agrupar() {
    final grupos = <_KanbanColumn, List<Ticket>>{
      for (final columna in _KanbanColumn.values) columna: <Ticket>[],
    };
    for (final ticket in widget.items) {
      final columna = _KanbanColumn.values.firstWhere(
        (item) => item.contiene(ticket.estado),
        orElse: () => _KanbanColumn.pendiente,
      );
      grupos[columna]!.add(ticket);
    }
    return grupos;
  }

  Future<void> _cargarMas() async {
    if (_cargandoMas || !widget.hasMore) return;
    setState(() => _cargandoMas = true);
    try {
      await widget.onLoadMore();
    } catch (_) {
      // Si falla la red, la lista ya cargada permanece visible y el usuario
      // puede reintentar con el boton "Cargar más".
    } finally {
      if (mounted) setState(() => _cargandoMas = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final grupos = _agrupar();
    final columnasVisibles = _columnasVisibles;

    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final ancho = constraints.maxWidth;
          final distribuir = ancho >= 1000 && columnasVisibles.length >= 4;
          final anchoColumna = ancho < 600
              ? (ancho - 32).clamp(260.0, 380.0)
              : 340.0;

          final columnas = <Widget>[
            for (var i = 0; i < columnasVisibles.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              if (distribuir)
                Expanded(
                  child: _KanbanColumnView(
                    columna: columnasVisibles[i],
                    tickets: grupos[columnasVisibles[i]]!,
                    onOpen: widget.onOpen,
                    onLoadMore: _cargarMas,
                    onRefresh: widget.onRefresh,
                  ),
                )
              else
                SizedBox(
                  width: anchoColumna,
                  child: _KanbanColumnView(
                    columna: columnasVisibles[i],
                    tickets: grupos[columnasVisibles[i]]!,
                    onOpen: widget.onOpen,
                    onLoadMore: _cargarMas,
                    onRefresh: widget.onRefresh,
                  ),
                ),
            ],
          ];

          final fila = Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: columnas,
          );

          return Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: distribuir
                      ? fila
                      : Scrollbar(
                          controller: _horizontalController,
                          scrollbarOrientation: ScrollbarOrientation.bottom,
                          child: SingleChildScrollView(
                            controller: _horizontalController,
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.only(bottom: 8),
                            child: fila,
                          ),
                        ),
                ),
              ),
              _KanbanFooter(
                total: widget.total,
                hasMore: widget.hasMore,
                cargando: _cargandoMas,
                onLoadMore: _cargarMas,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _KanbanColumnView extends StatelessWidget {
  const _KanbanColumnView({
    required this.columna,
    required this.tickets,
    required this.onOpen,
    required this.onLoadMore,
    required this.onRefresh,
  });

  final _KanbanColumn columna;
  final List<Ticket> tickets;
  final ValueChanged<Ticket> onOpen;
  final Future<void> Function() onLoadMore;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.scaffoldBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 9),
            child: Row(
              children: [
                Icon(columna.icon, size: 16, color: columna.color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    columna.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: columna.color.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${tickets.length}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: columna.color,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppTheme.border),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollUpdateNotification &&
                    notification.metrics.extentAfter < 220) {
                  unawaited(onLoadMore());
                }
                return false;
              },
              child: RefreshIndicator(
                onRefresh: onRefresh,
                child: tickets.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(8),
                        children: const [
                          SizedBox(height: 24),
                          _KanbanEmptyColumn(),
                        ],
                      )
                    : ListView.separated(
                        key: PageStorageKey('kanban-${columna.name}'),
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
                        itemCount: tickets.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final ticket = tickets[index];
                          return _KanbanCard(ticket: ticket, onOpen: onOpen);
                        },
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KanbanEmptyColumn extends StatelessWidget {
  const _KanbanEmptyColumn();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'Sin tickets',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11.5, color: AppTheme.secondary),
        ),
      ),
    );
  }
}

class _KanbanCard extends StatelessWidget {
  const _KanbanCard({required this.ticket, required this.onOpen});

  final Ticket ticket;
  final ValueChanged<Ticket> onOpen;

  @override
  Widget build(BuildContext context) {
    final sinAsignar = ticket.idTecnicoAsignado == null && !ticket.estaCerrado;

    return Material(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => onOpen(ticket),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [_FolioChip(folio: ticket.folio)],
              ),
              if (sinAsignar) ...[
                const SizedBox(height: 8),
                const _AlertaAsignacion(),
              ],
              const SizedBox(height: 8),
              Text(
                ticket.asunto,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.ink,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 9),
              _KanbanMeta(
                icon: Icons.person_outline_rounded,
                label: 'Solicitante',
                value: ticket.solicitante,
              ),
              const SizedBox(height: 4),
              _KanbanMeta(
                icon: Icons.support_agent_rounded,
                label: 'Asignado',
                value: ticket.tecnico ?? 'Sin asignar',
                valueColor: sinAsignar ? AppTheme.danger : AppTheme.ink,
              ),
              const SizedBox(height: 4),
              _KanbanMeta(
                icon: Icons.event_outlined,
                label: 'Fecha',
                value: formatFecha(ticket.fechaCreacion),
              ),
              const SizedBox(height: 10),
              _PrioridadChip(prioridad: ticket.prioridad),
            ],
          ),
        ),
      ),
    );
  }
}

class _FolioChip extends StatelessWidget {
  const _FolioChip({required this.folio});

  final String folio;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.confirmation_number_outlined,
            size: 13,
            color: AppTheme.primary,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              folio,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppTheme.primary,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrioridadChip extends StatelessWidget {
  const _PrioridadChip({required this.prioridad});

  final String prioridad;

  @override
  Widget build(BuildContext context) {
    final (fondo, borde, texto) = switch (prioridad) {
      'BAJA' => (
        AppTheme.priorityLowSoft,
        AppTheme.priorityLowBorder,
        AppTheme.priorityLow,
      ),
      'MEDIA' => (
        AppTheme.priorityMediumSoft,
        AppTheme.priorityMediumBorder,
        AppTheme.priorityMedium,
      ),
      'ALTA' => (
        AppTheme.priorityHighSoft,
        AppTheme.priorityHighBorder,
        AppTheme.priorityHigh,
      ),
      'CRITICA' => (
        AppTheme.dangerSoft,
        AppTheme.dangerBorder,
        AppTheme.danger,
      ),
      _ => (AppTheme.surfaceSubtle, AppTheme.border, AppTheme.secondary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borde),
      ),
      child: Text(
        'Prioridad: ${_prioridadLabel(prioridad)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: texto,
        ),
      ),
    );
  }
}

class _AlertaAsignacion extends StatelessWidget {
  const _AlertaAsignacion();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.dangerSoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.dangerBorder),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.priority_high_rounded, size: 14, color: AppTheme.danger),
          SizedBox(width: 4),
          Flexible(
            child: Text(
              'Requiere asignación de técnico',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.danger,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KanbanMeta extends StatelessWidget {
  const _KanbanMeta({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final color = valueColor ?? AppTheme.ink;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 14, color: AppTheme.secondary),
        ),
        const SizedBox(width: 5),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.secondary,
                  ),
                ),
                TextSpan(
                  text: value,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: color,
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

class _KanbanFooter extends StatelessWidget {
  const _KanbanFooter({
    required this.total,
    required this.hasMore,
    required this.cargando,
    required this.onLoadMore,
  });

  final int total;
  final bool hasMore;
  final bool cargando;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$total ticket(s) en el tablero',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, color: AppTheme.secondary),
            ),
          ),
          if (hasMore)
            cargando
                ? const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : TextButton.icon(
                    onPressed: onLoadMore,
                    icon: const Icon(Icons.expand_more_rounded, size: 18),
                    label: const Text('Cargar más'),
                  ),
        ],
      ),
    );
  }
}

String _prioridadLabel(String prioridad) {
  return switch (prioridad) {
    'BAJA' => 'Baja',
    'MEDIA' => 'Media',
    'ALTA' => 'Alta',
    'CRITICA' => 'Crítica',
    _ => PriorityBadge.labelFor(prioridad),
  };
}
