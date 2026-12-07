import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../notifications/presentation/widgets/notifications_bell.dart';
import '../../../users/presentation/widgets/admin_users_section.dart';
import '../providers/auth_provider.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  bool _saving = false;

  Future<void> _changePassword() async {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cambiar contrasena'),
        content: SizedBox(
          width: responsiveDialogWidth(dialogContext),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: currentController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Contrasena actual',
                  ),
                  validator: (value) =>
                      (value == null || value.isEmpty) ? 'Requerido' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: newController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Nueva contrasena',
                    helperText: 'Minimo 8 caracteres',
                  ),
                  validator: (value) => (value == null || value.length < 8)
                      ? 'Minimo 8 caracteres'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: confirmController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirmar contrasena',
                  ),
                  validator: (value) =>
                      value != newController.text ? 'No coincide' : null,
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
              if (formKey.currentState!.validate()) {
                Navigator.of(dialogContext).pop(true);
              }
            },
            child: const Text('Actualizar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _saving = true);
      try {
        await ref
            .read(authRepositoryProvider)
            .changePassword(
              currentPassword: currentController.text,
              newPassword: newController.text,
            );
        if (mounted) {
          showAppSnackBar(context, 'Contrasena actualizada correctamente');
        }
      } catch (error) {
        if (mounted) showAppSnackBar(context, error.toString(), error: true);
      } finally {
        if (mounted) setState(() => _saving = false);
      }
    }

    disposeDialogControllers([
      currentController,
      newController,
      confirmController,
    ]);
  }

  Future<void> _editNombre() async {
    final nameController = TextEditingController(
      text: ref.read(authProvider).user?.nombreCompleto ?? '',
    );
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Editar nombre'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: nameController,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nombre completo',
              hintText: 'Ej. Administrador de IT',
            ),
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.length < 2) {
                return 'Escribe al menos 2 caracteres';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (saved == true) {
      setState(() => _saving = true);
      try {
        await ref
            .read(authProvider.notifier)
            .updateProfile(nameController.text.trim());
        if (mounted) {
          showAppSnackBar(context, 'Nombre actualizado correctamente');
        }
      } catch (error) {
        if (mounted) showAppSnackBar(context, error.toString(), error: true);
      } finally {
        if (mounted) setState(() => _saving = false);
      }
    }

    disposeDialogControllers([nameController]);
  }

  Future<void> _testNotificationSound() async {
    final service = ref.read(notificationServiceProvider);
    if (!service.isSupported) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Las alertas sonoras solo estan disponibles en movil',
          error: true,
        );
      }
      return;
    }

    await service.requestPermissions();
    final shown = await service.playTestAlert();
    if (mounted) {
      showAppSnackBar(
        context,
        shown
            ? 'Alerta de prueba enviada: deberias escuchar el sonido'
            : 'No se pudo mostrar la alerta de prueba',
        error: !shown,
      );
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cerrar sesion'),
        content: const Text('¿Deseas salir de la aplicacion?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Salir'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final ubicacion = <String>[
      if (user.departamento.trim().isNotEmpty) user.departamento.trim(),
      if (user.areaLabel != null) user.areaLabel!,
    ].join(' · ');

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
        title: const Text('Mi perfil'),
        actions: const [NotificationsBell()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: colorScheme.outlineVariant),
                      image: const DecorationImage(
                        image: AssetImage('assets/images/Grupomacsa.png'),
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    user.nombreCompleto,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '@${user.usuario}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _PerfilEtiqueta(
                        icon: Icons.badge_outlined,
                        label: 'Rol',
                        value: user.rolLabel,
                        destacado: true,
                      ),
                      _PerfilEtiqueta(
                        icon: user.activo
                            ? Icons.verified_user_outlined
                            : Icons.cancel_outlined,
                        label: 'Estado',
                        value: user.estadoLabel,
                      ),
                    ],
                  ),
                  if (ubicacion.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      ubicacion,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: 'Datos de la cuenta',
            icon: Icons.badge_outlined,
            child: Column(
              children: [
                InfoRow(
                  label: 'Nombre',
                  value: user.nombreCompleto,
                  icon: Icons.person_rounded,
                ),
                InfoRow(
                  label: 'Rol',
                  value: user.rolLabel,
                  icon: Icons.badge_outlined,
                ),
                if (user.departamento.trim().isNotEmpty)
                  InfoRow(
                    label: 'Departamento',
                    value: user.departamento.trim(),
                    icon: Icons.apartment_rounded,
                  ),
                if (user.areaLabel != null)
                  InfoRow(
                    label: 'Área',
                    value: user.areaLabel!,
                    icon: Icons.account_tree_outlined,
                  ),
                if (user.puestoLabel != null)
                  InfoRow(
                    label: 'Puesto',
                    value: user.puestoLabel!,
                    icon: Icons.work_outline_rounded,
                  ),
                if ((user.correo ?? '').trim().isNotEmpty)
                  InfoRow(
                    label: 'Correo',
                    value: user.correo!.trim(),
                    icon: Icons.mail_outline_rounded,
                  ),
                if ((user.telefono ?? '').trim().isNotEmpty)
                  InfoRow(
                    label: 'Teléfono',
                    value: user.telefono!.trim(),
                    icon: Icons.phone_outlined,
                  ),
                InfoRow(
                  label: 'Estado',
                  value: user.estadoLabel,
                  icon: user.activo
                      ? Icons.verified_user_outlined
                      : Icons.cancel_outlined,
                ),
                InfoRow(
                  label: 'Ultimo acceso',
                  value: formatFecha(user.ultimoAcceso),
                  icon: Icons.login_rounded,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: 'Historial de inicios de sesión',
            icon: Icons.login_rounded,
            child: ref
                .watch(loginHistoryProvider)
                .when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  ),
                  error: (error, _) => Row(
                    children: [
                      Expanded(
                        child: Text(
                          'No se pudo cargar el historial: $error',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.error,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            ref.invalidate(loginHistoryProvider),
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                  data: (accesos) {
                    if (accesos.isEmpty) {
                      return Text(
                        'Aún no hay inicios de sesión registrados.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      );
                    }
                    return Column(
                      children: [
                        for (final acceso in accesos)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            leading: const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 20,
                            ),
                            title: Text(formatFecha(acceso.fechaEvento)),
                            subtitle: Text(
                              acceso.rolActor == null ||
                                      acceso.rolActor!.trim().isEmpty
                                  ? 'Sesión iniciada'
                                  : 'Sesión iniciada · ${acceso.rolActor}',
                            ),
                          ),
                      ],
                    );
                  },
                ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: user.isAdmin ? 'Seguridad' : 'Mis opciones',
            icon: user.isAdmin
                ? Icons.lock_outline_rounded
                : Icons.settings_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!user.isAdmin) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      'Acciones disponibles para tu rol: ${user.rolLabel}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.edit_outlined),
                    title: const Text('Editar nombre'),
                    subtitle: const Text(
                      'Actualiza el nombre mostrado en tu perfil',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _saving ? null : _editNombre,
                  ),
                ],
                if (user.isAdmin) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.password_rounded),
                    title: const Text('Cambiar contrasena'),
                    subtitle: const Text('Actualiza tu clave de acceso'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _saving ? null : _changePassword,
                  ),
                ] else ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 18,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'La asignacion y cambio de contrasenas solo puede realizarla el Administrador de IT.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.volume_up_rounded),
                  title: const Text('Probar sonido de notificacion'),
                  subtitle: const Text(
                    'Muestra una alerta con el sonido de tickets',
                  ),
                  trailing: const Icon(Icons.play_arrow_rounded),
                  onTap: _testNotificationSound,
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.logout_rounded, color: colorScheme.error),
                  title: Text(
                    'Cerrar sesion',
                    style: TextStyle(color: colorScheme.error),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _logout,
                ),
              ],
            ),
          ),
          if (user.puedeGestionarUsuarios) ...[
            const SizedBox(height: 16),
            const AdminUsersSection(),
          ],
          const SizedBox(height: 24),
          Center(
            child: Text(
              'Macsa Tickets · v1.0.0',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Etiqueta sobria para el encabezado: fondo blanco, borde neutro y texto
/// azul marino corporativo. Sin rellenos pastel ni adornos.
class _PerfilEtiqueta extends StatelessWidget {
  const _PerfilEtiqueta({
    required this.icon,
    required this.label,
    required this.value,
    this.destacado = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool destacado;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = destacado
        ? colorScheme.primary
        : colorScheme.onSurfaceVariant;
    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width - 80,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: destacado ? colorScheme.primary : colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '$label: $value',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontWeight: destacado ? FontWeight.w700 : FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
