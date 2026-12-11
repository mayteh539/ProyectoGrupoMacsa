import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/presentation/widgets/notifications_bell.dart';
import '../../domain/entities/ticket.dart';
import '../providers/tickets_provider.dart';
import '../widgets/tickets_board.dart';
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
  bool _refrescando = false;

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
    if (_refrescando) return;
    setState(() => _refrescando = true);
    try {
      final nuevos = await ref.read(ticketsProvider.notifier).refresh();
      ref.invalidate(ticketSummaryProvider);
      if (nuevos.isNotEmpty) {
        await _alertarNuevos(nuevos);
      }
    } catch (error) {
      if (mounted) {
        showAppSnackBar(context, 'No se pudo actualizar: $error', error: true);
      }
    } finally {
      if (mounted) setState(() => _refrescando = false);
    }
  }

  /// Aviso visual y sonoro de los tickets que llegaron al refrescar. No se
  /// muestra en la carga inicial ni al crear un ticket propio.
  Future<void> _alertarNuevos(List<Ticket> nuevos) async {
    if (!mounted) return;

    final primero = nuevos.first;
    final mensaje = nuevos.length == 1
        ? 'Nuevo ticket ${primero.folio}: ${primero.asunto}'
        : '${nuevos.length} tickets nuevos recibidos';

    showAppSnackBar(context, mensaje);

    final alerta = ref.read(ticketAlertServiceProvider);
    final reproducida = await alerta.notifyNewTicket(
      title: 'Macsa Tickets',
      body: mensaje,
      key: 'refresco-${primero.idTicket}',
    );

    if (!reproducida && alerta.usaSonidoDelNavegador && mounted) {
      showAppSnackBar(
        context,
        'El navegador bloqueo el sonido. Toca la pantalla para habilitar las alertas.',
      );
    }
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

  Widget _contadorTitulo(String titulo, int? total, bool movil) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          titulo,
          style: TextStyle(
            fontSize: movil ? 16 : 18,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF191C1E),
          ),
        ),
        if (total != null) ...[
          const SizedBox(width: 8),
          Tooltip(
            message: total == 1 ? '1 ticket' : '$total tickets',
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$total',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primary,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _actualizarBoton({required bool texto}) {
    final icono = _refrescando
        ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(Icons.refresh_rounded, size: texto ? 18 : 20);

    if (texto) {
      return OutlinedButton.icon(
        onPressed: _refrescando ? null : _recargar,
        icon: icono,
        label: const Text('Actualizar'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTheme.primary,
          side: const BorderSide(color: AppTheme.border),
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
          ),
          textStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    return AppHeaderActionButton(
      tooltip: 'Actualizar',
      compact: true,
      onPressed: _refrescando ? null : _recargar,
      icon: icono,
    );
  }

  Widget _nuevoTicketBoton({required double ancho, required bool movil}) {
    // Muy angosto: solo el icono para no desplazar el titulo ni la campana.
    if (ancho < 430) {
      return IconButton(
        tooltip: 'Nuevo ticket',
        onPressed: _openCreate,
        icon: const Icon(Icons.add_rounded, size: 20),
        style: IconButton.styleFrom(
          backgroundColor: AppTheme.primary,
          foregroundColor: Colors.white,
          hoverColor: Colors.white.withValues(alpha: 0.15),
          minimumSize: const Size(38, 38),
          maximumSize: const Size(38, 38),
          padding: EdgeInsets.zero,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
          ),
        ),
      );
    }

    final etiqueta = ancho >= 700 ? 'Nuevo ticket' : 'Nuevo';
    return FilledButton.icon(
      onPressed: _openCreate,
      icon: const Icon(Icons.add_rounded, size: 18),
      label: Text(etiqueta),
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        minimumSize: Size(0, movil ? 36 : 40),
        padding: EdgeInsets.symmetric(horizontal: movil ? 10 : 14),
        visualDensity: movil ? VisualDensity.compact : VisualDensity.standard,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(10)),
        ),
        textStyle: TextStyle(
          fontSize: movil ? 12 : 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tickets = ref.watch(ticketsProvider);
    final resumen = ref.watch(ticketSummaryProvider);
    final boardFilter = ref.watch(ticketBoardFilterProvider);
    final user = ref.watch(authProvider).user;
    final puedeCrear = user?.puedeCrearTicket ?? false;
    final ancho = MediaQuery.sizeOf(context).width;
    final movil = ancho < 600;
    // Encabezado: total general de tickets; si el resumen aun no responde se
    // usa el total de la vista actual como respaldo.
    final totalTickets = resumen.value?.total ?? tickets.value?.total;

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
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: _contadorTitulo('Tickets', totalTickets, movil),
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: ancho >= 700 ? 8 : 4),
            child: _actualizarBoton(texto: ancho >= 700),
          ),
          if (puedeCrear)
            Padding(
              padding: EdgeInsets.only(right: movil ? 4 : 8),
              child: _nuevoTicketBoton(ancho: ancho, movil: movil),
            ),
          NotificationsBell(compact: movil),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 1060) {
                  return Row(
                    children: [
                      const Expanded(child: _BoardFilterBar()),
                      const SizedBox(width: 12),
                      SizedBox(width: 300, child: _searchField()),
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _searchField(),
                    const SizedBox(height: 10),
                    const _BoardFilterBar(),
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

                return TicketsBoard(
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

class _BoardFilterBar extends ConsumerWidget {
  const _BoardFilterBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seleccion = ref.watch(ticketBoardFilterProvider);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < TicketBoardFilter.values.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            _BoardFilterButton(
              label: TicketBoardFilter.values[i].label,
              selected: seleccion == TicketBoardFilter.values[i],
              onTap: () => ref
                  .read(ticketBoardFilterProvider.notifier)
                  .select(TicketBoardFilter.values[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _BoardFilterButton extends StatelessWidget {
  const _BoardFilterButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          hoverColor: selected
              ? AppTheme.primary.withValues(alpha: 0.90)
              : AppTheme.surfaceSubtle,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: selected ? AppTheme.primary : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? AppTheme.primary : AppTheme.border,
              ),
            ),
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? Colors.white : AppTheme.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
