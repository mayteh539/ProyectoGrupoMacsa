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
      ref
          .read(ticketBoardFilterProvider.notifier)
          .select(TicketBoardFilter.todos);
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
    ref
        .read(ticketBoardFilterProvider.notifier)
        .select(TicketBoardFilter.todos);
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
    final boardFilter = ref.watch(ticketBoardFilterProvider);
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
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // En telefonos angostos el buscador ocupa todo el ancho y el
                // filtro baja para que ningun texto quede cortado.
                if (constraints.maxWidth < 430) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _searchField(),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: SizedBox(
                          width: 176,
                          child: const _BoardFilterDropdown(),
                        ),
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: _searchField()),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: movil ? 146 : 176,
                      child: const _BoardFilterDropdown(),
                    ),
                  ],
                );
              },
            ),
          ),
          Expanded(
            child: tickets.when(
              loading: () =>
                  const AppLoadingView(message: 'Cargando tickets...'),
              error: (error, _) =>
                  AppErrorView(message: error.toString(), onRetry: _recargar),
              data: (data) {
                if (data.items.isEmpty) {
                  final filtro = ref.read(ticketFilterProvider);
                  final hayFiltros =
                      (filtro.search?.trim().isNotEmpty ?? false) ||
                      boardFilter != TicketBoardFilter.todos;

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
                  filter: boardFilter,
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
      ),
    );
  }
}

class _BoardFilterDropdown extends ConsumerWidget {
  const _BoardFilterDropdown();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seleccion = ref.watch(ticketBoardFilterProvider);

    return PopupMenuButton<TicketBoardFilter>(
      tooltip: 'Filtrar tickets',
      initialValue: seleccion,
      padding: EdgeInsets.zero,
      position: PopupMenuPosition.under,
      onSelected: (value) =>
          ref.read(ticketBoardFilterProvider.notifier).select(value),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppTheme.border),
      ),
      itemBuilder: (context) => [
        for (final opcion in TicketBoardFilter.values)
          PopupMenuItem<TicketBoardFilter>(
            value: opcion,
            height: 42,
            child: Row(
              children: [
                Icon(
                  opcion == seleccion
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 18,
                  color: opcion == seleccion
                      ? AppTheme.accentTeal
                      : AppTheme.secondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    opcion.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: opcion == seleccion
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: AppTheme.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.filter_alt_outlined,
              size: 18,
              color: AppTheme.secondary,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                seleccion.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.ink,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 20,
              color: AppTheme.secondary,
            ),
          ],
        ),
      ),
    );
  }
}
