import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/paged_result.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../notifications/presentation/widgets/notifications_bell.dart';
import '../../domain/entities/auditoria_evento.dart';
import '../../domain/repositories/auditoria_repository.dart';
import '../providers/auditoria_provider.dart';

/// Historial global de altas, cambios y eliminaciones. Administrador y auditor
/// (este último en modo solo lectura).
///
/// En pantallas anchas (Web / escritorio) la vista se divide en una linea de
/// tiempo a la izquierda y un inspector de registro a la derecha. En moviles
/// el inspector se abre como hoja inferior para no comprimir la linea de
/// tiempo ni provocar desbordes.
class AuditoriaPage extends ConsumerStatefulWidget {
  const AuditoriaPage({super.key});

  @override
  ConsumerState<AuditoriaPage> createState() => _AuditoriaPageState();
}

class _AuditoriaPageState extends ConsumerState<AuditoriaPage> {
  static const _entidades = <String>[
    'Ticket',
    'Equipo',
    'Empleado',
    'Usuario',
    'Departamento',
    'Categoria',
    'Encuesta',
    'Sesion',
    'Reporte',
    'Soporte externo',
  ];

  static const _acciones = <String>[
    'ELIMINAR',
    'BAJA',
    'CREAR',
    'ACTUALIZAR',
    'CERRAR',
    'ASIGNAR',
    'CAMBIAR_ESTADO',
    'CAMBIAR_ROL',
    'AGREGAR_NOTA',
    'AGREGAR_ADJUNTO',
    'RESPONDER_ENCUESTA',
    'INICIAR_SESION',
    'CERRAR_SESION',
    'CAMBIAR_CONTRASENA',
    'ACTUALIZAR_PERFIL',
    'EXPORTAR_EMPLEADOS_PDF',
    'EXPORTAR_EMPLEADOS_XLSX',
    'EXPORTAR_REPORTES_PDF',
    'EXPORTAR_REPORTES_XLSX',
  ];

  static const _roles = <String>[
    'ADMIN_IT',
    'TECNICO_IT',
    'SOLICITANTE',
    'AUDITOR',
    'Local',
  ];

  final _searchController = TextEditingController();
  Timer? _debounce;

  String? _entidad;
  String? _accion;
  String? _rol;
  DateTime? _desde;
  DateTime? _hasta;
  bool _soloEliminaciones = false;
  bool _cargandoMas = false;
  int? _seleccionado;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyFilters());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _applyFilters);
  }

  bool get _hayFiltrosActivos =>
      _searchController.text.trim().isNotEmpty ||
      _entidad != null ||
      _accion != null ||
      _rol != null ||
      _desde != null ||
      _hasta != null ||
      _soloEliminaciones;

  void _applyFilters() {
    final search = _searchController.text.trim();
    _seleccionado = null;
    ref
        .read(auditoriaProvider.notifier)
        .applyFilters(
          FiltrosAuditoria(
            search: search.isEmpty ? null : search,
            entidad: _entidad,
            accion: _accion,
            rol: _rol,
            desde: _desde,
            hasta: _hasta,
            soloEliminaciones: _soloEliminaciones,
            page: 1,
            limit: 40,
          ),
        );
  }

  void _limpiar() {
    _searchController.clear();
    setState(() {
      _entidad = null;
      _accion = null;
      _rol = null;
      _desde = null;
      _hasta = null;
      _soloEliminaciones = false;
    });
    _applyFilters();
  }

  Future<void> _elegirFecha({required bool desde}) async {
    final ahora = DateTime.now();
    final fecha = await showDatePicker(
      context: context,
      initialDate: (desde ? _desde : _hasta) ?? ahora,
      firstDate: DateTime(2020),
      lastDate: ahora.add(const Duration(days: 1)),
      helpText: desde ? 'Fecha inicial' : 'Fecha final',
    );
    if (fecha == null || !mounted) return;
    setState(() => desde ? _desde = fecha : _hasta = fecha);
    _applyFilters();
  }

  Future<void> _cargarMas() async {
    if (_cargandoMas) return;
    setState(() => _cargandoMas = true);
    try {
      await ref.read(auditoriaProvider.notifier).loadMore();
    } catch (error) {
      if (mounted) showAppSnackBar(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _cargandoMas = false);
    }
  }

  AuditoriaEvento? _eventoSeleccionado(List<AuditoriaEvento> eventos) {
    if (eventos.isEmpty) return null;
    final id = _seleccionado;
    if (id != null) {
      for (final evento in eventos) {
        if (evento.idAuditoria == id) return evento;
      }
    }
    return eventos.first;
  }

  void _seleccionar(
    AuditoriaEvento evento,
    List<AuditoriaEvento> eventos, {
    required bool dividido,
  }) {
    setState(() => _seleccionado = evento.idAuditoria);
    if (!dividido) {
      unawaited(_abrirInspector(evento, eventos));
    }
  }

  Future<void> _abrirInspector(
    AuditoriaEvento evento,
    List<AuditoriaEvento> eventos,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return FractionallySizedBox(
          heightFactor: 0.92,
          child: _InspectorPanel(
            evento: evento,
            eventos: eventos,
            onClose: () => Navigator.of(sheetContext).pop(),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auditoria = ref.watch(auditoriaProvider);
    final esMovil = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: esMovil ? 56 : 64,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Image.asset(
            'assets/images/imagenTicket.png',
            width: 30,
            height: 30,
            fit: BoxFit.contain,
          ),
        ),
        title: const Text(
          'Auditoría',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          AppHeaderActionButton(
            tooltip: 'Actualizar',
            compact: esMovil,
            onPressed: () => ref.read(auditoriaProvider.notifier).refresh(),
            icon: Icon(Icons.refresh_rounded, size: esMovil ? 20 : 21),
          ),
          NotificationsBell(compact: esMovil),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, bodyConstraints) {
            final tecladoAbierto = MediaQuery.viewInsetsOf(context).bottom > 0;
            final maxFiltros =
                (tecladoAbierto
                        ? bodyConstraints.maxHeight * 0.44
                        : bodyConstraints.maxHeight * 0.66)
                    .clamp(140.0, double.infinity);

            return Column(
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: maxFiltros),
                  child: SingleChildScrollView(
                    child: _construirFiltros(context),
                  ),
                ),
                Expanded(
                  child: auditoria.when(
                    loading: () => const AppLoadingView(
                      message: 'Cargando historial de auditoría...',
                    ),
                    error: (error, _) => AppErrorView(
                      message: error.toString(),
                      onRetry: () =>
                          ref.read(auditoriaProvider.notifier).refresh(),
                    ),
                    data: (resultado) {
                      if (resultado.data.isEmpty) {
                        return const EmptyState(
                          title: 'Sin eventos de auditoría',
                          message: 'No se encontraron acciones con los filtros actuales.',
                          icon: Icons.history_toggle_off_outlined,
                        );
                      }
                      return LayoutBuilder(
                        builder: (context, constraints) {
                          final dividido = constraints.maxWidth >= 980;
                          final linea = _construirLinea(
                            resultado,
                            dividido: dividido,
                          );
                          if (!dividido) return linea;

                          final anchoInspector = (constraints.maxWidth * 0.34)
                              .clamp(340.0, 440.0)
                              .toDouble();
                          final seleccionado = _eventoSeleccionado(
                            resultado.data,
                          );
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: linea),
                              const VerticalDivider(
                                width: 1,
                                thickness: 1,
                                color: AppTheme.border,
                              ),
                              SizedBox(
                                width: anchoInspector,
                                child: seleccionado == null
                                    ? const SizedBox.shrink()
                                    : _InspectorPanel(
                                        evento: seleccionado,
                                        eventos: resultado.data,
                                      ),
                              ),
                            ],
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

  // ---------------------------------------------------------------------------
  // Filtros compactos
  // ---------------------------------------------------------------------------

  Widget _construirFiltros(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final ancho = constraints.maxWidth;
            final compacto = ancho < 560;
            // En pantallas angostas cada selector ocupa todo el ancho: asi el
            // menu desplegable hereda ese ancho y el texto no se corta.
            final mitad = (ancho - 8) / 2;
            final campo = compacto ? ancho : 180.0;
            final campoAccion = compacto ? ancho : 224.0;
            final campoFecha = compacto ? mitad : 168.0;
            final campoChip = compacto ? ancho : 200.0;
            final campoLimpiar = compacto ? ancho : 168.0;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: _onSearch,
                  onSubmitted: (_) => _applyFilters(),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Buscar por actor o dato del registro',
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: AppTheme.inkMuted,
                    ),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Limpiar búsqueda',
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                              _applyFilters();
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                    filled: true,
                    fillColor: AppTheme.scaffoldBackground,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _dropdown(
                      width: campo,
                      label: 'Entidad',
                      value: _entidad,
                      items: _entidades,
                      onChanged: (value) {
                        setState(() => _entidad = value);
                        _applyFilters();
                      },
                    ),
                    _dropdown(
                      width: campoAccion,
                      label: 'Acción',
                      value: _accion,
                      items: _acciones,
                      etiqueta: AuditoriaEvento.accionLabel,
                      onChanged: (value) {
                        setState(() => _accion = value);
                        _applyFilters();
                      },
                    ),
                    _dropdown(
                      width: campo,
                      label: 'Rol',
                      value: _rol,
                      items: _roles,
                      etiqueta: AuditoriaEvento.rolLabel,
                      onChanged: (value) {
                        setState(() => _rol = value);
                        _applyFilters();
                      },
                    ),
                    _botonFecha(width: campoFecha, desde: true),
                    _botonFecha(width: campoFecha, desde: false),
                    SizedBox(
                      width: campoChip,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FilterChip(
                          label: const Text(
                            'Solo eliminaciones',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          selected: _soloEliminaciones,
                          selectedColor: const Color(0xFFE6F4F7),
                          checkmarkColor: AppTheme.accentTeal,
                          backgroundColor: AppTheme.scaffoldBackground,
                          side: BorderSide(
                            color: _soloEliminaciones
                                ? AppTheme.accentTeal.withValues(alpha: 0.45)
                                : AppTheme.border,
                          ),
                          visualDensity: VisualDensity.compact,
                          onSelected: (value) {
                            setState(() => _soloEliminaciones = value);
                            _applyFilters();
                          },
                        ),
                      ),
                    ),
                    SizedBox(
                      width: campoLimpiar,
                      child: Align(
                        alignment: compacto
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: _limpiar,
                          icon: const Icon(
                            Icons.filter_alt_off_outlined,
                            size: 17,
                          ),
                          label: const Text(
                            'Limpiar filtros',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 40),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            backgroundColor: _hayFiltrosActivos
                                ? const Color(0xFFEAF2F7)
                                : AppTheme.scaffoldBackground,
                            foregroundColor: _hayFiltrosActivos
                                ? AppTheme.primary
                                : AppTheme.inkMuted,
                            side: BorderSide(
                              color: _hayFiltrosActivos
                                  ? AppTheme.primary.withValues(alpha: 0.30)
                                  : AppTheme.border,
                            ),
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(10),
                              ),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _dropdown({
    required double width,
    required String label,
    required String? value,
    required List<String> items,
    String Function(String)? etiqueta,
    required ValueChanged<String?> onChanged,
  }) {
    // Deduplica por valor y por etiqueta visible: nunca debe haber dos
    // opciones que el usuario lea igual en el menu.
    final vistos = <String>{};
    final opciones = <DropdownMenuItem<String?>>[
      const DropdownMenuItem<String?>(
        value: null,
        child: Text('Todos', maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    ];
    for (final item in items.toSet()) {
      final texto = etiqueta?.call(item) ?? item;
      if (!vistos.add(texto)) continue;
      opciones.add(
        DropdownMenuItem<String?>(
          value: item,
          child: Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      );
    }

    // Limita la altura del menu para que no tape el encabezado ni los
    // controles de navegacion y se desplace con comodidad en Android.
    final altoMenu = (MediaQuery.sizeOf(context).height * 0.45)
        .clamp(200.0, 340.0)
        .toDouble();

    return SizedBox(
      width: width,
      child: DropdownButtonFormField<String?>(
        key: ValueKey('$label-${value ?? 'todos'}'),
        initialValue: value,
        isExpanded: true,
        isDense: true,
        itemHeight: 56,
        menuMaxHeight: altoMenu,
        borderRadius: BorderRadius.circular(12),
        dropdownColor: Colors.white,
        elevation: 3,
        icon: const Icon(Icons.expand_more_rounded, size: 20),
        style: const TextStyle(fontSize: 13.5, color: AppTheme.ink),
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: AppTheme.scaffoldBackground,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 10,
          ),
        ),
        items: opciones,
        onChanged: onChanged,
      ),
    );
  }

  Widget _botonFecha({required double width, required bool desde}) {
    final fecha = desde ? _desde : _hasta;
    final prefijo = desde ? 'Desde' : 'Hasta';
    final activa = fecha != null;
    // Con la fecha elegida se muestra solo el dia para que quepa incluso con
    // escala de fuente grande; el prefijo queda como tooltip accesible.
    final texto = fecha == null ? prefijo : _fechaCortaCorta(fecha);

    return SizedBox(
      width: width,
      child: Tooltip(
        message: fecha == null
            ? '$prefijo (sin fecha)'
            : '$prefijo ${_fechaCorta(fecha)}',
        child: OutlinedButton(
          onPressed: () => _elegirFecha(desde: desde),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 42),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            backgroundColor: activa
                ? const Color(0xFFE6F4F7)
                : AppTheme.scaffoldBackground,
            foregroundColor: activa ? AppTheme.accentTeal : AppTheme.ink,
            side: BorderSide(
              color: activa
                  ? AppTheme.accentTeal.withValues(alpha: 0.40)
                  : AppTheme.border,
            ),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(10)),
            ),
          ),
          child: Row(
            children: [
              Icon(
                desde
                    ? Icons.event_available_outlined
                    : Icons.event_busy_outlined,
                size: 17,
                color: activa ? AppTheme.accentTeal : AppTheme.inkMuted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    texto,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: activa ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Linea de tiempo
  // ---------------------------------------------------------------------------

  Widget _construirLinea(
    PagedResult<AuditoriaEvento> resultado, {
    required bool dividido,
  }) {
    final grupos = _agrupar(resultado.data);
    final seleccionado = _eventoSeleccionado(resultado.data);

    return RefreshIndicator(
      onRefresh: () => ref.read(auditoriaProvider.notifier).refresh(),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
        itemCount: grupos.length + 1,
        itemBuilder: (context, index) {
          if (index == grupos.length) return _pieLista(resultado);

          final grupo = grupos[index];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _cabeceraFecha(grupo.fecha),
              for (var i = 0; i < grupo.eventos.length; i++)
                _ItemLinea(
                  evento: grupo.eventos[i],
                  seleccionado:
                      seleccionado?.idAuditoria == grupo.eventos[i].idAuditoria,
                  esUltimo:
                      index == grupos.length - 1 &&
                      i == grupo.eventos.length - 1,
                  onTap: () => _seleccionar(
                    grupo.eventos[i],
                    resultado.data,
                    dividido: dividido,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _cabeceraFecha(DateTime fecha) {
    final estrecho = MediaQuery.sizeOf(context).width < 420;
    return Padding(
      padding: EdgeInsets.only(left: estrecho ? 52 : 60, top: 12, bottom: 6),
      child: Text(
        _etiquetaFecha(fecha),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 11,
          letterSpacing: 0.6,
          fontWeight: FontWeight.w700,
          color: AppTheme.inkMuted,
        ),
      ),
    );
  }

  Widget _pieLista(PagedResult<AuditoriaEvento> resultado) {
    final total = resultado.total;
    final paginas = resultado.totalPages < 1 ? 1 : resultado.totalPages;

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        children: [
          if (resultado.hasMore)
            OutlinedButton.icon(
              onPressed: _cargandoMas ? null : _cargarMas,
              icon: _cargandoMas
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.expand_more_rounded),
              label: Text(_cargandoMas ? 'Cargando…' : 'Cargar más eventos'),
            )
          else
            Text(
              'Fin del historial',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppTheme.inkMuted),
            ),
          const SizedBox(height: 6),
          Text(
            'Página ${resultado.page} de $paginas · $total '
            '${total == 1 ? 'evento' : 'eventos'}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppTheme.inkMuted),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Inspector del registro
// -----------------------------------------------------------------------------

class _InspectorPanel extends StatelessWidget {
  const _InspectorPanel({
    required this.evento,
    required this.eventos,
    this.onClose,
  });

  final AuditoriaEvento evento;
  final List<AuditoriaEvento> eventos;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final estado = _estadoDe(evento);
    final departamento = _departamentoDe(evento);
    final datos = evento.datosCompletos;
    final motivo = _motivoDe(evento);
    final delRegistro = eventos
        .where(
          (e) =>
              e.entidad == evento.entidad && e.registroId == evento.registroId,
        )
        .length;
    final delActor = evento.idUsuarioActor == null
        ? 0
        : eventos
              .where((e) => e.idUsuarioActor == evento.idUsuarioActor)
              .length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Inspector del registro',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.ink,
                ),
              ),
            ),
            if (onClose != null)
              IconButton(
                tooltip: 'Cerrar',
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded),
              ),
          ],
        ),
        const SizedBox(height: 4),
        _ResumenInspector(evento: evento, estado: estado),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Datos del actor',
          icon: Icons.person_outline_rounded,
          child: Column(
            children: [
              InfoRow(label: 'Nombre', value: evento.actor),
              InfoRow(label: 'Rol', value: evento.rolMostrado),
              if (evento.idUsuarioActor != null)
                InfoRow(
                  label: 'ID de usuario',
                  value: evento.idUsuarioActor.toString(),
                ),
              if (departamento != null && departamento.trim().isNotEmpty)
                InfoRow(label: 'Departamento', value: departamento),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Detalles de la operación',
          icon: Icons.fact_check_outlined,
          child: Column(
            children: [
              InfoRow(label: 'Entidad', value: evento.entidad),
              InfoRow(label: 'Registro', value: evento.referencia),
              InfoRow(
                label: 'Acción',
                value: AuditoriaEvento.accionLabel(evento.accion),
              ),
              InfoRow(label: 'Evento', value: '#${evento.idAuditoria}'),
              InfoRow(
                label: 'Fecha y hora',
                value: formatFechaSegundos(evento.fechaEvento),
              ),
              if (datos.isNotEmpty) ...[
                const Divider(height: 22),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'CAMPOS DEL REGISTRO',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      letterSpacing: 0.6,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.inkMuted,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                for (final dato in datos)
                  InfoRow(label: dato.key, value: dato.value),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Historial y motivo',
          icon: Icons.history_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (motivo != null && motivo.trim().isNotEmpty)
                InfoRow(label: 'Motivo / observación', value: motivo),
              InfoRow(
                label: 'Eventos del registro',
                value: '$delRegistro en la vista actual',
              ),
              if (evento.idUsuarioActor != null)
                InfoRow(
                  label: 'Eventos del actor',
                  value: '$delActor en la vista actual',
                ),
              const SizedBox(height: 4),
              const Text(
                'La bitácora es de solo lectura: cada evento conserva la fecha, '
                'el actor y los datos capturados en el momento de la operación.',
                style: TextStyle(fontSize: 12, color: AppTheme.inkMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ResumenInspector extends StatelessWidget {
  const _ResumenInspector({required this.evento, required this.estado});

  final AuditoriaEvento evento;
  final _EstadoEvento estado;

  @override
  Widget build(BuildContext context) {
    final color = _colorEstado(evento);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.scaffoldBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(_iconoEvento(evento), color: color, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AuditoriaEvento.accionLabel(evento.accion),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${evento.entidad} · ${evento.referencia}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppTheme.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _EtiquetaEstado(estado: estado),
              Text(
                formatFechaSegundos(evento.fechaEvento),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppTheme.inkMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Piezas de la linea de tiempo
// -----------------------------------------------------------------------------

class _ItemLinea extends StatelessWidget {
  const _ItemLinea({
    required this.evento,
    required this.seleccionado,
    required this.esUltimo,
    required this.onTap,
  });

  final AuditoriaEvento evento;
  final bool seleccionado;
  final bool esUltimo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = _colorEstado(evento);
    final estado = _estadoDe(evento);
    final departamento = _departamentoDe(evento);
    final detalle = _detalleBreve(evento);
    final hora = formatHora(evento.fechaEvento);
    final estrecho = MediaQuery.sizeOf(context).width < 420;
    final anchoHora = estrecho ? 58.0 : 72.0;

    return Stack(
      children: [
        // Riel vertical que une los eventos del mismo dia.
        Positioned(
          left: anchoHora - 6,
          top: 0,
          bottom: esUltimo ? null : 0,
          child: SizedBox(
            width: 2,
            height: esUltimo ? 32 : null,
            child: const ColoredBox(color: AppTheme.border),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: anchoHora,
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        hora,
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.inkMuted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.only(right: 1),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: seleccionado ? color : Colors.white,
                        border: Border.all(color: color, width: 2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(width: estrecho ? 6 : 8),
            Expanded(
              child: Card(
                margin: const EdgeInsets.only(bottom: 8),
                clipBehavior: Clip.antiAlias,
                color: seleccionado ? const Color(0xFFF1F7FA) : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: seleccionado ? AppTheme.primary : AppTheme.border,
                    width: seleccionado ? 1.4 : 1,
                  ),
                ),
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              AuditoriaEvento.accionLabel(evento.accion),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.ink,
                              ),
                            ),
                            _EtiquetaEstado(estado: estado),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${evento.entidad} · ${evento.referencia}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppTheme.inkMuted),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.person_outline_rounded,
                                  size: 14,
                                  color: AppTheme.inkMuted,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    evento.actor,
                                    maxLines: 2,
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
                            _RolPill(rol: evento.rolMostrado),
                          ],
                        ),
                        if (departamento != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Depto. $departamento',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.inkMuted,
                            ),
                          ),
                        ],
                        const SizedBox(height: 5),
                        Text(
                          detalle,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppTheme.inkMuted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _RolPill extends StatelessWidget {
  const _RolPill({required this.rol});

  final String rol;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppTheme.surfaceSubtle,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.border),
      ),
      child: Text(
        rol,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppTheme.primary,
        ),
      ),
    );
  }
}

class _EtiquetaEstado extends StatelessWidget {
  const _EtiquetaEstado({required this.estado});

  final _EstadoEvento estado;

  @override
  Widget build(BuildContext context) {
    final color = _colorEstadoEnum(estado);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Text(
        _estadoLabel(estado),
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

// -----------------------------------------------------------------------------
// Agrupacion y utilidades de presentacion
// -----------------------------------------------------------------------------

class _GrupoLinea {
  _GrupoLinea(this.fecha, this.eventos);

  final DateTime fecha;
  final List<AuditoriaEvento> eventos;
}

List<_GrupoLinea> _agrupar(List<AuditoriaEvento> eventos) {
  final grupos = <_GrupoLinea>[];
  for (final evento in eventos) {
    final fecha =
        DateTime.tryParse(evento.fechaEvento) ??
        DateTime.fromMillisecondsSinceEpoch(0);
    final dia = DateTime(fecha.year, fecha.month, fecha.day);
    if (grupos.isNotEmpty && _mismoDia(grupos.last.fecha, dia)) {
      grupos.last.eventos.add(evento);
    } else {
      grupos.add(_GrupoLinea(dia, [evento]));
    }
  }
  return grupos;
}

bool _mismoDia(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _etiquetaFecha(DateTime fecha) {
  if (fecha.year <= 1970) return 'SIN FECHA';
  final hoy = DateTime.now();
  final diaHoy = DateTime(hoy.year, hoy.month, hoy.day);
  final diferencia = diaHoy.difference(fecha).inDays;
  final corta = _fechaCorta(fecha);
  if (diferencia == 0) return 'HOY · $corta';
  if (diferencia == 1) return 'AYER · $corta';
  return '${_diasSemana[fecha.weekday - 1].toUpperCase()} · $corta';
}

const _diasSemana = <String>[
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];

String _dos(int valor) => valor.toString().padLeft(2, '0');

String _fechaCorta(DateTime fecha) =>
    '${_dos(fecha.day)}/${_dos(fecha.month)}/${fecha.year}';

String _fechaCortaCorta(DateTime fecha) =>
    '${_dos(fecha.day)}/${_dos(fecha.month)}/${_dos(fecha.year % 100)}';

enum _EstadoEvento { exitoso, modificado, eliminacion }

_EstadoEvento _estadoDe(AuditoriaEvento evento) {
  if (evento.esEliminacion || evento.accion == 'BAJA') {
    return _EstadoEvento.eliminacion;
  }
  return switch (evento.accion) {
    'CREAR' ||
    'CERRAR' ||
    'ASIGNAR' ||
    'INICIAR_SESION' ||
    'CERRAR_SESION' ||
    'RESPONDER_ENCUESTA' ||
    'EXPORTAR_EMPLEADOS_PDF' ||
    'EXPORTAR_EMPLEADOS_XLSX' ||
    'EXPORTAR_REPORTES_PDF' ||
    'EXPORTAR_REPORTES_XLSX' => _EstadoEvento.exitoso,
    _ => _EstadoEvento.modificado,
  };
}

String _estadoLabel(_EstadoEvento estado) => switch (estado) {
  _EstadoEvento.exitoso => 'Exitoso',
  _EstadoEvento.modificado => 'Modificado',
  _EstadoEvento.eliminacion => 'Eliminación',
};

Color _colorEstadoEnum(_EstadoEvento estado) => switch (estado) {
  _EstadoEvento.exitoso => AppTheme.accentTeal,
  _EstadoEvento.modificado => AppTheme.primary,
  _EstadoEvento.eliminacion => AppTheme.danger,
};

Color _colorEstado(AuditoriaEvento evento) =>
    _colorEstadoEnum(_estadoDe(evento));

IconData _iconoEvento(AuditoriaEvento evento) {
  return switch (evento.accion) {
    'ELIMINAR' => Icons.delete_outline_rounded,
    'BAJA' => Icons.block_outlined,
    'CREAR' => Icons.add_circle_outline_rounded,
    'CERRAR' => Icons.lock_outline_rounded,
    'ASIGNAR' => Icons.assignment_ind_outlined,
    'CAMBIAR_ESTADO' => Icons.sync_alt_rounded,
    'CAMBIAR_ROL' => Icons.manage_accounts_outlined,
    'AGREGAR_NOTA' => Icons.sticky_note_2_outlined,
    'AGREGAR_ADJUNTO' => Icons.attach_file_rounded,
    'RESPONDER_ENCUESTA' => Icons.reviews_outlined,
    'INICIAR_SESION' => Icons.login_rounded,
    'CERRAR_SESION' => Icons.logout_rounded,
    'CAMBIAR_CONTRASENA' => Icons.lock_reset_rounded,
    'ACTUALIZAR_PERFIL' => Icons.person_outline_rounded,
    'EXPORTAR_EMPLEADOS_PDF' ||
    'EXPORTAR_EMPLEADOS_XLSX' ||
    'EXPORTAR_REPORTES_PDF' ||
    'EXPORTAR_REPORTES_XLSX' => Icons.file_download_outlined,
    _ => Icons.edit_note_outlined,
  };
}

/// Departamento o centro de costo cuando el snapshot del evento lo incluye.
String? _departamentoDe(AuditoriaEvento evento) {
  for (final dato in evento.datosCompletos) {
    final clave = dato.key.toLowerCase();
    if (clave.contains('departamento') ||
        clave.contains('centro de costo') ||
        clave == 'área' ||
        clave == 'area') {
      final valor = dato.value.trim();
      if (valor.isNotEmpty) return valor;
    }
  }
  return null;
}

String? _motivoDe(AuditoriaEvento evento) {
  for (final dato in evento.datosCompletos) {
    final clave = dato.key.toLowerCase();
    if (clave == 'motivo' || clave == 'observación' || clave == 'observacion') {
      final valor = dato.value.trim();
      if (valor.isNotEmpty) return valor;
    }
  }
  return null;
}

/// Resumen de una linea para la tarjeta de la linea de tiempo.
String _detalleBreve(AuditoriaEvento evento) {
  final datos = evento.datosPrincipales;
  const prioridad = <String>[
    'Asunto',
    'Detalle',
    'Nombre',
    'Estado nuevo',
    'Estado',
    'Observación',
    'Motivo',
    'Folio',
  ];

  MapEntry<String, String>? elegido;
  for (final clave in prioridad) {
    for (final dato in datos) {
      if (dato.key == clave) {
        elegido = dato;
        break;
      }
    }
    if (elegido != null) break;
  }
  elegido ??= datos.isNotEmpty ? datos.first : null;
  if (elegido != null) return '${elegido.key}: ${elegido.value}';

  final texto = evento.resumenDatos.trim();
  if (texto.isEmpty || texto == 'null') return 'Sin detalle adicional';
  return texto.length > 90 ? '${texto.substring(0, 90)}…' : texto;
}
