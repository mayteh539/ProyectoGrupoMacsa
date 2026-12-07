import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../config/app_config.dart';
import '../providers/core_providers.dart';
import '../router/navigation_items.dart';
import '../sockets/socket_service.dart';
import '../widgets/app_widgets.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/notifications/presentation/providers/notifications_provider.dart';
import '../../features/reports/presentation/providers/reports_provider.dart';
import '../../features/tickets/presentation/providers/tickets_provider.dart';

/// Contenedor principal con navegacion adaptable y escucha de eventos Socket.io.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  StreamSubscription<TicketSocketEvent>? _subscription;
  final GlobalKey<ScaffoldState> _adminScaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _connectSocket());
  }

  void _connectSocket() {
    final token = ref.read(authProvider).token;
    if (token == null || token.isEmpty) return;

    final socket = ref.read(socketServiceProvider);
    socket.connect(url: AppConfig.socketUrl, token: token);
    _subscription = socket.events.listen(_onSocketEvent);
  }

  void _onSocketEvent(TicketSocketEvent event) {
    ref.invalidate(ticketSummaryProvider);
    ref.invalidate(ticketsProvider);
    ref.invalidate(dashboardTicketsProvider);

    if (event.event == 'notificacion:nueva') {
      ref.read(notificationsProvider.notifier).receive(event.payload);
      if (mounted) showAppSnackBar(context, event.mensaje);
      return;
    }

    ref.invalidate(notificationsProvider);

    final idTicket = event.payload['id_ticket'];
    if (idTicket is num) {
      ref.invalidate(ticketDetailProvider(idTicket.toInt()));
    }

    if (!mounted) return;
    showAppSnackBar(context, event.mensaje);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    ref.read(socketServiceProvider).disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final esAdmin = usesVerticalNavigation(user);
    final colorScheme = Theme.of(context).colorScheme;
    final ancho = MediaQuery.sizeOf(context).width;
    final destinations = navItemsFor(user);

    final currentBranch = widget.navigationShell.currentIndex;
    final currentIndex = destinations.indexWhere(
      (item) => item.branch == currentBranch,
    );
    final indiceSeguro = currentIndex < 0 ? 0 : currentIndex;

    /// Administrador: navegacion vertical. Rail fijo en pantallas amplias y
    /// cajon lateral deslizable en pantallas estrechas, sin barra inferior.
    if (esAdmin) {
      if (ancho >= 900) {
        final extendido = ancho >= 1150;
        return Scaffold(
          body: Row(
            children: [
              NavigationRail(
                backgroundColor: Colors.white,
                leading: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Image.asset(
                    'assets/images/imagenTicket.png',
                    width: 32,
                    height: 32,
                    fit: BoxFit.contain,
                  ),
                ),
                selectedIndex: indiceSeguro,
                onDestinationSelected: (index) =>
                    widget.navigationShell.goBranch(destinations[index].branch),
                labelType: extendido
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.all,
                extended: extendido,
                minWidth: 88,
                useIndicator: true,
                destinations: [
                  for (final item in destinations)
                    NavigationRailDestination(
                      icon: Icon(item.icon),
                      selectedIcon: Icon(item.selected),
                      label: Text(item.label),
                    ),
                ],
              ),
              const VerticalDivider(width: 1, color: Color(0xFFE2E8F0)),
              Expanded(child: widget.navigationShell),
            ],
          ),
        );
      }

      return Scaffold(
        key: _adminScaffoldKey,
        body: widget.navigationShell,
        drawerEdgeDragWidth: 56,
        drawer: Drawer(
          backgroundColor: Colors.white,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DrawerHeader(
                  margin: EdgeInsets.zero,
                  decoration: const BoxDecoration(color: Colors.white),
                  child: Row(
                    children: [
                      Image.asset(
                        'assets/images/imagenTicket.png',
                        width: 44,
                        height: 44,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Macsa Tickets',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              user?.nombreCompleto ?? 'Administrador',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                      for (final item in destinations)
                        ListTile(
                          leading: Icon(
                            item.branch == currentBranch
                                ? item.selected
                                : item.icon,
                            color: item.branch == currentBranch
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant,
                          ),
                          title: Text(item.label),
                          selected: item.branch == currentBranch,
                          selectedTileColor: colorScheme.primary
                              .withValues(alpha: 0.08),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          onTap: () {
                            Navigator.of(context).pop();
                            widget.navigationShell.goBranch(item.branch);
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton.small(
          tooltip: 'Abrir menú',
          onPressed: () => _adminScaffoldKey.currentState?.openDrawer(),
          child: const Icon(Icons.menu_rounded),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      );
    }

    /// Tecnico y usuario: navegacion horizontal inferior con sus pestañas.
    /// Todas las pestañas llevan etiqueta visible; los colores viven en
    /// AppTheme para mantener un diseño coherente.
    return Scaffold(
      body: widget.navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: indiceSeguro,
        onDestinationSelected: (index) =>
            widget.navigationShell.goBranch(destinations[index].branch),
        labelBehavior: bottomLabelBehavior,
        destinations: [
          for (final item in destinations)
            NavigationDestination(
              icon: Icon(item.icon),
              selectedIcon: Icon(item.selected),
              label: item.label,
            ),
        ],
      ),
    );
  }
}
