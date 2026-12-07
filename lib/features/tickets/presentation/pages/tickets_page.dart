import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/presentation/widgets/notifications_bell.dart';
import '../../domain/entities/ticket.dart';
import '../providers/tickets_provider.dart';
import 'create_ticket_page.dart';
import 'ticket_detail_page.dart';

class TicketsPage extends ConsumerStatefulWidget {
  const TicketsPage({super.key});

  @override
  ConsumerState<TicketsPage> createState() => _TicketsPageState();
}

class _TicketsPageState extends ConsumerState<TicketsPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);

    // Cada entrada a la pantalla arranca en "Todos" y sin busqueda.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _searchController.clear();
      ref.read(ticketFilterProvider.notifier).reset();
      ref.read(ticketTabProvider.notifier).select(TicketTab.todos);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 300) {
      ref.read(ticketsProvider.notifier).loadMore();
    }
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      ref.read(ticketFilterProvider.notifier).setSearch(value);
    });
  }

  void _limpiarFiltros() {
    _debounce?.cancel();
    _searchController.clear();
    ref.read(ticketFilterProvider.notifier).reset();
    ref.read(ticketTabProvider.notifier).select(TicketTab.todos);
  }

  Future<void> _openCreate() async {
    final created = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const CreateTicketPage()));
    if (created == true) {
      await ref.read(ticketsProvider.notifier).refresh();
      ref.invalidate(ticketSummaryProvider);
    }
  }

  void _openDetail(Ticket ticket) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            TicketDetailPage(idTicket: ticket.idTicket, folio: ticket.folio),
      ),
    );
  }

  Future<void> _recargar() async {
    await ref.read(ticketsProvider.notifier).refresh();
    ref.invalidate(ticketSummaryProvider);
  }

  Widget _searchField() {
    final borde = OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(10)),
      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
    );
    final bordeActivo = OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(10)),
      borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
    );

    return TextField(
      controller: _searchController,
      onChanged: _onSearch,
      maxLines: 1,
      decoration: InputDecoration(
        hintText: 'Buscar por folio, asunto o equipo...',
        hintStyle: const TextStyle(fontSize: 12.5, color: AppTheme.secondary),
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        prefixIconConstraints: const BoxConstraints(minWidth: 42, minHeight: 42),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: borde,
        enabledBorder: borde,
        focusedBorder: bordeActivo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tickets = ref.watch(ticketsProvider);
    final user = ref.watch(authProvider).user;
    final puedeCrear = user?.puedeCrearTicket ?? false;
    final showSolicitante = user == null || !user.isSolicitante;
    final movil = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: movil ? 56 : 72,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Image.asset(
            'assets/images/imagenTicket.png',
            width: 30,
            height: 30,
            fit: BoxFit.contain,
          ),
        ),
        title: Text(
          'Tickets',
          style: TextStyle(
            fontSize: movil ? 16 : 18,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF191C1E),
          ),
        ),
        actions: [
          if (puedeCrear)
            Padding(
              padding: EdgeInsets.only(right: movil ? 4 : 8),
              child: FilledButton.icon(
                onPressed: _openCreate,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(movil ? 'Nuevo' : 'Nuevo ticket'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  minimumSize: Size(0, movil ? 36 : 40),
                  padding: EdgeInsets.symmetric(
                    horizontal: movil ? 10 : 14,
                  ),
                  visualDensity: movil
                      ? VisualDensity.compact
                      : VisualDensity.standard,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                  ),
                  textStyle: TextStyle(
                    fontSize: movil ? 12 : 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          const NotificationsBell(),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final escritorio = constraints.maxWidth >= 1000;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: escritorio
                    ? Row(
                        children: [
                          const Expanded(child: _Tabs(compacto: false)),
                          const SizedBox(width: 16),
                          SizedBox(width: 320, child: _searchField()),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _Tabs(compacto: true),
                          const SizedBox(height: 8),
                          _searchField(),
                        ],
                      ),
              ),
              Expanded(
                child: tickets.when(
                  loading: () =>
                      const AppLoadingView(message: 'Cargando tickets...'),
                  error: (error, _) => AppErrorView(
                    message: error.toString(),
                    onRetry: _recargar,
                  ),
                  data: (data) {
                    if (data.items.isEmpty) {
                      final filtro = ref.read(ticketFilterProvider);
                      final pestana = ref.read(ticketTabProvider);
                      final hayFiltros =
                          (filtro.search?.trim().isNotEmpty ?? false) ||
                          pestana != TicketTab.todos;

                      return EmptyState(
                        title: 'Sin tickets',
                        message: hayFiltros
                            ? 'No hay tickets con los filtros seleccionados.'
                            : 'Aun no hay tickets registrados. Crea el primero.',
                        icon: Icons.confirmation_number_outlined,
                        action: hayFiltros
                            ? OutlinedButton.icon(
                                onPressed: _limpiarFiltros,
                                icon: const Icon(
                                  Icons.filter_alt_off_rounded,
                                  size: 18,
                                ),
                                label: const Text('Limpiar filtros'),
                              )
                            : puedeCrear
                                ? FilledButton.icon(
                                    onPressed: _openCreate,
                                    icon: const Icon(Icons.add_rounded),
                                    label: const Text('Crear ticket'),
                                  )
                                : null,
                      );
                    }

                    final pie = _ListFooter(
                      hasMore: data.hasMore,
                      total: data.total,
                    );

                    if (escritorio) {
                      return RefreshIndicator(
                        onRefresh: _recargar,
                        child: SingleChildScrollView(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _TicketsTable(
                                items: data.items,
                                showSolicitante: showSolicitante,
                                resaltarSinAtender:
                                    user?.isAdmin ?? false,
                                onOpen: _openDetail,
                              ),
                              pie,
                            ],
                          ),
                        ),
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: _recargar,
                      child: ListView.separated(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        itemCount: data.items.length + 1,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          if (index == data.items.length) return pie;
                          final ticket = data.items[index];
                          return _TicketMobileCard(
                            ticket: ticket,
                            showSolicitante: showSolicitante,
                            resaltarSinAtender:
                                user?.isAdmin ?? false,
                            onTap: () => _openDetail(ticket),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Tabs extends ConsumerWidget {
  const _Tabs({required this.compacto});

  final bool compacto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seleccion = ref.watch(ticketTabProvider);
    final resumen = ref.watch(ticketSummaryProvider).value;

    final conteos = <TicketTab, int>{
      TicketTab.todos: resumen?.total ?? 0,
      TicketTab.pendientes:
          (resumen?.abiertos ?? 0) + (resumen?.asignados ?? 0),
      TicketTab.enProceso: resumen?.enProceso ?? 0,
      TicketTab.terminados: (resumen?.resueltos ?? 0) +
          (resumen?.cerrados ?? 0) +
          (resumen?.cancelados ?? 0),
    };

    final fila = Row(
      mainAxisSize: compacto ? MainAxisSize.min : MainAxisSize.max,
      children: [
        for (final tab in TicketTab.values) ...[
          if (tab != TicketTab.values.first) const SizedBox(width: 8),
          _TabButton(
            etiqueta: tab.label,
            conteo: conteos[tab] ?? 0,
            seleccionado: tab == seleccion,
            onTap: () => ref.read(ticketTabProvider.notifier).select(tab),
          ),
        ],
      ],
    );

    if (compacto) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        // Margen derecho para que "Terminados" nunca quede pegado al borde.
        padding: const EdgeInsets.only(right: 16),
        child: fila,
      );
    }
    return fila;
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.etiqueta,
    required this.conteo,
    required this.seleccionado,
    required this.onTap,
  });

  final String etiqueta;
  final int conteo;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: seleccionado ? Colors.white : AppTheme.secondary,
          backgroundColor: seleccionado
              ? AppTheme.primary
              : Colors.white,
          side: BorderSide(
            color: seleccionado ? AppTheme.primary : const Color(0xFFE2E8F0),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
          ),
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(etiqueta),
            const SizedBox(width: 7),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: seleccionado
                    ? Colors.white.withValues(alpha: 0.2)
                    : AppTheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$conteo',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: seleccionado ? Colors.white : AppTheme.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListFooter extends StatelessWidget {
  const _ListFooter({required this.hasMore, required this.total});

  final bool hasMore;
  final int total;

  @override
  Widget build(BuildContext context) {
    if (hasMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Center(
        child: Text(
          '$total ticket(s) en la vista actual',
          style: const TextStyle(fontSize: 11.5, color: AppTheme.secondary),
        ),
      ),
    );
  }
}

class _TicketsTable extends StatelessWidget {
  const _TicketsTable({
    required this.items,
    required this.showSolicitante,
    required this.resaltarSinAtender,
    required this.onOpen,
  });

  final List<Ticket> items;
  final bool showSolicitante;
  final bool resaltarSinAtender;
  final ValueChanged<Ticket> onOpen;

  @override
  Widget build(BuildContext context) {
    const cabecera = TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
      color: AppTheme.secondary,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF8FAFC),
              border: Border(
                bottom: BorderSide(color: Color(0xFFE2E8F0)),
              ),
            ),
            child: _ticketRow([
              const Text('Folio', style: cabecera),
              const Text('Asunto / Equipo', style: cabecera),
              const Text('Solicitante', style: cabecera),
              const Text('Asignado', style: cabecera),
              const Text('Prioridad', style: cabecera),
              const Text('Estado', style: cabecera),
              const Align(
                alignment: Alignment.centerRight,
                child: Text('Acción', style: cabecera),
              ),
            ]),
          ),
          for (var index = 0; index < items.length; index++)
            _TicketTableRow(
              ticket: items[index],
              esUltima: index == items.length - 1,
              showSolicitante: showSolicitante,
              resaltarSinAtender: resaltarSinAtender,
              onOpen: onOpen,
            ),
        ],
      ),
    );
  }
}

Widget _ticketRow(List<Widget> celdas) {
  return Row(
    children: [
      SizedBox(width: 150, child: celdas[0]),
      Expanded(flex: 4, child: celdas[1]),
      Expanded(flex: 2, child: celdas[2]),
      Expanded(flex: 2, child: celdas[3]),
      SizedBox(width: 110, child: celdas[4]),
      SizedBox(width: 124, child: celdas[5]),
      SizedBox(width: 100, child: celdas[6]),
    ],
  );
}

class _TicketTableRow extends StatelessWidget {
  const _TicketTableRow({
    required this.ticket,
    required this.esUltima,
    required this.showSolicitante,
    required this.resaltarSinAtender,
    required this.onOpen,
  });

  final Ticket ticket;
  final bool esUltima;
  final bool showSolicitante;
  final bool resaltarSinAtender;
  final ValueChanged<Ticket> onOpen;

  @override
  Widget build(BuildContext context) {
    final pendiente =
        resaltarSinAtender &&
        ticket.estado == 'ABIERTO' &&
        ticket.idTecnicoAsignado == null;

    return InkWell(
      onTap: () => onOpen(ticket),
      child: Container(
        constraints: const BoxConstraints(minHeight: 68),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: pendiente
              ? AppTheme.accentTeal.withValues(alpha: 0.08)
              : null,
          border: Border(
            left: pendiente
                ? const BorderSide(color: AppTheme.accentTeal, width: 4)
                : BorderSide.none,
            bottom: esUltima
                ? BorderSide.none
                : const BorderSide(color: AppTheme.border),
          ),
        ),
        child: _ticketRow([
          _folio(ticket),
          _asunto(ticket),
          Text(
            showSolicitante ? ticket.solicitante : '—',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF191C1E)),
          ),
          Text(
            ticket.tecnico ?? 'Sin asignar',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: pendiente ? FontWeight.w700 : FontWeight.normal,
              color: ticket.tecnico == null
                  ? (pendiente ? AppTheme.primary : AppTheme.secondary)
                  : const Color(0xFF191C1E),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: _PrioridadTag(prioridad: ticket.prioridad),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: _EstadoTag(estado: ticket.estado),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: _verDetalle(),
          ),
        ]),
      ),
    );
  }
}

class _TicketMobileCard extends StatelessWidget {
  const _TicketMobileCard({
    required this.ticket,
    required this.showSolicitante,
    required this.resaltarSinAtender,
    required this.onTap,
  });

  final Ticket ticket;
  final bool showSolicitante;
  final bool resaltarSinAtender;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pendiente =
        resaltarSinAtender &&
        ticket.estado == 'ABIERTO' &&
        ticket.idTecnicoAsignado == null;
    final personas = showSolicitante
        ? '${ticket.solicitante} · ${ticket.tecnico ?? 'Sin asignar'}'
        : ticket.tecnico ?? 'Sin asignar';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pendiente
            ? AppTheme.accentTeal.withValues(alpha: 0.08)
            : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: pendiente ? AppTheme.accentTeal : AppTheme.border,
          width: pendiente ? 1.4 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: _folio(ticket, compacto: true)),
                const SizedBox(width: 8),
                _EstadoTag(estado: ticket.estado),
              ],
            ),
            if (pendiente) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.accentTeal.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.priority_high_rounded,
                      size: 14,
                      color: AppTheme.primary,
                    ),
                    SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Requiere asignación de técnico',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              ticket.asunto,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF191C1E),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              _equipoCategoria(ticket),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, color: AppTheme.secondary),
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                _PrioridadTag(prioridad: ticket.prioridad),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    personas,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.secondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _verDetalle(compacto: true),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Widget _folio(Ticket ticket, {bool compacto = false}) {
  final texto = Text(
    ticket.folio,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: const TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w800,
      color: AppTheme.primary,
      letterSpacing: 0.2,
    ),
  );
  final contenido = Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(
        Icons.confirmation_number_outlined,
        size: 14,
        color: AppTheme.primary,
      ),
      const SizedBox(width: 5),
      Flexible(child: texto),
    ],
  );

  if (compacto) return contenido;

  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: AppTheme.primary.withValues(alpha: 0.07),
      borderRadius: BorderRadius.circular(8),
    ),
    child: contenido,
  );
}

Widget _asunto(Ticket ticket) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        ticket.asunto,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: Color(0xFF191C1E),
        ),
      ),
      const SizedBox(height: 3),
      Text(
        _equipoCategoria(ticket),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 11.5, color: AppTheme.secondary),
      ),
    ],
  );
}

String _equipoCategoria(Ticket ticket) {
  final equipo = ticket.nombreEquipo.trim();
  final categoria = ticket.nombreCategoria.trim();
  if (equipo.isEmpty && categoria.isEmpty) return 'Sin equipo';
  if (equipo.isEmpty) return categoria;
  if (categoria.isEmpty) return equipo;
  return '$equipo · $categoria';
}

Widget _verDetalle({bool compacto = false}) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        'Ver detalle',
        style: TextStyle(
          fontSize: compacto ? 11.5 : 12,
          fontWeight: FontWeight.w700,
          color: AppTheme.primary,
        ),
      ),
      const Icon(
        Icons.chevron_right_rounded,
        size: 16,
        color: AppTheme.primary,
      ),
    ],
  );
}

class _PrioridadTag extends StatelessWidget {
  const _PrioridadTag({required this.prioridad});

  final String prioridad;

  @override
  Widget build(BuildContext context) {
    final destacada = prioridad == 'ALTA' || prioridad == 'CRITICA';
    final color = destacada ? AppTheme.primary : AppTheme.secondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        PriorityBadge.labelFor(prioridad),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _EstadoTag extends StatelessWidget {
  const _EstadoTag({required this.estado});

  final String estado;

  @override
  Widget build(BuildContext context) {
    const finales = <String>{'CERRADO', 'CANCELADO'};
    final color = finales.contains(estado) ? AppTheme.secondary : AppTheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        StatusBadge.labelFor(estado),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
