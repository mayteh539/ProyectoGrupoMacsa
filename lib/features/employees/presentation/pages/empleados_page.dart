import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_widgets.dart';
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
    ref.read(empleadosProvider.notifier).filter(
          soloIt: _tipo == 'todos' ? null : _tipo == 'it',
          activo: _estado == 'todos' ? null : _estado == 'activos',
        );
  }

  @override
  Widget build(BuildContext context) {
    final empleados = ref.watch(empleadosProvider);
    final user = ref.watch(authProvider).user;
    final isAdmin = user?.puedeGestionarEmpleados ?? false;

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
        title: const Text('Empleados'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: () => ref.read(empleadosProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded),
          ),
          const NotificationsBell(),
        ],
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _showCreateDialog(context),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Empleado'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearch,
              decoration: const InputDecoration(
                hintText: 'Buscar por nombre, puesto o area',
                prefixIcon: Icon(Icons.search_rounded),
                isDense: true,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _tipo,
                    isExpanded: true,
                    isDense: true,
                    decoration: const InputDecoration(
                      labelText: 'Tipo',
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'todos',
                        child: Text('Todos', overflow: TextOverflow.ellipsis),
                      ),
                      DropdownMenuItem(
                        value: 'it',
                        child: Text('Equipo de IT', overflow: TextOverflow.ellipsis),
                      ),
                      DropdownMenuItem(
                        value: 'empleados',
                        child: Text('Empleados', overflow: TextOverflow.ellipsis),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _tipo = value);
                      _applyFilters();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _estado,
                    isExpanded: true,
                    isDense: true,
                    decoration: const InputDecoration(
                      labelText: 'Estado',
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'activos',
                        child: Text('Activos', overflow: TextOverflow.ellipsis),
                      ),
                      DropdownMenuItem(
                        value: 'inactivos',
                        child: Text('Inactivos', overflow: TextOverflow.ellipsis),
                      ),
                      DropdownMenuItem(
                        value: 'todos',
                        child: Text('Todos', overflow: TextOverflow.ellipsis),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _estado = value);
                      _applyFilters();
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: empleados.when(
              loading: () =>
                  const AppLoadingView(message: 'Cargando empleados...'),
              error: (error, _) => AppErrorView(
                message: error.toString(),
                onRetry: () => ref.read(empleadosProvider.notifier).refresh(),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const EmptyState(
                    title: 'Sin empleados registrados',
                    message:
                        'No se encontraron personas con los filtros actuales.',
                    icon: Icons.people_outline_rounded,
                  );
                }
                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(empleadosProvider.notifier).refresh(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final empleado = items[index];
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: empleado.esPersonalIt
                                ? Theme.of(context).colorScheme.primaryContainer
                                : Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest,
                            child: Icon(
                              empleado.esPersonalIt
                                  ? Icons.engineering_rounded
                                  : Icons.person_outline_rounded,
                              color: empleado.esPersonalIt
                                  ? Theme.of(context)
                                      .colorScheme
                                      .onPrimaryContainer
                                  : null,
                            ),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  empleado.nombre,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (empleado.esPersonalIt)
                                _chip(
                                  context,
                                  'IT',
                                  Theme.of(context).colorScheme.primary,
                                ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(empleado.puesto),
                              const SizedBox(height: 2),
                              Text(
                                'Area/Centro de costo: ${empleado.areaCentroCosto}',
                              ),
                              if (empleado.tieneUsuario)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    'Cuenta vinculada · ID ${empleado.idUsuario}',
                                  ),
                                ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isAdmin) ...[
                                IconButton(
                                  tooltip: 'Editar empleado',
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 20,
                                  ),
                                  onPressed: () => _showCreateDialog(
                                    context,
                                    editing: empleado,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Dar de baja',
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 20,
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                  onPressed: empleado.activo
                                      ? () =>
                                          _confirmDelete(context, empleado)
                                      : null,
                                ),
                              ],
                              _chip(
                                context,
                                empleado.estadoLabel,
                                empleado.activo
                                    ? const Color(0xFF2E7D32)
                                    : Theme.of(context).colorScheme.error,
                              ),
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

  Widget _chip(BuildContext context, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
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
              title: Text(editing == null ? 'Nuevo empleado' : 'Editar empleado'),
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
                          decoration: const InputDecoration(labelText: 'Correo'),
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
                            onChanged: (value) => setState(() => activo = value),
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
      nombre.dispose();
      puesto.dispose();
      area.dispose();
      correo.dispose();
      telefono.dispose();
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

    nombre.dispose();
    puesto.dispose();
    area.dispose();
    correo.dispose();
    telefono.dispose();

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
