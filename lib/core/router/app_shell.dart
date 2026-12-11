import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../config/app_config.dart';
import '../network/api_exception.dart';
import '../providers/core_providers.dart';
import '../router/navigation_items.dart';
import '../sockets/socket_service.dart';
import '../theme/app_theme.dart';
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
  StreamSubscription<String>? _notificationTapSubscription;
  bool _avisoSonidoMostrado = false;

  /// Evita repetir el aviso de ticket resuelto en cada evento del mismo cambio.
  final Set<String> _resueltosAvisados = <String>{};

  @override
  void initState() {
    super.initState();
    // Deja listo el aviso sonoro (en Web habilita el audio con el primer toque).
    ref.read(ticketAlertServiceProvider);
    _notificationTapSubscription = ref
        .read(notificationServiceProvider)
        .onNotificationTap
        .listen(_onNotificationTap);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _connectSocket();
      unawaited(_registerPushToken());
    });
  }

  Future<void> _registerPushToken() async {
    try {
      final push = ref.read(pushNotificationServiceProvider);
      if (!push.isConfigured) return;

      final token = await push.token();
      if (token == null || token.isEmpty) return;

      await ref
          .read(apiClientProvider)
          .post(
            '/push/token',
            data: {
              'token': token,
              'plataforma': defaultTargetPlatform == TargetPlatform.iOS
                  ? 'ios'
                  : 'android',
            },
          );
    } catch (_) {
      // FCM es opcional: no interrumpe el uso de la app si falla el registro.
    }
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

    final user = ref.read(authProvider).user;
    final idTicket = event.payload['id_ticket'];
    final idResuelto = idTicket is num ? idTicket.toInt() : null;
    final revisarResuelto =
        event.event == 'ticket:actualizado' &&
        (user?.isSolicitante ?? false) &&
        idResuelto != null;

    if (revisarResuelto) {
      unawaited(_avisarTicketResuelto(idResuelto, event));
    } else {
      _showTicketAlert(event);
    }

    if (event.event == 'notificacion:nueva') {
      ref.read(notificationsProvider.notifier).receive(event.payload);
      if (!mounted) return;
      final resuelta = _contieneResuelto(event.payload);
      showAppSnackBar(
        context,
        event.mensaje,
        backgroundColor: resuelta ? AppTheme.resolvedSoft : null,
        foregroundColor: resuelta ? AppTheme.resolved : null,
        duration: resuelta ? const Duration(seconds: 10) : null,
        action: resuelta ? _accionVerTicket(event.payload) : null,
      );
      return;
    }

    // En el aviso de resuelto no se descarta la bandeja actual: asi el aviso
    // local recien insertado permanece visible mientras llega el del servidor.
    if (!revisarResuelto) {
      ref.invalidate(notificationsProvider);
    }

    if (idTicket is num) {
      // Solo se refresca si el detalle esta abierto; si la API ya respondio
      // 403 (ticket ajeno) no se repite la peticion con cada evento.
      final detalle = ticketDetailProvider(idTicket.toInt());
      final actual = ref.exists(detalle) ? ref.read(detalle) : null;
      final error = actual?.asError?.error;
      final sinAcceso = error is ApiException && error.isForbidden;
      if (actual != null && !sinAcceso) {
        ref.invalidate(detalle);
      }
    }

    // El solicitante recibe un aviso especifico cuando el ticket pasa a
    // resuelto; el mensaje generico solo se muestra en los demas casos.
    if (!mounted || revisarResuelto) return;
    showAppSnackBar(context, event.mensaje);
  }

  /// Consulta el ticket actualizado y, si el solicitante es el dueno y el
  /// estado es RESUELTO, emite el aviso morado con sonido una sola vez.
  Future<void> _avisarTicketResuelto(
    int idTicket,
    TicketSocketEvent event,
  ) async {
    final user = ref.read(authProvider).user;
    if (user == null || !user.isSolicitante) {
      _mostrarAvisoGenerico(event);
      return;
    }

    try {
      final detalle = await ref
          .read(ticketsRepositoryProvider)
          .getDetail(idTicket)
          .timeout(const Duration(seconds: 6));
      final ticket = detalle.ticket;
      if (ticket.idSolicitante != user.idUsuario ||
          ticket.estado != 'RESUELTO') {
        _mostrarAvisoGenerico(event);
        return;
      }

      final referencia = ticket.fechaResolucion ?? ticket.fechaActualizacion;
      final firma = '${ticket.idTicket}:$referencia';
      if (_resueltosAvisados.length > 120) {
        _resueltosAvisados.clear();
      }
      if (!_resueltosAvisados.add(firma)) return;

      final claveEvento = event.payload['alert_key']?.toString();
      final alertKey = claveEvento != null && claveEvento.isNotEmpty
          ? claveEvento
          : 'resuelto-$idTicket-$referencia';

      final mensaje =
          'Tu ticket ${ticket.folio} fue marcado como resuelto. '
          'Confirma si el problema quedo bien.';
      await _emitirAlerta(
        mensaje,
        key: alertKey,
        payload: jsonEncode({
          'id_ticket': ticket.idTicket,
          'codigo_ticket': ticket.folio,
        }),
      );

      if (!mounted) return;
      ref
          .read(notificationsProvider.notifier)
          .receiveLocalResolvedTicket(
            idTicket: ticket.idTicket,
            codigoTicket: ticket.folio,
          );

      final query = '?folio=${Uri.encodeComponent(ticket.folio)}';
      showAppSnackBar(
        context,
        mensaje,
        backgroundColor: AppTheme.resolvedSoft,
        foregroundColor: AppTheme.resolved,
        duration: const Duration(seconds: 10),
        action: SnackBarAction(
          label: 'Revisar',
          textColor: AppTheme.resolved,
          onPressed: () => context.push('/tickets/${ticket.idTicket}$query'),
        ),
      );
    } catch (_) {
      // Si la consulta falla se conserva el comportamiento generico.
      _mostrarAvisoGenerico(event);
    }
  }

  bool _contieneResuelto(Map<String, dynamic> payload) {
    final texto =
        ('${payload['tipo'] ?? ''} ${payload['titulo'] ?? ''} '
                '${payload['mensaje'] ?? ''}')
            .toLowerCase();
    return texto.contains('resuelt');
  }

  SnackBarAction? _accionVerTicket(Map<String, dynamic> payload) {
    final id = payload['id_ticket'];
    if (id is! num) return null;
    final folio = payload['codigo_ticket']?.toString();
    final query = folio == null || folio.isEmpty
        ? ''
        : '?folio=${Uri.encodeComponent(folio)}';
    return SnackBarAction(
      label: 'Revisar',
      textColor: AppTheme.resolved,
      onPressed: () => context.push('/tickets/${id.toInt()}$query'),
    );
  }

  void _mostrarAvisoGenerico(TicketSocketEvent event) {
    _showTicketAlert(event);
    if (!mounted) return;
    showAppSnackBar(context, event.mensaje);
  }

  void _showTicketAlert(TicketSocketEvent event) {
    final idTicket = event.payload['id_ticket'];
    final folio = event.payload['codigo_ticket'];
    final key =
        event.payload['alert_key']?.toString() ??
        '${event.event}:${idTicket ?? folio ?? ''}';
    final payload = jsonEncode({'id_ticket': idTicket, 'codigo_ticket': folio});

    unawaited(_emitirAlerta(event.mensaje, key: key, payload: payload));
  }

  Future<void> _emitirAlerta(
    String mensaje, {
    required String key,
    required String payload,
  }) async {
    final alerta = ref.read(ticketAlertServiceProvider);
    final reproducida = await alerta.notifyNewTicket(
      title: 'Macsa Tickets',
      body: mensaje,
      key: key,
      payload: payload,
    );

    // En Web el navegador puede bloquear el audio hasta el primer toque. Se
    // avisa una sola vez con un mensaje limpio, sin errores en consola.
    if (!reproducida && alerta.usaSonidoDelNavegador && mounted) {
      _mostrarAvisoSonidoBloqueado();
    }
  }

  void _mostrarAvisoSonidoBloqueado() {
    if (_avisoSonidoMostrado || !mounted) return;
    _avisoSonidoMostrado = true;
    showAppSnackBar(
      context,
      'El navegador bloqueo el sonido. Toca la pantalla para habilitar las alertas.',
    );
  }

  void _onNotificationTap(String payload) {
    if (!mounted || payload == 'test') return;

    try {
      final data = jsonDecode(payload) as Map<String, dynamic>;
      final idTicket = data['id_ticket'];
      if (idTicket is! num) return;
      final folio = data['codigo_ticket']?.toString();
      final query = folio == null || folio.isEmpty
          ? ''
          : '?folio=${Uri.encodeComponent(folio)}';
      context.push('/tickets/${idTicket.toInt()}$query');
    } catch (_) {
      // Ignora payloads que no corresponden a un ticket.
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _notificationTapSubscription?.cancel();
    ref.read(socketServiceProvider).disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final ancho = MediaQuery.sizeOf(context).width;
    final destinations = navItemsFor(user);

    final currentBranch = widget.navigationShell.currentIndex;
    final currentIndex = destinations.indexWhere(
      (item) => item.branch == currentBranch,
    );
    final indiceSeguro = currentIndex < 0 ? 0 : currentIndex;

    /// Web / pantallas anchas: panel lateral vertical limpio, sin recuadros
    /// dobles alrededor de iconos ni bordes sueltos.
    if (ancho >= 900) {
      final extendido = ancho >= 1150;
      return Scaffold(
        body: Row(
          children: [
            _SidebarNav(
              destinations: destinations,
              selectedIndex: indiceSeguro,
              extended: extendido,
              onSelected: (index) =>
                  widget.navigationShell.goBranch(destinations[index].branch),
            ),
            const VerticalDivider(width: 1, color: AppTheme.border),
            Expanded(child: widget.navigationShell),
          ],
        ),
      );
    }

    /// Android / pantallas estrechas: la misma navegacion en barra inferior.
    /// Con muchos destinos y poco ancho se ocultan las etiquetas para que el
    /// texto no se parta ni desborde la barra; al ensanchar, vuelve a mostrarse
    /// solo la etiqueta del destino activo.
    return Scaffold(
      body: widget.navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppTheme.sidebarBackground,
          border: Border(top: BorderSide(color: AppTheme.border)),
        ),
        child: NavigationBar(
          selectedIndex: indiceSeguro,
          onDestinationSelected: (index) =>
              widget.navigationShell.goBranch(destinations[index].branch),
          labelBehavior: bottomLabelBehaviorFor(
            count: destinations.length,
            width: ancho,
          ),
          destinations: [
            for (final item in destinations)
              NavigationDestination(
                icon: Icon(item.icon),
                selectedIcon: Icon(item.selected),
                label: item.label,
              ),
          ],
        ),
      ),
    );
  }
}

class _SidebarNav extends StatelessWidget {
  const _SidebarNav({
    required this.destinations,
    required this.selectedIndex,
    required this.extended,
    required this.onSelected,
  });

  final List<NavItem> destinations;
  final int selectedIndex;
  final bool extended;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: extended ? 224 : 84,
      color: AppTheme.sidebarBackground,
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: extended
              ? CrossAxisAlignment.stretch
              : CrossAxisAlignment.center,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                extended ? 16 : 12,
                16,
                extended ? 16 : 12,
                14,
              ),
              child: Row(
                mainAxisAlignment: extended
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/images/imagenTicket.png',
                    width: 32,
                    height: 32,
                    fit: BoxFit.contain,
                  ),
                  if (extended) ...[
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Macsa Tickets',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.ink,
                              height: 1.1,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Soporte TI',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.accentTeal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Divider(height: 1, color: AppTheme.border),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.separated(
                padding: EdgeInsets.symmetric(horizontal: extended ? 10 : 8),
                itemCount: destinations.length,
                separatorBuilder: (_, _) => const SizedBox(height: 4),
                itemBuilder: (context, index) {
                  final item = destinations[index];
                  final selected = index == selectedIndex;
                  return _SidebarTile(
                    item: item,
                    selected: selected,
                    extended: extended,
                    onTap: () => onSelected(index),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarTile extends StatelessWidget {
  const _SidebarTile({
    required this.item,
    required this.selected,
    required this.extended,
    required this.onTap,
  });

  final NavItem item;
  final bool selected;
  final bool extended;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeBg = AppTheme.sidebarActive;
    final fg = selected ? AppTheme.primary : AppTheme.inkMuted;

    return Tooltip(
      message: extended ? '' : item.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          hoverColor: AppTheme.surfaceSubtle,
          splashColor: AppTheme.primary.withValues(alpha: 0.08),
          highlightColor: Colors.transparent,
          focusColor: AppTheme.primary.withValues(alpha: 0.06),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(
              horizontal: extended ? 14 : 8,
              vertical: extended ? 11 : 10,
            ),
            decoration: BoxDecoration(
              color: selected ? activeBg : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: extended
                ? Row(
                    children: [
                      Icon(
                        selected ? item.selected : item.icon,
                        size: 21,
                        color: fg,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: selected
                                ? AppTheme.primary
                                : AppTheme.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        selected ? item.selected : item.icon,
                        size: 22,
                        color: fg,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: selected
                              ? AppTheme.primary
                              : AppTheme.inkMuted,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
