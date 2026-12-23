import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/export/export_action.dart';
import '../../../../core/models/ticket_catalog.dart';
import '../../../../core/providers/catalogs_provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../employees/domain/entities/empleado.dart';
import '../../../employees/presentation/providers/empleados_provider.dart';
import '../../../notifications/presentation/widgets/notifications_bell.dart';
import '../../../tickets/presentation/widgets/system_activity_banner.dart';
import '../../data/services/asset_export_document.dart';
import '../../domain/entities/equipo.dart';
import '../providers/assets_provider.dart';

class AssetsPage extends ConsumerStatefulWidget {
  const AssetsPage({super.key});

  @override
  ConsumerState<AssetsPage> createState() => _AssetsPageState();
}

class _AssetsPageState extends ConsumerState<AssetsPage> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      ref.read(assetsProvider.notifier).search(value);
    });
  }

  IconData _iconFor(String categoria) {
    switch (categoria.toLowerCase()) {
      case 'pc':
        return Icons.computer_rounded;
      case 'impresora':
        return Icons.print_rounded;
      case 'switch':
        return Icons.router_rounded;
      case 'servidor':
        return Icons.dns_rounded;
      case 'bascula':
        return Icons.scale_rounded;
      default:
        return Icons.devices_other_rounded;
    }
  }

  Color _statusColor(String estado) {
    switch (estado) {
      case 'OPERATIVO':
        return const Color(0xFF2E7D32);
      case 'EN_MANTENIMIENTO':
        return const Color(0xFFEF6C00);
      case 'DE_BAJA':
      case 'FUERA_DE_SERVICIO':
        return AppTheme.danger;
      default:
        return const Color(0xFF546E7A);
    }
  }

  String _statusLabel(String estado) {
    switch (estado) {
      case 'OPERATIVO':
        return 'Operativo';
      case 'EN_MANTENIMIENTO':
        return 'En mantenimiento';
      case 'DE_BAJA':
        return 'De baja';
      case 'FUERA_DE_SERVICIO':
        return 'Fuera de servicio';
      default:
        return estado;
    }
  }

  @override
  Widget build(BuildContext context) {
    final assets = ref.watch(assetsProvider);
    final departamentos = ref.watch(departamentosProvider);
    final user = ref.watch(authProvider).user;
    final isAdmin = user?.isAdmin ?? false;
    final idDepartamento = ref.read(assetsProvider.notifier).idDepartamento;
    final administracionSeleccionada =
        idDepartamento != null &&
        departamentos.value?.any(
              (d) => d.idDepartamento == idDepartamento && d.esAdministracion,
            ) ==
            true;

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
        title: const Text('Equipos'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ExportMenuButton(
              compact: MediaQuery.sizeOf(context).width < 720,
              onPressed: () async {
                final equipos = ref.read(assetsProvider).value ?? const <Equipo>[];
                final nombreDepto = departamentos.value
                    ?.where((d) => d.idDepartamento == idDepartamento)
                    .firstOrNull
                    ?.nombreDepartamento;
                await showExportDialog(
                  context: context,
                  buildDocument: (_) async => buildAssetsExportDocument(
                    equipos: equipos,
                    generatedBy: user?.nombreCompleto,
                    department: nombreDepto,
                    filtroResumen: _searchController.text.trim().isEmpty
                        ? null
                        : 'Búsqueda: ${_searchController.text.trim()}',
                  ),
                );
              },
            ),
          ),
          if (!isAdmin)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Chip(
                visualDensity: VisualDensity.compact,
                avatar: const Icon(Icons.lock_outline_rounded, size: 16),
                label: const Text('Solo lectura'),
              ),
            ),
          AppHeaderActionButton(
            tooltip: 'Actualizar',
            onPressed: () => ref.read(assetsProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded, size: 21),
          ),
          const NotificationsBell(),
        ],
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _showCreateDialog(
                context,
                departamentos.value ?? const [],
                assets.value ?? const [],
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Equipo'),
            )
          : null,
      // En pantallas angostas el reloj global ocupa la esquina inferior
      // derecha; el FAB se mueve a la izquierda para no quedar debajo.
      floatingActionButtonLocation: MediaQuery.sizeOf(context).width < 900
          ? FloatingActionButtonLocation.startFloat
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearch,
                    decoration: const InputDecoration(
                      hintText: 'Buscar por codigo, nombre, serie o marca',
                      prefixIcon: Icon(Icons.search_rounded),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  // DropdownButton usa isExpanded, por lo que necesita un
                  // ancho acotado tambien en pantallas anchas (web/escritorio).
                  width: MediaQuery.sizeOf(context).width < 600 ? 130 : 200,
                  child: departamentos.when(
                    data: (items) => DropdownButton<int?>(
                      isExpanded: true,
                      value:
                          items.any((d) => d.idDepartamento == idDepartamento)
                          ? idDepartamento
                          : null,
                      hint: const Text('Depto.'),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Todos'),
                        ),
                        ...items.map(
                          (d) => DropdownMenuItem<int?>(
                            value: d.idDepartamento,
                            child: Text(
                              d.nombreDepartamento,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (value) => ref
                          .read(assetsProvider.notifier)
                          .filterByDepartment(value),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
          ),
          if (administracionSeleccionada)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: SystemActivityBanner(administracion: true, compact: true),
            ),
          Expanded(
            child: assets.when(
              loading: () =>
                  const AppLoadingView(message: 'Cargando equipos...'),
              error: (error, _) => AppErrorView(
                message: error.toString(),
                onRetry: () => ref.read(assetsProvider.notifier).refresh(),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const EmptyState(
                    title: 'Sin equipos registrados',
                    message:
                        'No se encontraron equipos con los filtros actuales.',
                    icon: Icons.devices_other_rounded,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => ref.read(assetsProvider.notifier).refresh(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final equipo = items[index];
                      return Card(
                        child: ListTile(
                          onTap: () => _showDetailDialog(context, equipo),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .primaryContainer,
                            child: Icon(
                              _iconFor(equipo.categoria),
                              color: Theme.of(context)
                                  .colorScheme
                                  .onPrimaryContainer,
                            ),
                          ),
                          title: Text(
                            equipo.nombreEquipo,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                '${equipo.codigoActivo} · ${equipo.descripcionTecnica}',
                              ),
                              const SizedBox(height: 2),
                              Text('Departamento: ${equipo.departamento}'),
                              if (equipo.empleadoResponsable != null)
                                Text(
                                  'Responsable: ${equipo.empleadoResponsable} · ${equipo.areaCentroCostoResponsable ?? 'Sin centro de costo'}',
                                ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isAdmin) ...[
                                IconButton(
                                  tooltip: 'Editar equipo',
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 20,
                                  ),
                                  onPressed: () => _showCreateDialog(
                                    context,
                                    departamentos.value ?? const [],
                                    assets.value ?? const [],
                                    editing: equipo,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Dar de baja',
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 20,
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                  onPressed: () =>
                                      _confirmDelete(context, equipo),
                                ),
                              ],
                              _statusChip(context, equipo),
                            ],
                          ),
                        ),
                      );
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

  Widget _statusChip(BuildContext context, Equipo equipo) {
    final color = _statusColor(equipo.estadoOperativo);
    final esAlerta = color == AppTheme.danger;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: esAlerta ? AppTheme.dangerSoft : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: esAlerta ? Border.all(color: AppTheme.dangerBorder) : null,
      ),
      child: Text(
        _statusLabel(equipo.estadoOperativo),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Future<void> _showCreateDialog(
    BuildContext context,
    List<Departamento> departamentos,
    List<Equipo> equipos, {
    Equipo? editing,
  }) async {
    final formKey = GlobalKey<FormState>();
    var codigoSugerido = '';
    if (editing == null) {
      var equiposDisponibles = equipos;
      try {
        final resultado = await ref
            .read(assetsRepositoryProvider)
            .list(limit: 100);
        equiposDisponibles = resultado.data;
      } catch (_) {
        equiposDisponibles = equipos;
      }
      codigoSugerido = siguienteCodigoEquipo(
        equiposDisponibles.map((equipo) => equipo.codigoActivo),
      );
    }
    List<Empleado> empleados = const <Empleado>[];
    try {
      empleados = await ref.read(empleadosActivosProvider.future);
    } catch (_) {
      // El catalogo es opcional al crear/editar un equipo.
    }
    if (!context.mounted) return;
    final categorias =
        ref.read(ticketCatalogProvider).value?.activeCategoriasEquipo ??
        const <NamedCatalogOption>[];
    String? categoriaSeleccionada =
        editing?.categoria ?? categorias.firstOrNull?.nombre;
    if (categoriaSeleccionada != null &&
        !categorias.any((item) => item.nombre == categoriaSeleccionada)) {
      categoriaSeleccionada = null;
    }
    final codigo = TextEditingController(
      text: editing?.codigoActivo ?? codigoSugerido,
    );
    final nombre = TextEditingController(text: editing?.nombreEquipo ?? '');
    final marca = TextEditingController(text: editing?.marca ?? '');
    final modelo = TextEditingController(text: editing?.modelo ?? '');
    final serie = TextEditingController(text: editing?.serie ?? '');
    int? idDepartamento =
        editing?.idDepartamento ??
        (departamentos.isNotEmpty ? departamentos.first.idDepartamento : null);
    int? idEmpleadoResponsable = editing?.idEmpleadoResponsable;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(editing == null ? 'Nuevo equipo' : 'Editar equipo'),
              content: SizedBox(
                width: responsiveDialogWidth(dialogContext),
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          controller: codigo,
                          decoration: const InputDecoration(
                            labelText: 'Codigo de activo *',
                            helperText: 'Consecutivo sugerido; puede editarlo',
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Requerido'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: nombre,
                          decoration: const InputDecoration(
                            labelText: 'Nombre del equipo *',
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Requerido'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: categoriaSeleccionada,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Categoria *',
                          ),
                          items: [
                            for (final item in categorias)
                              DropdownMenuItem<String>(
                                value: item.nombre,
                                child: Text(
                                  item.nombre,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (value) =>
                              setState(() => categoriaSeleccionada = value),
                          validator: (value) =>
                              value == null ? 'Requerido' : null,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: marca,
                                decoration: const InputDecoration(
                                  labelText: 'Marca',
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: modelo,
                                decoration: const InputDecoration(
                                  labelText: 'Modelo',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: serie,
                          decoration: const InputDecoration(labelText: 'Serie'),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          initialValue: idDepartamento,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Departamento *',
                          ),
                          items: departamentos
                              .map(
                                (d) => DropdownMenuItem(
                                  value: d.idDepartamento,
                                  child: Text(
                                    d.nombreDepartamento,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              setState(() => idDepartamento = value),
                          validator: (value) =>
                              value == null ? 'Requerido' : null,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int?>(
                          initialValue: idEmpleadoResponsable,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Empleado responsable',
                            helperText:
                                empleados
                                        .where(
                                          (e) =>
                                              e.idEmpleado ==
                                              idEmpleadoResponsable,
                                        )
                                        .isEmpty ||
                                    idEmpleadoResponsable == null
                                ? 'Opcional · se guarda el centro de costo'
                                : 'Centro de costo: ${empleados.firstWhere((e) => e.idEmpleado == idEmpleadoResponsable).areaCentroCosto}',
                          ),
                          items: [
                            const DropdownMenuItem<int?>(
                              value: null,
                              child: Text('Sin asignar'),
                            ),
                            ...empleados.map(
                              (empleado) => DropdownMenuItem<int?>(
                                value: empleado.idEmpleado,
                                child: Text(
                                  '${empleado.nombre} · ${empleado.areaCentroCosto}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (value) =>
                              setState(() => idEmpleadoResponsable = value),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    try {
                      final payload = <String, dynamic>{
                        'codigo_activo': codigo.text.trim(),
                        'nombre_equipo': nombre.text.trim(),
                        'categoria': categoriaSeleccionada,
                        'marca': marca.text.trim(),
                        'modelo': modelo.text.trim(),
                        'serie': serie.text.trim(),
                        'id_departamento': idDepartamento,
                        'id_empleado_responsable': idEmpleadoResponsable,
                      };
                      if (editing == null) {
                        await ref.read(assetsProvider.notifier).create(payload);
                      } else {
                        await ref
                            .read(assetsProvider.notifier)
                            .updateAsset(editing.idEquipo, payload);
                      }
                      if (dialogContext.mounted) {
                        Navigator.of(dialogContext).pop();
                      }
                      if (context.mounted) {
                        showAppSnackBar(
                          context,
                          editing == null
                              ? 'Equipo registrado correctamente'
                              : 'Equipo actualizado correctamente',
                        );
                      }
                    } catch (error) {
                      if (context.mounted) {
                        showAppSnackBar(context, error.toString(), error: true);
                      }
                    }
                  },
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );

    disposeDialogControllers([codigo, nombre, marca, modelo, serie]);
  }

  Future<void> _confirmDelete(BuildContext context, Equipo equipo) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Dar de baja equipo'),
        content: Text(
          '¿Deseas dar de baja "${equipo.nombreEquipo}"? El equipo dejara de estar disponible para nuevos tickets.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Dar de baja'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(assetsProvider.notifier).deleteAsset(equipo.idEquipo);
      if (context.mounted) {
        showAppSnackBar(context, 'Equipo dado de baja correctamente');
      }
    } catch (error) {
      if (context.mounted) {
        showAppSnackBar(context, error.toString(), error: true);
      }
    }
  }

  Future<void> _showDetailDialog(BuildContext context, Equipo equipo) async {
    late final Equipo ficha;
    late final List<EquipoHistorial> historial;
    try {
      final results = await Future.wait([
        ref.read(assetDetailProvider(equipo.idEquipo).future),
        ref.read(assetHistoryProvider(equipo.idEquipo).future),
      ]);
      ficha = results[0] as Equipo;
      historial = (results[1] as List).cast<EquipoHistorial>();
    } catch (error) {
      if (context.mounted) {
        showAppSnackBar(context, error.toString(), error: true);
      }
      return;
    }
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(ficha.nombreEquipo),
        content: SizedBox(
          width: responsiveDialogWidth(dialogContext),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InfoRow(
                  label: 'Codigo',
                  value: ficha.codigoActivo,
                  icon: Icons.qr_code_rounded,
                ),
                InfoRow(
                  label: 'Categoria',
                  value: ficha.categoria,
                  icon: Icons.category_outlined,
                ),
                InfoRow(
                  label: 'Marca/Modelo',
                  value: ficha.descripcionTecnica,
                  icon: Icons.build_outlined,
                ),
                InfoRow(
                  label: 'Serie',
                  value: ficha.serie ?? 'No registrada',
                  icon: Icons.numbers_rounded,
                ),
                InfoRow(
                  label: 'Departamento',
                  value: ficha.departamento,
                  icon: Icons.apartment_rounded,
                ),
                InfoRow(
                  label: 'Estado',
                  value: _statusLabel(ficha.estadoOperativo),
                  icon: Icons.info_outline_rounded,
                ),
                InfoRow(
                  label: 'Fecha de ingreso',
                  value: formatFecha(ficha.fechaIngreso),
                  icon: Icons.event_outlined,
                ),
                const Divider(),
                Text(
                  'Historial de tickets',
                  style: Theme.of(dialogContext).textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                if (historial.isEmpty)
                  const Text('Sin tickets registrados para este equipo.')
                else
                  for (final item in historial)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${item.codigoTicket} · ${item.asunto}'),
                      subtitle: Text(
                        '${item.estado} · ${formatFecha(item.fechaCreacion)}',
                      ),
                    ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }
}
