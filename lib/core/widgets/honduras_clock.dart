import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/tabular_text.dart';
import '../utils/honduras_time.dart';

/// Reloj flotante con la hora oficial de Honduras (UTC-6).
///
/// - Se actualiza cada segundo y cancela su [Timer] en [dispose].
/// - Usa numeros tabulares para que fecha, hora y segundos no se muevan ni
///   desborden en pantallas angostas.
/// - Muestra un sol minimalista de 06:00 a 05:59 p. m. y una luna llena
///   minimalista desde las 06:00 p. m. Ambos se dibujan con [CustomPainter].
class HondurasClock extends StatefulWidget {
  const HondurasClock({super.key, this.compact = false, this.plain = false});

  /// Modo compacto para pantallas angostas: oculta la fecha y reduce tamano.
  final bool compact;

  /// Sin tarjeta, borde ni sombra: se integra a la barra superior.
  final bool plain;

  /// Icono representativo por figura celestial (expuesto para pruebas).
  @visibleForTesting
  static IconData iconForPhase(SkyPhase phase) => switch (phase) {
    SkyPhase.sun => Icons.wb_sunny_rounded,
    SkyPhase.moon => Icons.dark_mode_rounded,
  };

  @override
  State<HondurasClock> createState() => _HondurasClockState();
}

class _HondurasClockState extends State<HondurasClock> {
  Timer? _timer;
  late DateTime _now;

  @override
  void initState() {
    super.initState();
    _now = HondurasTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), _tick);
  }

  void _tick(Timer _) {
    if (!mounted) return;
    setState(() => _now = HondurasTime.now());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final phase = HondurasTime.celestialFor(_now);

    final date = HondurasTime.formatDate(_now);
    final time = HondurasTime.formatTime(_now);
    final meridian = HondurasTime.meridian(_now);
    final compact = widget.compact;
    final plain = widget.plain;

    final dateStyle = (theme.textTheme.labelSmall ?? const TextStyle())
        .copyWith(
          fontSize: compact ? 9.5 : 10.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
          color: AppTheme.inkMuted,
          height: 1.1,
        )
        .tabular;

    final timeStyle = TextStyle(
      fontSize: compact ? 14.5 : 17.5,
      height: 1.05,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.1,
      color: AppTheme.ink,
      fontFeatures: kTabularFigures,
    );

    final meridianStyle = TextStyle(
      fontSize: compact ? 8.5 : 10,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.2,
      color: AppTheme.inkMuted,
    );

    return Semantics(
      container: true,
      label: 'Hora de Honduras, $date, $time $meridian',
      child: ExcludeSemantics(
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () => _showSolarDialog(context),
            borderRadius: BorderRadius.circular(compact ? 10 : 12),
            child: Container(
              constraints: BoxConstraints(maxWidth: compact ? 176 : 232),
              padding: plain
                  ? const EdgeInsets.symmetric(horizontal: 4, vertical: 2)
                  : EdgeInsets.fromLTRB(
                      compact ? 7 : 9,
                      compact ? 5 : 7,
                      compact ? 9 : 11,
                      compact ? 5 : 7,
                    ),
              decoration: plain
                  ? null
                  : BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(compact ? 12 : 14),
                      border: Border.all(color: AppTheme.border),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x140F172A),
                          blurRadius: 14,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _PhaseBadge(phase: phase, compact: compact),
                  SizedBox(width: compact ? 8 : 10),
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!compact) ...[
                          Text(
                            date,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: dateStyle,
                          ),
                          const SizedBox(height: 1),
                        ],
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(text: time, style: timeStyle),
                                TextSpan(
                                  text: ' $meridian',
                                  style: meridianStyle,
                                ),
                              ],
                            ),
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showSolarDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) =>
          _SolarDialog(onClose: () => Navigator.of(dialogContext).pop()),
    );
  }

  static ({String title, String range, String description}) _celestialInfo(
    SkyPhase phase,
  ) => switch (phase) {
    SkyPhase.sun => (
      title: 'Día',
      range: '06:00 - 05:59 p. m.',
      description: 'Sol minimalista dibujado con código, visible de 6:00 a. m. a 5:59 p. m.',
    ),
    SkyPhase.moon => (
      title: 'Noche',
      range: '06:00 p. m. - 05:59 a. m.',
      description: 'Luna llena minimalista dibujada con código, visible a partir de las 6:00 p. m.',
    ),
  };
}

/// Barra superior global con la hora oficial de Honduras (UTC-6).
///
/// Ocupa espacio real en el layout (no flota sobre el contenido) y respeta el
/// safe area del sistema. El reparto de anchos es flexible: la leyenda puede
/// recortarse con puntos suspensivos, pero el reloj conserva su espacio y la
/// hora completa se reduce con [FittedBox] antes que cortarse.
class HondurasClockHeader extends StatelessWidget {
  const HondurasClockHeader({super.key});

  /// Mismo punto de corte que la navegacion principal (panel lateral).
  static const double wideBreakpoint = 900;

  /// Alto interno de la barra (sin contar el safe area del sistema).
  static const double compactHeight = 40;
  static const double wideHeight = 48;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < wideBreakpoint;

    final label = compact
        ? 'Honduras · UTC-6'
        : 'Hora oficial de Honduras · UTC-6';

    return ColoredBox(
      color: AppTheme.scaffoldBackground,
      child: SafeArea(
        bottom: false,
        child: Container(
          width: double.infinity,
          constraints: BoxConstraints(
            minHeight: compact ? compactHeight : wideHeight,
          ),
          padding: EdgeInsets.fromLTRB(
            compact ? 12 : 20,
            compact ? 4 : 6,
            compact ? 12 : 20,
            compact ? 4 : 6,
          ),
          decoration: const BoxDecoration(
            color: AppTheme.scaffoldBackground,
            border: Border(bottom: BorderSide(color: AppTheme.border)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                Icons.public_rounded,
                size: compact ? 13 : 15,
                color: AppTheme.secondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 10.5 : 11.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                    color: AppTheme.inkMuted,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: compact ? 190 : 260),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: HondurasClock(compact: compact, plain: true),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Medallón celestial minimalista, dibujado por código.
class _PhaseBadge extends StatelessWidget {
  const _PhaseBadge({required this.phase, this.compact = false});

  final SkyPhase phase;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 30.0 : 34.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.16),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: RepaintBoundary(
        child: ClipOval(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, animation) =>
                FadeTransition(opacity: animation, child: child),
            child: CustomPaint(
              key: ValueKey<SkyPhase>(phase),
              painter: _CelestialPainter(phase: phase),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sol con rayos cortos y luna llena con cráteres mínimos, sin imágenes.
class _CelestialPainter extends CustomPainter {
  const _CelestialPainter({required this.phase});

  final SkyPhase phase;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.26;

    switch (phase) {
      case SkyPhase.sun:
        _paintSun(canvas, center, radius);
      case SkyPhase.moon:
        _paintMoon(canvas, center, radius);
    }
  }

  void _paintSun(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(
      center,
      radius * 1.5,
      Paint()
        ..color = const Color(0x33F9C23C)
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, radius * 0.55),
    );

    final rayPaint = Paint()
      ..color = const Color(0xFFF5B301)
      ..strokeWidth = math.max(1.2, radius * 0.16)
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        center + direction * (radius * 1.28),
        center + direction * (radius * 1.68),
        rayPaint,
      );
    }

    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFFF9C23C));
  }

  void _paintMoon(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(
      center,
      radius * 1.45,
      Paint()
        ..color = const Color(0x334E6B8A)
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, radius * 0.55),
    );

    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFFE7EEF8));

    final craterPaint = Paint()..color = const Color(0xFFBAC8DB);
    final craters = <({double dx, double dy, double r})>[
      (dx: -0.34, dy: -0.26, r: 0.17),
      (dx: 0.30, dy: -0.06, r: 0.12),
      (dx: 0.02, dy: 0.36, r: 0.14),
    ];

    for (final crater in craters) {
      canvas.drawCircle(
        center + Offset(crater.dx * radius, crater.dy * radius),
        crater.r * radius,
        craterPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CelestialPainter oldDelegate) =>
      oldDelegate.phase != phase;
}

/// Diálogo del ciclo solar. Mantiene la hora al día y cambia de sol a luna
/// si se deja abierto al pasar las 06:00 p. m.
class _SolarDialog extends StatefulWidget {
  const _SolarDialog({required this.onClose});

  final VoidCallback onClose;

  @override
  State<_SolarDialog> createState() => _SolarDialogState();
}

class _SolarDialogState extends State<_SolarDialog> {
  Timer? _timer;
  late DateTime _now;

  @override
  void initState() {
    super.initState();
    _now = HondurasTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), _tick);
  }

  void _tick(Timer _) {
    if (!mounted) return;
    setState(() => _now = HondurasTime.now());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phase = HondurasTime.celestialFor(_now);
    final info = _HondurasClockState._celestialInfo(phase);

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 150,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, animation) =>
                        FadeTransition(opacity: animation, child: child),
                    child: CustomPaint(
                      key: ValueKey<SkyPhase>(phase),
                      painter: _CelestialPainter(phase: phase),
                      child: const SizedBox.expand(),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 14,
                    right: 14,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Text(
                              '${info.title} · ${info.range}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Cerrar',
                          onPressed: widget.onClose,
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black.withValues(
                              alpha: 0.30,
                            ),
                            minimumSize: const Size(32, 32),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            padding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hora oficial de Honduras (UTC-6)',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppTheme.accentTeal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${HondurasTime.formatDate(_now)} · ${HondurasTime.formatTime(_now)} ${HondurasTime.meridian(_now)}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    info.description,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppTheme.inkMuted, height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
