import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/presentation/widgets/notifications_bell.dart';
import '../../domain/entities/ticket.dart';
import '../providers/tickets_provider.dart';
import '../widgets/tickets_kanban_board.dart';
import 'create_ticket_page.dart';
import 'ticket_detail_page.dart';

class TicketsPage extends ConsumerStatefulWidget {
  const TicketsPage({super.key});

  @override
  ConsumerState<TicketsPage> createState() => _TicketsPageState();
}

class _TicketsPageState extends ConsumerState<TicketsPage> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();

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
    super.dispose();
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
        prefixIconConstraints: const BoxConstraints(
          minWidth: 42,
          minHeight: 42,
        ),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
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
                  padding: EdgeInsets.symmetric(horizontal: movil ? 10 : 14),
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

                    return TicketsKanbanBoard(
                      items: data.items,
                      onOpen: _openDetail,
                      hasMore: data.hasMore,
                      total: data.total,
                      onLoadMore: ref.read(ticketsProvider.notifier).loadMore,
                      onRefresh: _recargar,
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
      TicketTab.terminados:
          (resumen?.resueltos ?? 0) +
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
          backgroundColor: seleccionado ? AppTheme.primary : Colors.white,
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
