import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/paged_result.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../notifications/presentation/widgets/notifications_bell.dart';
import '../../domain/entities/auditoria_evento.dart';
import '../../domain/repositories/auditoria_repository.dart';
import '../providers/auditoria_provider.dart';

/// Historial global de altas, cambios y eliminaciones. Solo ADMIN_IT.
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
  ];

  static const _acciones = <String>[
    'ELIMINAR',
    'CREAR',
    'ACTUALIZAR',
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
  ];

  static const _roles = <String>['ADMIN_IT', 'TECNICO_IT', 'SOLICITANTE'];

  final _searchController = TextEditingController();
  final _actorController = TextEditingController();
  Timer? _debounce;

  String? _entidad;
  String? _accion;
  String? _rol;
  DateTime? _desde;
  DateTime? _hasta;
  bool _soloEliminaciones = false;
  bool _cargandoMas = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyFilters());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _actorController.dispose();
    super.dispose();
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _applyFilters);
  }

  void _applyFilters() {
    final idActor = int.tryParse(_actorController.text.trim());
    ref.read(auditoriaProvider.notifier).applyFilters(
          FiltrosAuditoria(
            search: _searchController.text.trim().isEmpty
                ? null
                : _searchController.text.trim(),
            entidad: _entidad,
            accion: _accion,
            rol: _rol,
            idUsuarioActor:
                idActor != null && idActor > 0 ? idActor.toString() : null,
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
    _actorController.clear();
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

  @override
  Widget build(BuildContext context) {
    final auditoria = ref.watch(auditoriaProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final ancho = MediaQuery.sizeOf(context).width;
    final anchoCampo = ancho < 600
        ? ((ancho - 66) / 2).clamp(132.0, 190.0).toDouble()
        : 175.0;

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Image.asset(
            'assets/images/imagenTicket.png',
            width: 30,
            height: 30,
            fit: BoxFit.contain,
          ),
        ),
        title: const Text('Auditoría'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: () => ref.read(auditoriaProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded),
          ),
          const NotificationsBell(),
        ],
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: _onSearch,
                    decoration: const InputDecoration(
                      hintText: 'Buscar por actor o dato del registro',
                      prefixIcon: Icon(Icons.search_rounded),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _dropdown(
                        width: anchoCampo,
                        label: 'Entidad',
                        value: _entidad,
                        items: _entidades,
                        onChanged: (value) {
                          setState(() => _entidad = value);
                          _applyFilters();
                        },
                      ),
                      _dropdown(
                        width: anchoCampo,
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
                        width: anchoCampo,
                        label: 'Rol',
                        value: _rol,
                        items: _roles,
                        etiqueta: AuditoriaEvento.rolLabel,
                        onChanged: (value) {
                          setState(() => _rol = value);
                          _applyFilters();
                        },
                      ),
                      SizedBox(
                        width: anchoCampo,
                        child: TextField(
                          controller: _actorController,
                          keyboardType: TextInputType.number,
                          onSubmitted: (_) => _applyFilters(),
                          decoration: const InputDecoration(
                            labelText: 'ID actor',
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _elegirFecha(desde: true),
                        icon: const Icon(Icons.event_available_outlined, size: 18),
                        label: Text(
                          _desde == null
                              ? 'Desde'
                              : 'Desde ${formatFechaCorta(_desde!.toIso8601String())}',
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _elegirFecha(desde: false),
                        icon: const Icon(Icons.event_busy_outlined, size: 18),
                        label: Text(
                          _hasta == null
                              ? 'Hasta'
                              : 'Hasta ${formatFechaCorta(_hasta!.toIso8601String())}',
                        ),
                      ),
                      FilterChip(
                        label: const Text('Solo eliminaciones'),
                        selected: _soloEliminaciones,
                        onSelected: (value) {
                          setState(() => _soloEliminaciones = value);
                          _applyFilters();
                        },
                      ),
                      TextButton.icon(
                        onPressed: _limpiar,
                        icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                        label: const Text('Limpiar'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: auditoria.when(
              loading: () => const AppLoadingView(
                message: 'Cargando historial de auditoría...',
              ),
              error: (error, _) => AppErrorView(
                message: error.toString(),
                onRetry: () => ref.read(auditoriaProvider.notifier).refresh(),
              ),
              data: (resultado) {
                if (resultado.data.isEmpty) {
                  return const EmptyState(
                    title: 'Sin eventos de auditoría',
                    message:
                        'No se encontraron acciones con los filtros actuales.',
                    icon: Icons.history_toggle_off_outlined,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => ref.read(auditoriaProvider.notifier).refresh(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: resultado.data.length + 1,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      if (index == resultado.data.length) {
                        return _pieLista(resultado, colorScheme);
                      }
                      return _eventoCard(resultado.data[index], colorScheme);
                    },
                  ),
                );
              },
            ),
          ),
        ],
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
    return SizedBox(
      width: width,
      child: DropdownButtonFormField<String?>(
        initialValue: value,
        isExpanded: true,
        isDense: true,
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        ),
        items: [
          const DropdownMenuItem<String?>(
            value: null,
            child: Text('Todos', overflow: TextOverflow.ellipsis),
          ),
          for (final item in items)
            DropdownMenuItem<String?>(
              value: item,
              child: Text(
                etiqueta?.call(item) ?? item,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: onChanged,
      ),
    );
  }

  Widget _eventoCard(AuditoriaEvento evento, ColorScheme colorScheme) {
    final eliminacion = evento.esEliminacion;
    final color = eliminacion ? colorScheme.error : colorScheme.primary;
    final datos = evento.datosPrincipales;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.12),
                  child: Icon(
                    eliminacion
                        ? Icons.delete_outline_rounded
                        : Icons.edit_note_outlined,
                    color: color,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AuditoriaEvento.accionLabel(evento.accion),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${evento.entidad} · Registro #${evento.registroId}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                Chip(
                  label: Text(
                    formatFecha(evento.fechaEvento),
                    style: const TextStyle(fontSize: 11),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _datoChip(Icons.person_outline_rounded, 'Quién: ${evento.actor}'),
                _datoChip(Icons.badge_outlined, 'Rol: ${evento.rolMostrado}'),
              ],
            ),
            if (datos.isNotEmpty) ...[
              const Divider(height: 20),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final dato in datos)
                    _datoChip(Icons.data_object_outlined, '${dato.key}: ${dato.value}'),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _datoChip(IconData icon, String texto) {
    final ancho = MediaQuery.sizeOf(context).width;
    final maxChip = ancho < 600 ? ancho - 80.0 : 320.0;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxChip),
      child: InputChip(
        avatar: Icon(icon, size: 15),
        label: Text(
          texto,
          style: const TextStyle(fontSize: 12),
          overflow: TextOverflow.ellipsis,
        ),
        visualDensity: VisualDensity.compact,
        onPressed: null,
      ),
    );
  }

  Widget _pieLista(
    PagedResult<AuditoriaEvento> resultado,
    ColorScheme colorScheme,
  ) {
    final total = resultado.total;
    final tieneMas = resultado.hasMore;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: tieneMas
            ? FilledButton.tonalIcon(
                onPressed: _cargandoMas ? null : _cargarMas,
                icon: _cargandoMas
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.expand_more_rounded),
                label: Text(_cargandoMas ? 'Cargando...' : 'Cargar más'),
              )
            : Text(
                'Mostrando $total ${total == 1 ? 'evento' : 'eventos'}',
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
      ),
    );
  }
}
