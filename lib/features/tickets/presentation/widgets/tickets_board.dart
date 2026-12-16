import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../domain/entities/ticket.dart';
import '../providers/tickets_provider.dart';

/// Listado de tickets dentro de un contenedor general limpio.
///
/// - "Todos": muestra todos los tickets en un unico cuadro ordenado.
/// - Filtros especificos: muestra solo los tickets del filtro seleccionado.
/// - En pantallas anchas las tarjetas se alinean como filas de tabla; en
///   pantallas angostas se apilan conservando toda la informacion.
class TicketsBoard extends StatefulWidget {
  const TicketsBoard({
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
  State<TicketsBoard> createState() => _TicketsBoardState();
}

class _TicketsBoardState extends State<TicketsBoard> {
  bool _cargandoMas = false;

  Future<void> _cargarMas() async {
    if (_cargandoMas || !widget.hasMore) return;
    setState(() => _cargandoMas = true);
    try {
      await widget.onLoadMore();
    } catch (_) {
      // Si falla la red, la lista ya cargada permanece visible.
    } finally {
      if (mounted) setState(() => _cargandoMas = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // El proveedor ya aplica filtro y orden; se repite aqui para que el tablero
    // tambien sea consistente si se usa de forma aislada (pruebas o reuso).
    final ticketsVisibles = ordenarTicketsPorLlegada(
      widget.items.where(widget.filter.matches),
    );
    // En "Todos" se separan los estados por bloques para que cientos de
    // registros no queden mezclados; los filtros concretos ya tienen un grupo.
    final mostrarGrupos =
        widget.filter == TicketBoardFilter.todos && ticketsVisibles.length > 1;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: Column(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.scaffoldBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification is ScrollUpdateNotification &&
                        notification.metrics.extentAfter < 260) {
                      unawaited(_cargarMas());
                    }
                    return false;
                  },
                  child: RefreshIndicator(
                    onRefresh: widget.onRefresh,
                    child: ticketsVisibles.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [
                              SizedBox(height: 48),
                              _EmptyBoard(),
                            ],
                          )
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              final columnas = constraints.maxWidth >= 860;
                              return SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  12,
                                  12,
                                  14,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (columnas) ...[
                                      _TableHeader(),
                                      const SizedBox(height: 8),
                                    ],
                                    ..._construirFilas(
                                      ticketsVisibles,
                                      columnas: columnas,
                                      mostrarGrupos: mostrarGrupos,
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ),
              ),
            ),
            _BoardFooter(
              total: widget.total,
              hasMore: widget.hasMore,
              cargando: _cargandoMas,
              onLoadMore: _cargarMas,
            ),
          ],
        ),
      ),
    );
  }

  /// Construye las filas respetando el orden y, opcionalmente, separando los
  /// estados en bloques con su propio encabezado.
  List<Widget> _construirFilas(
    List<Ticket> tickets, {
    required bool columnas,
    required bool mostrarGrupos,
  }) {
    final filas = <Widget>[];
    var hayFilas = false;

    void agregarTicket(Ticket ticket) {
      if (hayFilas) filas.add(const SizedBox(height: 10));
      filas.add(
        _TicketRow(ticket: ticket, columnas: columnas, onOpen: widget.onOpen),
      );
      hayFilas = true;
    }

    if (!mostrarGrupos) {
      for (final ticket in tickets) {
        agregarTicket(ticket);
      }
      return filas;
    }

    for (final (grupo, items) in _agruparPorEstado(tickets)) {
      if (hayFilas) filas.add(const SizedBox(height: 14));
      filas.add(_GrupoTitulo(grupo: grupo, total: items.length));
      hayFilas = true;
      for (final ticket in items) {
        agregarTicket(ticket);
      }
    }
    return filas;
  }

  List<(int, List<Ticket>)> _agruparPorEstado(List<Ticket> tickets) {
    final grupos = <int, List<Ticket>>{};
    for (final ticket in tickets) {
      grupos
          .putIfAbsent(grupoEstadoTicket(ticket.estado), () => <Ticket>[])
          .add(ticket);
    }
    final claves = grupos.keys.toList()..sort();
    return [for (final clave in claves) (clave, grupos[clave]!)];
  }
}

/// Encabezado de bloque de estado para la vista "Todos".
class _GrupoTitulo extends StatelessWidget {
  const _GrupoTitulo({required this.grupo, required this.total});

  final int grupo;
  final int total;

  @override
  Widget build(BuildContext context) {
    final label = switch (grupo) {
      0 => 'PENDIENTES',
      1 => 'EN PROCESO',
      2 => 'RESUELTOS',
      3 => 'CANCELADOS',
      _ => 'OTROS',
    };
    final color = switch (grupo) {
      0 => AppTheme.primary,
      1 => AppTheme.accentTeal,
      2 => AppTheme.resolved,
      3 => AppTheme.secondary,
      _ => AppTheme.secondary,
    };

    return Row(
      children: [
        Container(
          width: 3,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            '$label · $total',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

/// Encabezado de columnas para pantallas anchas.
class _TableHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const estilo = TextStyle(
      fontSize: 10.5,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.4,
      color: AppTheme.secondary,
    );

    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text('TICKET', style: estilo)),
          SizedBox(width: 12),
          Expanded(flex: 2, child: Text('SOLICITANTE', style: estilo)),
          SizedBox(width: 12),
          Expanded(flex: 2, child: Text('TÉCNICO', style: estilo)),
          SizedBox(width: 12),
          SizedBox(width: 138, child: Text('FECHA', style: estilo)),
          SizedBox(width: 12),
          SizedBox(width: 126, child: Text('PRIORIDAD', style: estilo)),
          SizedBox(width: 8),
          SizedBox(width: 34),
        ],
      ),
    );
  }
}

class _EmptyBoard extends StatelessWidget {
  const _EmptyBoard();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Sin tickets',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, color: AppTheme.secondary),
        ),
      ),
    );
  }
}

class _TicketRow extends StatelessWidget {
  const _TicketRow({
    required this.ticket,
    required this.columnas,
    required this.onOpen,
  });

  final Ticket ticket;
  final bool columnas;
  final ValueChanged<Ticket> onOpen;

  @override
  Widget build(BuildContext context) {
    final sinAsignar = !ticket.tieneTecnico;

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
          padding: EdgeInsets.symmetric(
            horizontal: 12,
            vertical: columnas ? 10 : 12,
          ),
          child: columnas
              ? _FilaAncha(
                  ticket: ticket,
                  sinAsignar: sinAsignar,
                  onOpen: onOpen,
                )
              : _TarjetaAngosta(
                  ticket: ticket,
                  sinAsignar: sinAsignar,
                  onOpen: onOpen,
                ),
        ),
      ),
    );
  }
}

/// Distribucion en columnas para web y pantallas de escritorio.
class _FilaAncha extends StatelessWidget {
  const _FilaAncha({
    required this.ticket,
    required this.sinAsignar,
    required this.onOpen,
  });

  final Ticket ticket;
  final bool sinAsignar;
  final ValueChanged<Ticket> onOpen;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _ChipsCabecera(ticket: ticket),
              const SizedBox(height: 6),
              Text(
                ticket.asunto,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.ink,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: _Dato(
            value: ticket.solicitante,
            icon: Icons.person_outline_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: _TecnicoDato(ticket: ticket, resaltar: sinAsignar),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 138,
          child: _Dato(
            value: formatFecha(ticket.fechaCreacion),
            icon: Icons.event_outlined,
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 126,
          child: Align(
            alignment: Alignment.centerLeft,
            child: _PrioridadChip(prioridad: ticket.prioridad),
          ),
        ),
        const SizedBox(width: 8),
        _MenuAcciones(ticket: ticket, onOpen: onOpen),
      ],
    );
  }
}

/// Tarjeta apilada para Android, iOS y pantallas angostas.
class _TarjetaAngosta extends StatelessWidget {
  const _TarjetaAngosta({
    required this.ticket,
    required this.sinAsignar,
    required this.onOpen,
  });

  final Ticket ticket;
  final bool sinAsignar;
  final ValueChanged<Ticket> onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _ChipsCabecera(ticket: ticket)),
            const SizedBox(width: 6),
            _MenuAcciones(ticket: ticket, onOpen: onOpen),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          ticket.asunto,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppTheme.ink,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 9),
        _Meta(
          icon: Icons.person_outline_rounded,
          label: 'Solicitante',
          value: ticket.solicitante,
        ),
        const SizedBox(height: 4),
        _TecnicoMeta(ticket: ticket, resaltar: sinAsignar),
        const SizedBox(height: 4),
        _Meta(
          icon: Icons.event_outlined,
          label: 'Fecha',
          value: formatFecha(ticket.fechaCreacion),
        ),
        const SizedBox(height: 10),
        _PrioridadChip(prioridad: ticket.prioridad),
      ],
    );
  }
}

class _ChipsCabecera extends StatelessWidget {
  const _ChipsCabecera({required this.ticket});

  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _FolioChip(folio: ticket.folio),
        _EstadoChip(estado: ticket.estado),
      ],
    );
  }
}

/// Celda de datos sin etiqueta (la etiqueta la aporta el encabezado de tabla).
class _Dato extends StatelessWidget {
  const _Dato({required this.value, required this.icon});

  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 14, color: AppTheme.secondary),
        ),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.ink,
              height: 1.25,
            ),
          ),
        ),
      ],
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

class _EstadoChip extends StatelessWidget {
  const _EstadoChip({required this.estado});

  final String estado;

  @override
  Widget build(BuildContext context) {
    final label = switch (estado) {
      'ABIERTO' || 'ASIGNADO' => 'Pendiente',
      'EN_PROCESO' => 'En proceso',
      'RESUELTO' || 'CERRADO' => 'Resuelto',
      'CANCELADO' => 'Cancelado',
      _ => StatusBadge.labelFor(estado),
    };
    // "Resuelto" se muestra igual en toda la lista, sin importar si el
    // backend lo entrega como RESUELTO o CERRADO, para que el solicitante
    // reconozca el morado del aviso de conformidad.
    final esResuelto = estado == 'RESUELTO' || estado == 'CERRADO';
    final color = switch (estado) {
      'ABIERTO' || 'ASIGNADO' => AppTheme.primary,
      'EN_PROCESO' => AppTheme.accentTeal,
      'RESUELTO' || 'CERRADO' => AppTheme.resolved,
      'CANCELADO' => AppTheme.secondary,
      _ => AppTheme.secondary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: esResuelto
            ? AppTheme.resolvedSoft
            : color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: esResuelto ? Border.all(color: AppTheme.resolvedBorder) : null,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _PrioridadChip extends StatelessWidget {
  const _PrioridadChip({required this.prioridad});

  final String prioridad;

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.priorityColors(prioridad);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.border),
      ),
      child: Text(
        'Prioridad: ${_prioridadLabel(prioridad)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: palette.foreground,
        ),
      ),
    );
  }
}

/// Celda de tecnico para la tabla: "Sin asignar" en rojo suave.
class _TecnicoDato extends StatelessWidget {
  const _TecnicoDato({required this.ticket, required this.resaltar});

  final Ticket ticket;
  final bool resaltar;

  @override
  Widget build(BuildContext context) {
    final nombre = ticket.tecnico?.trim();
    final vacio = resaltar || nombre == null || nombre.isEmpty;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(
            Icons.support_agent_rounded,
            size: 14,
            color: AppTheme.secondary,
          ),
        ),
        const SizedBox(width: 5),
        Expanded(
          child: vacio
              ? const Align(
                  alignment: Alignment.centerLeft,
                  child: _SinAsignarChip(),
                )
              : Text(
                  nombre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.ink,
                    height: 1.25,
                  ),
                ),
        ),
      ],
    );
  }
}

/// Meta de tecnico para las tarjetas angostas.
class _TecnicoMeta extends StatelessWidget {
  const _TecnicoMeta({required this.ticket, required this.resaltar});

  final Ticket ticket;
  final bool resaltar;

  @override
  Widget build(BuildContext context) {
    final nombre = ticket.tecnico?.trim();
    final vacio = resaltar || nombre == null || nombre.isEmpty;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(
            Icons.support_agent_rounded,
            size: 14,
            color: AppTheme.secondary,
          ),
        ),
        const SizedBox(width: 5),
        const Text(
          'Asignado: ',
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: AppTheme.secondary,
          ),
        ),
        Flexible(
          child: vacio
              ? const Align(
                  alignment: Alignment.centerLeft,
                  child: _SinAsignarChip(),
                )
              : Text(
                  nombre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.ink,
                  ),
                ),
        ),
      ],
    );
  }
}

class _SinAsignarChip extends StatelessWidget {
  const _SinAsignarChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
      decoration: BoxDecoration(
        color: AppTheme.dangerSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.dangerBorder),
      ),
      child: const Text(
        'Sin asignar',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppTheme.danger,
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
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
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.ink,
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

enum _TicketAction { abrir, copiarFolio, asignar }

class _MenuAcciones extends StatelessWidget {
  const _MenuAcciones({required this.ticket, required this.onOpen});

  final Ticket ticket;
  final ValueChanged<Ticket> onOpen;

  @override
  Widget build(BuildContext context) {
    final sinAsignar = !ticket.tieneTecnico;

    return PopupMenuButton<_TicketAction>(
      tooltip: 'Acciones del ticket',
      position: PopupMenuPosition.under,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppTheme.border),
      ),
      onSelected: (action) {
        switch (action) {
          case _TicketAction.abrir:
          case _TicketAction.asignar:
            onOpen(ticket);
          case _TicketAction.copiarFolio:
            Clipboard.setData(ClipboardData(text: ticket.folio));
            showAppSnackBar(context, 'Folio ${ticket.folio} copiado');
        }
      },
      itemBuilder: (context) => [
        _item(_TicketAction.abrir, Icons.open_in_new_rounded, 'Abrir ticket'),
        _item(_TicketAction.copiarFolio, Icons.copy_rounded, 'Copiar folio'),
        if (!ticket.estaCerrado)
          _item(
            _TicketAction.asignar,
            Icons.assignment_ind_outlined,
            sinAsignar ? 'Asignar técnico' : 'Reasignar técnico',
          ),
      ],
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: AppTheme.border),
        ),
        child: const Icon(
          Icons.more_horiz_rounded,
          size: 19,
          color: AppTheme.inkMuted,
        ),
      ),
    );
  }

  PopupMenuItem<_TicketAction> _item(
    _TicketAction action,
    IconData icon,
    String label,
  ) {
    return PopupMenuItem<_TicketAction>(
      value: action,
      height: 40,
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.inkMuted),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BoardFooter extends StatelessWidget {
  const _BoardFooter({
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
      padding: const EdgeInsets.fromLTRB(2, 6, 2, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$total ticket(s)',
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
