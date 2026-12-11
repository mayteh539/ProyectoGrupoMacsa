import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/tabular_text.dart';

/// Boton de accion compacto y uniforme para barras superiores (refrescar,
/// notificaciones, etc.) con acabado limpio corporativo.
class AppHeaderActionButton extends StatelessWidget {
  const AppHeaderActionButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
    required this.icon,
    this.compact = false,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final Widget icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 38.0 : 40.0;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: icon,
      style: IconButton.styleFrom(
        backgroundColor: AppTheme.scaffoldBackground,
        foregroundColor: AppTheme.primary,
        disabledBackgroundColor: AppTheme.scaffoldBackground,
        disabledForegroundColor: AppTheme.inkMuted.withValues(alpha: 0.45),
        hoverColor: AppTheme.accentTeal.withValues(alpha: 0.08),
        highlightColor: AppTheme.accentTeal.withValues(alpha: 0.12),
        side: const BorderSide(color: AppTheme.border),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(10)),
        ),
        minimumSize: Size(size, size),
        maximumSize: Size(size, size),
        padding: EdgeInsets.zero,
      ),
    );
  }
}

class AppLoadingView extends StatelessWidget {
  const AppLoadingView({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(message!, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}

class AppErrorView extends StatelessWidget {
  const AppErrorView({
    super.key,
    required this.message,
    this.onRetry,
    this.onBack,
    this.backLabel,
  });

  final String message;
  final VoidCallback? onRetry;
  final VoidCallback? onBack;
  final String? backLabel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 56, color: colorScheme.error),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            if (onRetry != null || onBack != null) ...[
              const SizedBox(height: 20),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  if (onBack != null)
                    OutlinedButton.icon(
                      onPressed: onBack,
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: Text(backLabel ?? 'Volver'),
                    ),
                  if (onRetry != null)
                    FilledButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Reintentar'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.inbox_rounded,
    this.action,
  });

  final String title;
  final String? message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: colorScheme.outline),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.child,
    this.icon,
    this.trailing,
  });

  final String title;
  final Widget child;
  final IconData? icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final titulo = Text(
      title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.w700, color: AppTheme.ink),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final icono = icon == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Icon(
                          icon,
                          size: 20,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      );

                if (trailing == null) {
                  return Row(
                    children: [
                      icono,
                      Expanded(child: titulo),
                    ],
                  );
                }

                // En pantallas muy estrechas el control de accion pasa a una
                // segunda linea para que ni el titulo ni el boton se corten.
                if (constraints.maxWidth < 260) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          icono,
                          Expanded(child: titulo),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Align(alignment: Alignment.centerRight, child: trailing),
                    ],
                  );
                }

                // En el resto de anchos el trailing nunca ocupa mas de la
                // mitad; si el texto crece por escala de fuente se reduce
                // proporcionalmente en lugar de desbordar el borde derecho.
                return Row(
                  children: [
                    icono,
                    Expanded(child: titulo),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth * 0.5,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: trailing,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.tabular = true,
  });

  final String label;
  final String value;
  final IconData? icon;

  /// Fuerza numeros tabulares en el valor (fechas, horas, contadores).
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
            const SizedBox(width: 10),
          ],
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: tabular ? kTabularFigures : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ancho seguro para formularios dentro de un [AlertDialog].
/// Evita los desbordamientos en pantallas de telefono estrechas.
double responsiveDialogWidth(BuildContext context, {double maxWidth = 520}) {
  final disponible = MediaQuery.sizeOf(context).width - 48;
  return disponible.clamp(260.0, maxWidth).toDouble();
}

/// Libera los controladores de un dialogo despues de que la ruta termino su
/// animacion de salida. Descartarlos justo al cerrar provoca
/// "TextEditingController was used after being disposed" porque los campos
/// siguen reconstruyendose durante la transicion de cierre.
void disposeDialogControllers(Iterable<TextEditingController> controllers) {
  final pendientes = controllers.toList(growable: false);
  if (pendientes.isEmpty) return;

  unawaited(
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      for (final controller in pendientes) {
        controller.dispose();
      }
    }),
  );
}

void showAppSnackBar(
  BuildContext context,
  String message, {
  bool error = false,
  Color? backgroundColor,
  Color? foregroundColor,
  Duration? duration,
  SnackBarAction? action,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: foregroundColor == null
              ? null
              : TextStyle(color: foregroundColor),
        ),
        backgroundColor:
            backgroundColor ??
            (error ? Theme.of(context).colorScheme.error : null),
        duration: duration ?? const Duration(seconds: 4),
        action: action,
      ),
    );
}
