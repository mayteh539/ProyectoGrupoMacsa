import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/report_downloader.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../audit/presentation/providers/auditoria_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/presentation/widgets/notifications_bell.dart';
import '../../domain/entities/empleado.dart';
import '../providers/empleados_provider.dart';

/// Maestro de empleados: Nombre, puesto y Area/Centro de costo.
///
/// Ademas de la informacion base, marca al equipo de IT. Esa distincion es la
/// que permite crear usuarios con rol de IT y asignarles tickets.
class EmpleadosPage extends ConsumerStatefulWidget {
  const EmpleadosPage({super.key});

  @override
  ConsumerState<EmpleadosPage> createState() => _EmpleadosPageState();
}

class _EmpleadosPageState extends ConsumerState<EmpleadosPage> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  String _tipo = 'todos';
  String _estado = 'activos';
  bool _exportando = false;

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
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      ref.read(empleadosProvider.notifier).search(value);
    });
  }

  void _applyFilters() {
    ref
        .read(empleadosProvider.notifier)
        .filter(
          soloIt: _tipo == 'todos' ? null : _tipo == 'it',
          activo: _estado == 'todos' ? null : _estado == 'activos',
        );
  }

  String _dosDigitos(int valor) => valor.toString().padLeft(2, '0');

  String _stamp() {
    final now = DateTime.now();
    return '${now.year}${_dosDigitos(now.month)}${_dosDigitos(now.day)}'
        '_${_dosDigitos(now.hour)}${_dosDigitos(now.minute)}'
        '${_dosDigitos(now.second)}';
  }

  void _mostrarSelectorExportacion() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Exportar lista',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF191C1E),
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Selecciona el formato de descarga',
                style: TextStyle(fontSize: 12.5, color: AppTheme.secondary),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
                  child: const Icon(
                    Icons.picture_as_pdf_outlined,
                    color: AppTheme.primary,
                    size: 20,
                  ),
                ),
                title: const Text('Exportar en PDF'),
                subtitle: const Text(
                  'Reporte formal con fecha y filtros aplicados',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _exportarLista(EmpleadoExportFormat.pdf);
                },
              ),
              const SizedBox(height: 6),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
                  child: const Icon(
                    Icons.table_view_rounded,
                    color: AppTheme.primary,
                    size: 20,
                  ),
                ),
                title: const Text('Exportar en Excel (.xlsx)'),
                subtitle: const Text(
                  'Hoja de cálculo con los empleados visibles',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _exportarLista(EmpleadoExportFormat.xlsx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exportarLista(EmpleadoExportFormat formato) async {
    if (_exportando) return;
    setState(() => _exportando = true);

    try {
      final filtros = ref.read(empleadosProvider.notifier);
      final bytes = await ref
          .read(empleadosRepositoryProvider)
          .exportList(
            formato: formato,
            search: filtros.searchTerm,
            soloIt: filtros.soloIt,
            activo: filtros.activo,
          );
      final nombre = 'empleados_${_stamp()}.${formato.extension}';
      final destino = await saveReportBytes(
        bytes,
        nombre,
        mimeType: formato.mimeType,
      );

      // El evento ya quedó registrado en la API; refrescamos la vista de auditoría.
      ref.invalidate(auditoriaProvider);
      if (!mounted) return;
      showAppSnackBar(context, '$nombre · $destino');
    } catch (error) {
      if (mounted) {
        showAppSnackBar(
          context,
          'No se pudo exportar la lista: $error',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _exportando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final empleados = ref.watch(empleadosProvider);
    final catalogo = ref.watch(empleadosTodosProvider);
    final user = ref.watch(authProvider).user;
    final isAdmin = user?.puedeGestionarEmpleados ?? false;
    final compactoAppBar = MediaQuery.sizeOf(context).width < 720;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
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
          'Empleados',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF191C1E),
          ),
        ),
        actions: [
          if (isAdmin)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: compactoAppBar
                  ? IconButton(
                      tooltip: 'Nuevo empleado',
                      onPressed: () => _showCreateDialog(context),
                      icon: const Icon(Icons.add_rounded, size: 22),
                      style: IconButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(40, 40),
                        padding: EdgeInsets.zero,
                      ),
                    )
                  : FilledButton.icon(
                      onPressed: () => _showCreateDialog(context),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Nuevo empleado'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.all(Radius.circular(10)),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
            ),
          NotificationsBell(compact: compactoAppBar),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final escritorio = constraints.maxWidth >= 1000;

          return Column(
            children: [
              _Metrics(
                source: catalogo,
                fallback: empleados.value ?? const <Empleado>[],
              ),
              _Filters(
                searchController: _searchController,
                tipo: _tipo,
                estado: _estado,
                compacto: !escritorio,
                exportando: _exportando,
                onSearch: _onSearch,
                onTipo: (value) {
                  if (value == null) return;
                  setState(() => _tipo = value);
                  _applyFilters();
                },
                onEstado: (value) {
                  if (value == null) return;
                  setState(() => _estado = value);
                  _applyFilters();
                },
                onExportar: _mostrarSelectorExportacion,
              ),
              Expanded(
                child: empleados.when(
                  loading: () =>
                      const AppLoadingView(message: 'Cargando empleados...'),
                  error: (error, _) => AppErrorView(
                    message: error.toString(),
                    onRetry: () =>
                        ref.read(empleadosProvider.notifier).refresh(),
                  ),
                  data: (items) {
                    if (items.isEmpty) {
                      return const EmptyState(
                        title: 'Sin empleados registrados',
                        message: 'No se encontraron personas con los filtros actuales.',
                        icon: Icons.people_outline_rounded,
                      );
                    }

                    Future<void> recargar() =>
                        ref.read(empleadosProvider.notifier).refresh();

                    if (escritorio) {
                      return RefreshIndicator(
                        onRefresh: recargar,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 24),
                          child: _EmpleadosTable(
                            items: items,
                            isAdmin: isAdmin,
                            onEdit: (empleado) =>
                                _showCreateDialog(context, editing: empleado),
                            onDelete: (empleado) =>
                                _confirmDelete(context, empleado),
                          ),
                        ),
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: recargar,
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final empleado = items[index];
                          return _EmpleadoCard(
                            empleado: empleado,
                            isAdmin: isAdmin,
                            onEdit: (e) =>
                                _showCreateDialog(context, editing: e),
                            onDelete: (e) => _confirmDelete(context, e),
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

  Future<void> _showCreateDialog(
    BuildContext context, {
    Empleado? editing,
  }) async {
    final formKey = GlobalKey<FormState>();
    final nombre = TextEditingController(text: editing?.nombre ?? '');
    final puesto = TextEditingController(text: editing?.puesto ?? '');
    final area = TextEditingController(text: editing?.areaCentroCosto ?? '');
    final correo = TextEditingController(text: editing?.correo ?? '');
    final telefono = TextEditingController(text: editing?.telefono ?? '');
    var esIt = editing?.esPersonalIt ?? false;
    var activo = editing?.activo ?? true;

    final guardado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(
                editing == null ? 'Nuevo empleado' : 'Editar empleado',
              ),
              content: SizedBox(
                width: responsiveDialogWidth(dialogContext),
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          controller: nombre,
                          decoration: const InputDecoration(
                            labelText: 'Nombre *',
                          ),
                          validator: (value) =>
                              (value == null || value.trim().length < 3)
                              ? 'Escribe al menos 3 caracteres'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: puesto,
                          decoration: const InputDecoration(
                            labelText: 'Puesto *',
                          ),
                          validator: (value) =>
                              (value == null || value.trim().length < 2)
                              ? 'Escribe al menos 2 caracteres'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: area,
                          decoration: const InputDecoration(
                            labelText: 'Area / Centro de costo *',
                          ),
                          validator: (value) =>
                              (value == null || value.trim().length < 2)
                              ? 'Escribe al menos 2 caracteres'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: correo,
                          decoration: const InputDecoration(
                            labelText: 'Correo',
                          ),
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (text.isNotEmpty && !text.contains('@')) {
                              return 'Correo invalido';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: telefono,
                          decoration: const InputDecoration(
                            labelText: 'Telefono',
                          ),
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Pertenece al equipo de IT'),
                          subtitle: const Text(
                            'Solo IT puede tener roles de IT y recibir tickets.',
                          ),
                          value: esIt,
                          onChanged: (value) => setState(() => esIt = value),
                        ),
                        if (editing != null)
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Empleado activo'),
                            value: activo,
                            onChanged: (value) =>
                                setState(() => activo = value),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () {
                    if (formKey.currentState?.validate() ?? false) {
                      Navigator.of(dialogContext).pop(true);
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

    if (guardado != true) {
      disposeDialogControllers([nombre, puesto, area, correo, telefono]);
      return;
    }

    final payload = <String, dynamic>{
      'nombre': nombre.text.trim(),
      'puesto': puesto.text.trim(),
      'area_centro_costo': area.text.trim(),
      'es_personal_it': esIt,
    };
    if (correo.text.trim().isNotEmpty) payload['correo'] = correo.text.trim();
    if (telefono.text.trim().isNotEmpty) {
      payload['telefono'] = telefono.text.trim();
    }
    if (editing != null) payload['activo'] = activo;

    disposeDialogControllers([nombre, puesto, area, correo, telefono]);

    try {
      if (editing == null) {
        await ref.read(empleadosProvider.notifier).create(payload);
      } else {
        await ref
            .read(empleadosProvider.notifier)
            .updateEmpleado(editing.idEmpleado, payload);
      }
      ref.invalidate(empleadosParaUsuarioProvider);
      if (context.mounted) {
        showAppSnackBar(
          context,
          editing == null
              ? 'Empleado registrado correctamente'
              : 'Empleado actualizado correctamente',
        );
      }
    } catch (error) {
      if (context.mounted) {
        showAppSnackBar(context, error.toString(), error: true);
      }
    }
  }

  Future<void> _confirmDelete(BuildContext context, Empleado empleado) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Dar de baja empleado'),
        content: Text(
          'Se conservara su historial y trazabilidad, pero ${empleado.nombre} '
          'no podra usar el catalogo para crear cuentas nuevas.',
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
      await ref
          .read(empleadosProvider.notifier)
          .deactivateEmpleado(empleado.idEmpleado);
      ref.invalidate(empleadosParaUsuarioProvider);
      if (context.mounted) {
        showAppSnackBar(context, 'Empleado dado de baja');
      }
    } catch (error) {
      if (context.mounted) {
        showAppSnackBar(context, error.toString(), error: true);
      }
    }
  }
}

class _MetricItem {
  const _MetricItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
}

class _Metrics extends StatelessWidget {
  const _Metrics({required this.source, required this.fallback});

  final AsyncValue<List<Empleado>> source;
  final List<Empleado> fallback;

  @override
  Widget build(BuildContext context) {
    final todos = source.value ?? fallback;
    final total = todos.length;
    final it = todos.where((empleado) => empleado.esPersonalIt).length;
    final activos = todos.where((empleado) => empleado.activo).length;
    final items = <_MetricItem>[
      _MetricItem(
        label: 'Total colaboradores',
        value: '$total',
        icon: Icons.groups_rounded,
        color: AppTheme.primary,
      ),
      _MetricItem(
        label: 'Equipo de IT',
        value: '$it',
        icon: Icons.support_agent_rounded,
        color: AppTheme.primary,
      ),
      _MetricItem(
        label: 'Activos',
        value: '$activos',
        icon: Icons.check_circle_outline_rounded,
        color: const Color(0xFF2E7D32),
      ),
      _MetricItem(
        label: 'Inactivos',
        value: '${total - activos}',
        icon: Icons.person_off_outlined,
        color: AppTheme.secondary,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 640) {
            const spacing = 8.0;
            final filas = <Widget>[];
            for (var i = 0; i < items.length; i += 2) {
              final tieneSegunda = i + 1 < items.length;
              filas.add(
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _MetricCard(item: items[i], compacto: true),
                      ),
                      const SizedBox(width: spacing),
                      Expanded(
                        child: tieneSegunda
                            ? _MetricCard(item: items[i + 1], compacto: true)
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              );
              if (i + 2 < items.length) {
                filas.add(const SizedBox(height: spacing));
              }
            }
            return Column(children: filas);
          }

          return Row(
            children: [
              for (var index = 0; index < items.length; index++) ...[
                if (index > 0) const SizedBox(width: 12),
                Expanded(child: _MetricCard(item: items[index])),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.item, this.compacto = false});

  final _MetricItem item;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: compacto
          ? const EdgeInsets.symmetric(horizontal: 10, vertical: 8)
          : const EdgeInsets.all(12),
      constraints: BoxConstraints(minHeight: compacto ? 54 : 70),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compacto ? 10.5 : 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.secondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.value,
                  style: TextStyle(
                    fontSize: compacto ? 18 : 22,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF191C1E),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: compacto ? 28 : 32,
            height: compacto ? 28 : 32,
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(item.icon, size: compacto ? 16 : 18, color: item.color),
          ),
        ],
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({
    required this.searchController,
    required this.tipo,
    required this.estado,
    required this.compacto,
    required this.exportando,
    required this.onSearch,
    required this.onTipo,
    required this.onEstado,
    required this.onExportar,
  });

  final TextEditingController searchController;
  final String tipo;
  final String estado;
  final bool compacto;
  final bool exportando;
  final ValueChanged<String> onSearch;
  final ValueChanged<String?> onTipo;
  final ValueChanged<String?> onEstado;
  final VoidCallback onExportar;

  @override
  Widget build(BuildContext context) {
    final borde = OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(10)),
      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
    );
    final bordeActivo = OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(10)),
      borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
    );

    final busqueda = TextField(
      controller: searchController,
      onChanged: onSearch,
      decoration: InputDecoration(
        hintText: compacto
            ? 'Buscar empleado...'
            : 'Buscar por nombre, puesto o área...',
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

    final selectorTipo = _dropdown(
      value: tipo,
      items: const [
        DropdownMenuItem(
          value: 'todos',
          child: Text('Tipo: Todos', overflow: TextOverflow.ellipsis),
        ),
        DropdownMenuItem(
          value: 'it',
          child: Text('Tipo: IT', overflow: TextOverflow.ellipsis),
        ),
        DropdownMenuItem(
          value: 'empleados',
          child: Text('Tipo: General', overflow: TextOverflow.ellipsis),
        ),
      ],
      onChanged: onTipo,
      borde: borde,
      bordeActivo: bordeActivo,
    );

    final selectorEstado = _dropdown(
      value: estado,
      items: const [
        DropdownMenuItem(
          value: 'activos',
          child: Text('Estado: Activos', overflow: TextOverflow.ellipsis),
        ),
        DropdownMenuItem(
          value: 'inactivos',
          child: Text('Estado: Inactivos', overflow: TextOverflow.ellipsis),
        ),
        DropdownMenuItem(
          value: 'todos',
          child: Text('Estado: Todos', overflow: TextOverflow.ellipsis),
        ),
      ],
      onChanged: onEstado,
      borde: borde,
      bordeActivo: bordeActivo,
    );

    final exportar = compacto
        ? OutlinedButton(
            onPressed: exportando ? null : onExportar,
            style: _botonSecundario(circular: true),
            child: exportando
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.file_download_outlined, size: 18),
          )
        : OutlinedButton.icon(
            onPressed: exportando ? null : onExportar,
            icon: exportando
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.file_download_outlined, size: 18),
            label: const Text('Exportar lista'),
            style: _botonSecundario(),
          );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: compacto
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: busqueda,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: selectorTipo),
                    const SizedBox(width: 8),
                    Expanded(child: selectorEstado),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: 'Exportar lista',
                      child: SizedBox(width: 48, child: exportar),
                    ),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                Expanded(
                  flex: 3,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: busqueda,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: selectorTipo),
                const SizedBox(width: 12),
                Expanded(child: selectorEstado),
                const SizedBox(width: 12),
                exportar,
              ],
            ),
    );
  }

  Widget _dropdown({
    required String value,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
    required OutlineInputBorder borde,
    required OutlineInputBorder bordeActivo,
  }) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        isDense: true,
        onChanged: onChanged,
        items: items,
        icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
        menuMaxHeight: 280,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: Color(0xFF191C1E),
        ),
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          border: borde,
          enabledBorder: borde,
          focusedBorder: bordeActivo,
        ),
      ),
    );
  }

  ButtonStyle _botonSecundario({bool circular = false}) {
    return OutlinedButton.styleFrom(
      foregroundColor: AppTheme.secondary,
      minimumSize: Size(circular ? 44 : 120, 48),
      padding: circular
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: 12),
      side: const BorderSide(color: Color(0xFFE2E8F0)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(10)),
      ),
      textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
    );
  }
}

class _EmpleadosTable extends StatelessWidget {
  const _EmpleadosTable({
    required this.items,
    required this.isAdmin,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Empleado> items;
  final bool isAdmin;
  final ValueChanged<Empleado> onEdit;
  final ValueChanged<Empleado> onDelete;

  @override
  Widget build(BuildContext context) {
    const encabezado = TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
      color: AppTheme.secondary,
    );

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 16),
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
              border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: _tableRow([
              const Text('Empleado', style: encabezado),
              const Text('Puesto', style: encabezado),
              const Text('Área / Centro de Costo', style: encabezado),
              const Text('Tipo', style: encabezado),
              const Text('Estado', style: encabezado),
              const Text('Acciones', style: encabezado),
            ]),
          ),
          for (var index = 0; index < items.length; index++)
            _EmpleadoTableRow(
              empleado: items[index],
              esUltima: index == items.length - 1,
              isAdmin: isAdmin,
              onEdit: onEdit,
              onDelete: onDelete,
            ),
        ],
      ),
    );
  }
}

Widget _tableRow(List<Widget> celdas) {
  return Row(
    children: [
      Expanded(flex: 3, child: celdas[0]),
      Expanded(flex: 2, child: celdas[1]),
      Expanded(flex: 3, child: celdas[2]),
      Expanded(flex: 2, child: celdas[3]),
      Expanded(flex: 2, child: celdas[4]),
      SizedBox(width: 104, child: celdas[5]),
    ],
  );
}

class _EmpleadoTableRow extends StatelessWidget {
  const _EmpleadoTableRow({
    required this.empleado,
    required this.esUltima,
    required this.isAdmin,
    required this.onEdit,
    required this.onDelete,
  });

  final Empleado empleado;
  final bool esUltima;
  final bool isAdmin;
  final ValueChanged<Empleado> onEdit;
  final ValueChanged<Empleado> onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        border: esUltima
            ? null
            : const Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: _tableRow([
        _identidad(empleado),
        Text(
          empleado.puesto,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12.5, color: Color(0xFF191C1E)),
        ),
        Text(
          empleado.areaCentroCosto,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12.5, color: AppTheme.secondary),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: _EtiquetaTipo(esIt: empleado.esPersonalIt),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: _EstadoBadge(
            activo: empleado.activo,
            etiqueta: empleado.estadoLabel,
          ),
        ),
        _Acciones(
          empleado: empleado,
          isAdmin: isAdmin,
          onEdit: onEdit,
          onDelete: onDelete,
        ),
      ]),
    );
  }
}

class _EmpleadoCard extends StatelessWidget {
  const _EmpleadoCard({
    required this.empleado,
    required this.isAdmin,
    required this.onEdit,
    required this.onDelete,
  });

  final Empleado empleado;
  final bool isAdmin;
  final ValueChanged<Empleado> onEdit;
  final ValueChanged<Empleado> onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _identidad(empleado, compacto: true)),
              const SizedBox(width: 8),
              _EtiquetaTipo(esIt: empleado.esPersonalIt),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            empleado.puesto,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF191C1E),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.account_tree_outlined,
                size: 14,
                color: AppTheme.secondary,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  empleado.areaCentroCosto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _EstadoBadge(
                activo: empleado.activo,
                etiqueta: empleado.estadoLabel,
              ),
              const Spacer(),
              _Acciones(
                empleado: empleado,
                isAdmin: isAdmin,
                onEdit: onEdit,
                onDelete: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Widget _identidad(Empleado empleado, {bool compacto = false}) {
  return Row(
    children: [
      CircleAvatar(
        radius: compacto ? 18 : 17,
        backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
        child: Text(
          _iniciales(empleado.nombre),
          style: TextStyle(
            fontSize: compacto ? 12 : 11,
            fontWeight: FontWeight.w700,
            color: AppTheme.primary,
          ),
        ),
      ),
      SizedBox(width: compacto ? 10 : 9),
      Expanded(
        child: Text(
          empleado.nombre,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppTheme.primary,
          ),
        ),
      ),
    ],
  );
}

String _iniciales(String nombre) {
  final palabras = nombre
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty);
  final lista = palabras.toList();
  if (lista.isEmpty) return '?';
  final primera = lista.first[0];
  final segunda = lista.length > 1 ? lista.last[0] : '';
  return (primera + segunda).toUpperCase();
}

class _EtiquetaTipo extends StatelessWidget {
  const _EtiquetaTipo({required this.esIt});

  final bool esIt;

  @override
  Widget build(BuildContext context) {
    final color = esIt ? AppTheme.primary : AppTheme.secondary;
    final fondo = esIt
        ? AppTheme.primary.withValues(alpha: 0.1)
        : const Color(0xFFF1F5F9);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        esIt ? 'IT' : 'General',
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

class _EstadoBadge extends StatelessWidget {
  const _EstadoBadge({required this.activo, required this.etiqueta});

  final bool activo;
  final String etiqueta;

  @override
  Widget build(BuildContext context) {
    final color = activo ? const Color(0xFF2E7D32) : AppTheme.secondary;
    final fondo = activo ? const Color(0xFFE8F5E9) : const Color(0xFFF1F5F9);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '● $etiqueta',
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

class _Acciones extends StatelessWidget {
  const _Acciones({
    required this.empleado,
    required this.isAdmin,
    required this.onEdit,
    required this.onDelete,
  });

  final Empleado empleado;
  final bool isAdmin;
  final ValueChanged<Empleado> onEdit;
  final ValueChanged<Empleado> onDelete;

  @override
  Widget build(BuildContext context) {
    if (!isAdmin) {
      return const Align(
        alignment: Alignment.centerLeft,
        child: Icon(
          Icons.lock_outline_rounded,
          size: 16,
          color: AppTheme.secondary,
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Editar empleado',
          onPressed: () => onEdit(empleado),
          icon: const Icon(Icons.edit_outlined, size: 18),
          style: IconButton.styleFrom(
            foregroundColor: AppTheme.primary,
            minimumSize: const Size(32, 32),
            padding: EdgeInsets.zero,
          ),
        ),
        IconButton(
          tooltip: 'Dar de baja',
          onPressed: empleado.activo ? () => onDelete(empleado) : null,
          icon: const Icon(Icons.delete_outline_rounded, size: 18),
          style: IconButton.styleFrom(
            foregroundColor: const Color(0xFFB91C1C),
            disabledForegroundColor: const Color(0xFFCBD5E1),
            minimumSize: const Size(32, 32),
            padding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }
}
