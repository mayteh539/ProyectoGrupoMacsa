import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/roles.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../assets/domain/entities/equipo.dart';
import '../../../assets/presentation/providers/assets_provider.dart';
import '../../../auth/domain/entities/usuario.dart';
import '../../../employees/domain/entities/empleado.dart';
import '../../../employees/presentation/providers/empleados_provider.dart';
import '../../domain/entities/rol_usuario.dart';
import '../providers/users_provider.dart';

/// Seccion visible solo para ADMIN_IT: alta y administracion de usuarios.
///
/// Todo usuario se vincula a un empleado del maestro (trazabilidad). El alta
/// muestra unicamente empleados activos sin cuenta y aplica la regla de que
/// solo el personal de IT puede recibir un rol de IT y, por lo tanto, tickets.
class AdminUsersSection extends ConsumerWidget {
  const AdminUsersSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final users = ref.watch(adminUsersProvider);
    final roles = ref.watch(userRolesProvider);
    final departamentos = ref.watch(departamentosProvider);
    final empleados = ref.watch(empleadosParaUsuarioProvider);
    final puedeCrear =
        roles.hasValue &&
        departamentos.hasValue &&
        empleados.hasValue &&
        !roles.isLoading &&
        !departamentos.isLoading &&
        !empleados.isLoading;

    return SectionCard(
      title: 'Administracion de usuarios',
      icon: Icons.manage_accounts_outlined,
      trailing: TextButton.icon(
        onPressed: puedeCrear
            ? () => _showEditor(
                context,
                ref,
                roles.value ?? const [],
                departamentos.value ?? const [],
                _empleadosDisponibles(empleados.value),
              )
            : null,
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Crear usuario'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (users.hasError)
            Text(
              'No se pudieron cargar los usuarios: ${users.error}',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (roles.hasError || departamentos.hasError || empleados.hasError)
            Text(
              'No se pudieron cargar los catalogos necesarios para crear usuarios.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (users.isLoading) const LinearProgressIndicator(),
          if (users.hasValue)
            for (final user in users.value!)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  child: Icon(Icons.person_outline_rounded, size: 18),
                ),
                title: Text(user.nombreCompleto),
                subtitle: Text(
                  '@${user.usuario} · ${user.rolLabel} · ${user.departamento}'
                  '${user.empleadoNombre == null ? '' : ' · ${user.empleadoNombre}'}'
                  '${user.activo ? '' : ' · Inactivo'}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Asignar o cambiar contrasena',
                      icon: const Icon(Icons.vpn_key_outlined),
                      onPressed: () => _showPasswordEditor(context, ref, user),
                    ),
                    IconButton(
                      tooltip: 'Editar usuario',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: puedeCrear
                          ? () => _showEditor(
                              context,
                              ref,
                              roles.value ?? const [],
                              departamentos.value ?? const [],
                              _empleadosDisponibles(
                                empleados.value,
                                editing: user,
                              ),
                              editing: user,
                            )
                          : null,
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  /// El catalogo excluye los empleados que ya tienen cuenta. Al editar, se
  /// conserva el empleado original para no perder la trazabilidad.
  List<Empleado> _empleadosDisponibles(
    List<Empleado>? catalogo, {
    Usuario? editing,
  }) {
    final disponibles = <Empleado>[...catalogo ?? const <Empleado>[]];
    if (editing?.idEmpleado != null &&
        !disponibles.any((e) => e.idEmpleado == editing!.idEmpleado)) {
      disponibles.add(
        Empleado(
          idEmpleado: editing!.idEmpleado!,
          nombre: editing.empleadoNombre ?? editing.nombreCompleto,
          puesto: editing.puesto ?? '',
          areaCentroCosto: editing.areaCentroCosto ?? '',
          esPersonalIt: editing.esPersonalIt ?? false,
          activo: true,
          tieneUsuario: true,
          idUsuario: editing.idUsuario,
        ),
      );
    }
    return disponibles;
  }

  List<RolUsuario> _rolesParaEmpleado(
    List<RolUsuario> roles,
    int? idEmpleado,
    List<Empleado> empleados,
  ) {
    if (idEmpleado == null || idEmpleado == 0) return roles;
    final empleado = empleados
        .where((e) => e.idEmpleado == idEmpleado)
        .firstOrNull;
    if (empleado == null) return roles;
    return roles
        .where(
          (rol) => rolPermitidoParaEmpleado(
            esPersonalIt: empleado.esPersonalIt,
            rol: rol.nombre,
          ),
        )
        .toList();
  }

  /// Accion directa del administrador: asigna o reemplaza la contrasena de un
  /// tecnico o usuario sin tocar ningun otro dato de la cuenta.
  Future<void> _showPasswordEditor(
    BuildContext context,
    WidgetRef ref,
    Usuario user,
  ) async {
    final formKey = GlobalKey<FormState>();
    final password = TextEditingController();
    final confirmacion = TextEditingController();
    var obscure = true;

    final guardado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Asignar contrasena'),
              content: SizedBox(
                width: responsiveDialogWidth(dialogContext),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${user.nombreCompleto} · @${user.usuario} · ${user.rolLabel}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: password,
                        obscureText: obscure,
                        decoration: InputDecoration(
                          labelText: 'Nueva contrasena',
                          helperText:
                              'Minimo 8 caracteres. Se guarda hasheada.',
                          suffixIcon: IconButton(
                            tooltip: obscure
                                ? 'Mostrar contrasena'
                                : 'Ocultar contrasena',
                            icon: Icon(
                              obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setState(() => obscure = !obscure),
                          ),
                        ),
                        validator: (value) =>
                            (value == null || value.length < 8)
                            ? 'La contrasena debe tener al menos 8 caracteres'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: confirmacion,
                        obscureText: obscure,
                        decoration: const InputDecoration(
                          labelText: 'Confirmar contrasena',
                        ),
                        validator: (value) => value != password.text
                            ? 'Las contrasenas no coinciden'
                            : null,
                      ),
                    ],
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
                  child: const Text('Asignar contrasena'),
                ),
              ],
            );
          },
        );
      },
    );

    final nuevaContrasena = password.text;
    disposeDialogControllers([password, confirmacion]);

    if (guardado != true) return;

    try {
      await ref.read(usersRepositoryProvider).update(user.idUsuario, {
        'password': nuevaContrasena,
      });
      ref.invalidate(adminUsersProvider);
      if (context.mounted) {
        showAppSnackBar(
          context,
          'Contrasena actualizada para @${user.usuario}',
        );
      }
    } catch (error) {
      if (context.mounted) {
        showAppSnackBar(context, error.toString(), error: true);
      }
    }
  }

  Future<void> _showEditor(
    BuildContext context,
    WidgetRef ref,
    List<RolUsuario> roles,
    List<Departamento> departamentos,
    List<Empleado> empleados, {
    Usuario? editing,
  }) async {
    final formKey = GlobalKey<FormState>();
    final nombre = TextEditingController(text: editing?.nombreCompleto ?? '');
    final usuario = TextEditingController(text: editing?.usuario ?? '');
    final password = TextEditingController();
    final correo = TextEditingController(text: editing?.correo ?? '');
    final telefono = TextEditingController(text: editing?.telefono ?? '');
    int? idEmpleado = editing?.idEmpleado ?? 0;
    final rolesDisponiblesIniciales = _rolesParaEmpleado(
      roles,
      idEmpleado,
      empleados,
    );
    int? idRol = editing?.idRol ?? rolesDisponiblesIniciales.firstOrNull?.idRol;
    int? idDepartamento =
        editing?.idDepartamento ??
        (departamentos.isNotEmpty ? departamentos.first.idDepartamento : null);
    var activo = editing?.activo ?? true;
    var puedePausar = editing?.puedePausar ?? true;
    var puedeReanudar = editing?.puedeReanudar ?? true;
    var puedeReasignar = editing?.puedeReasignar ?? false;
    var puedeResolver = editing?.puedeResolver ?? true;

    final guardado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            final rolesDisponibles = _rolesParaEmpleado(
              roles,
              idEmpleado,
              empleados,
            );
            final empleadoSeleccionado = empleados
                .where((e) => e.idEmpleado == idEmpleado)
                .firstOrNull;
            final rolSeleccionado = roles
                .where((rol) => rol.idRol == idRol)
                .firstOrNull;
            final esTecnico = rolSeleccionado?.nombre == AppRoles.tecnico;

            return AlertDialog(
              title: Text(editing == null ? 'Crear usuario' : 'Editar usuario'),
              content: SizedBox(
                width: responsiveDialogWidth(dialogContext),
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DropdownButtonFormField<int>(
                          initialValue: idEmpleado ?? 0,
                          decoration: const InputDecoration(
                            labelText: 'Empleado (trazabilidad)',
                            helperText: 'El perfil del empleado se usa como origen de la cuenta.',
                          ),
                          items: [
                            const DropdownMenuItem<int>(
                              value: 0,
                              child: Text('Sin vincular'),
                            ),
                            ...empleados.map(
                              (empleado) => DropdownMenuItem<int>(
                                value: empleado.idEmpleado,
                                child: Text(
                                  '${empleado.nombre} · ${empleado.puesto}'
                                  '${empleado.esPersonalIt ? ' · IT' : ''}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (value) {
                            setState(() {
                              idEmpleado = value;
                              final seleccionado = empleados
                                  .where((e) => e.idEmpleado == value)
                                  .firstOrNull;
                              if (seleccionado != null) {
                                nombre.text = seleccionado.nombre;
                                correo.text = seleccionado.correo ?? '';
                                telefono.text = seleccionado.telefono ?? '';
                                final permitidos = _rolesParaEmpleado(
                                  roles,
                                  value,
                                  empleados,
                                );
                                if (!permitidos.any(
                                  (rol) => rol.idRol == idRol,
                                )) {
                                  idRol = permitidos.firstOrNull?.idRol;
                                }
                              }
                            });
                          },
                        ),
                        if (empleadoSeleccionado != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: empleadoSeleccionado.esPersonalIt
                                  ? Theme.of(context)
                                        .colorScheme
                                        .primaryContainer
                                  : Theme.of(context)
                                        .colorScheme
                                        .surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              empleadoSeleccionado.esPersonalIt
                                  ? 'Personal de IT: puede tener rol de IT y recibir tickets asignados.'
                                  : 'Empleado operativo: solo puede tener el rol Solicitante.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: nombre,
                          decoration: const InputDecoration(
                            labelText: 'Nombre completo *',
                          ),
                          validator: (value) =>
                              (value == null || value.trim().length < 3)
                              ? 'Escribe al menos 3 caracteres'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: usuario,
                          decoration: const InputDecoration(
                            labelText: 'Nombre de usuario *',
                          ),
                          validator: (value) =>
                              (value == null || value.trim().length < 3)
                              ? 'Escribe al menos 3 caracteres'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: password,
                          obscureText: true,
                          decoration: InputDecoration(
                            labelText: editing == null
                                ? 'Contrasena *'
                                : 'Nueva contrasena',
                            helperText: editing == null
                                ? 'Minimo 8 caracteres'
                                : 'Deje vacio para conservar la contrasena actual',
                          ),
                          validator: (value) {
                            if (editing == null &&
                                (value == null || value.length < 8)) {
                              return 'La contrasena debe tener al menos 8 caracteres';
                            }
                            if (editing != null &&
                                value != null &&
                                value.isNotEmpty &&
                                value.length < 8) {
                              return 'La contrasena debe tener al menos 8 caracteres';
                            }
                            return null;
                          },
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
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          initialValue: idRol,
                          decoration: const InputDecoration(labelText: 'Rol *'),
                          items: rolesDisponibles
                              .map(
                                (rol) => DropdownMenuItem<int>(
                                  value: rol.idRol,
                                  child: Text(rol.label),
                                ),
                              )
                              .toList(),
                          onChanged: (value) => setState(() => idRol = value),
                          validator: (value) =>
                              value == null ? 'Selecciona un rol' : null,
                        ),
                        if (esTecnico) ...[
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.admin_panel_settings_outlined,
                                      size: 18,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Permisos operativos del tecnico',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Solo ADMIN_IT puede habilitar estas acciones.',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  title: const Text('Pausar tickets'),
                                  subtitle: const Text(
                                    'Registrar pausas con motivo.',
                                  ),
                                  value: puedePausar,
                                  onChanged: (value) =>
                                      setState(() => puedePausar = value),
                                ),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  title: const Text('Reanudar tickets'),
                                  subtitle: const Text(
                                    'Retomar la atencion pausada.',
                                  ),
                                  value: puedeReanudar,
                                  onChanged: (value) =>
                                      setState(() => puedeReanudar = value),
                                ),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  title: const Text('Reasignar tickets'),
                                  subtitle: const Text(
                                    'Cambiar el tecnico responsable.',
                                  ),
                                  value: puedeReasignar,
                                  onChanged: (value) =>
                                      setState(() => puedeReasignar = value),
                                ),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  title: const Text('Resolver tickets'),
                                  subtitle: const Text(
                                    'Marcar el ticket como resuelto.',
                                  ),
                                  value: puedeResolver,
                                  onChanged: (value) =>
                                      setState(() => puedeResolver = value),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          initialValue: idDepartamento,
                          decoration: const InputDecoration(
                            labelText: 'Departamento *',
                          ),
                          items: departamentos
                              .map(
                                (departamento) => DropdownMenuItem<int>(
                                  value: departamento.idDepartamento,
                                  child: Text(departamento.nombreDepartamento),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              setState(() => idDepartamento = value),
                          validator: (value) => value == null
                              ? 'Selecciona un departamento'
                              : null,
                        ),
                        if (editing != null) ...[
                          const SizedBox(height: 8),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Usuario activo'),
                            value: activo,
                            onChanged: (value) =>
                                setState(() => activo = value),
                          ),
                        ],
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
      disposeDialogControllers([nombre, usuario, password, correo, telefono]);
      return;
    }

    final payload = <String, dynamic>{
      'nombre_completo': nombre.text.trim(),
      'usuario': usuario.text.trim(),
      'id_rol': idRol,
      'id_departamento': idDepartamento,
    };
    if (idEmpleado != null && idEmpleado != 0) {
      payload['id_empleado'] = idEmpleado;
    }
    if (correo.text.trim().isNotEmpty) {
      payload['correo'] = correo.text.trim();
    }
    if (telefono.text.trim().isNotEmpty) {
      payload['telefono'] = telefono.text.trim();
    }
    if (editing == null) {
      payload['password'] = password.text;
    } else {
      payload['activo'] = activo;
      if (password.text.isNotEmpty) payload['password'] = password.text;
    }
    final esRolTecnico =
        roles.where((rol) => rol.idRol == idRol).firstOrNull?.nombre ==
        AppRoles.tecnico;
    if (esRolTecnico) {
      payload['permisos'] = <String, bool>{
        'puede_pausar': puedePausar,
        'puede_reanudar': puedeReanudar,
        'puede_reasignar': puedeReasignar,
        'puede_resolver': puedeResolver,
      };
    }

    disposeDialogControllers([nombre, usuario, password, correo, telefono]);

    try {
      if (editing == null) {
        await ref.read(usersRepositoryProvider).create(payload);
      } else {
        await ref
            .read(usersRepositoryProvider)
            .update(editing.idUsuario, payload);
      }
      ref.invalidate(adminUsersProvider);
      ref.invalidate(empleadosParaUsuarioProvider);
      if (context.mounted) {
        showAppSnackBar(
          context,
          editing == null
              ? 'Usuario creado correctamente'
              : 'Usuario actualizado correctamente',
        );
      }
    } catch (error) {
      if (context.mounted) {
        showAppSnackBar(context, error.toString(), error: true);
      }
    }
  }
}
