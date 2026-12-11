import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/tabular_text.dart';
import '../utils/honduras_time.dart';

/// Reloj flotante con la hora oficial de Honduras (UTC-6).
///
/// - Se actualiza cada segundo y cancela su [Timer] en [dispose].
/// - Usa numeros tabulares para que fecha, hora y segundos no se muevan ni
///   desborden en pantallas angostas.
/// - El indicador celestial cambia segun la hora de Honduras: amanecer
///   (05:00-06:59), dia/atardecer (07:00-18:29) y noche (18:30-04:59), con
///   degradados, resplandor y detalle realista.
class HondurasClock extends StatefulWidget {
  const HondurasClock({super.key, this.compact = false, this.plain = false});

  /// Modo compacto para pantallas angostas: oculta la fecha y reduce tamano.
  final bool compact;

  /// Sin tarjeta, borde ni sombra: se integra a la barra superior.
  final bool plain;

  /// Icono representativo por franja horaria (expuesto para pruebas).
  @visibleForTesting
  static IconData iconForPhase(DayPhase phase) => switch (phase) {
    DayPhase.sunrise => Icons.wb_twilight_rounded,
    DayPhase.day => Icons.wb_sunny_rounded,
    DayPhase.night => Icons.dark_mode_rounded,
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
    final phase = HondurasTime.phaseFor(_now);
    final visual = _ClockVisual.resolve(phase);
    final progress = HondurasTime.dayProgress(_now);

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
      fontSize: compact ? 14 : 17,
      height: 1.05,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.1,
      color: AppTheme.ink,
      fontFeatures: kTabularFigures,
    );

    final meridianStyle = TextStyle(
      fontSize: compact ? 8.5 : 9.5,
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
          child: Container(
            constraints: BoxConstraints(maxWidth: compact ? 150 : 196),
            padding: plain
                ? EdgeInsets.zero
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
                _PhaseBadge(
                  visual: visual,
                  phase: phase,
                  progress: progress,
                  compact: compact,
                ),
                SizedBox(width: compact ? 7 : 9),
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
    );
  }
}

/// Barra superior global con la hora oficial de Honduras (UTC-6).
///
/// Ocupa espacio real en el layout (no flota sobre el contenido) y respeta el
/// safe area del sistema. En Android/pantallas angostas usa el reloj compacto
/// para no desplazar ni recortar el menu lateral, los titulos ni las acciones.
class HondurasClockHeader extends StatelessWidget {
  const HondurasClockHeader({super.key});

  /// Mismo punto de corte que la navegacion principal (panel lateral).
  static const double wideBreakpoint = 900;

  /// Alto interno de la barra (sin contar el safe area del sistema).
  static const double compactHeight = 38;
  static const double wideHeight = 46;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < wideBreakpoint;

    final label = compact
        ? 'Honduras · UTC-6'
        : 'Hora oficial de Honduras · UTC-6';

    return Material(
      color: AppTheme.scaffoldBackground,
      child: SafeArea(
        bottom: false,
        child: Container(
          constraints: BoxConstraints(
            minHeight: compact ? compactHeight : wideHeight,
          ),
          padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 20),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppTheme.border)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.public_rounded,
                size: compact ? 13 : 15,
                color: AppTheme.secondary,
              ),
              const SizedBox(width: 6),
              Flexible(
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
              const Spacer(),
              HondurasClock(compact: compact, plain: true),
            ],
          ),
        ),
      ),
    );
  }
}

/// Resplandor del indicador segun el momento del dia.
class _ClockVisual {
  const _ClockVisual({required this.icon, required this.glow});

  final IconData icon;
  final Color glow;

  factory _ClockVisual.resolve(DayPhase phase) {
    final icon = HondurasClock.iconForPhase(phase);
    return switch (phase) {
      DayPhase.sunrise => _ClockVisual(
        icon: icon,
        glow: const Color(0xFFF59E0B),
      ),
      DayPhase.day => _ClockVisual(icon: icon, glow: const Color(0xFFFB923C)),
      DayPhase.night => _ClockVisual(icon: icon, glow: const Color(0xFF60A5FA)),
    };
  }
}

/// Indicador celestial detallado: degradado de cielo, resplandor y relieve.
class _PhaseBadge extends StatelessWidget {
  const _PhaseBadge({
    required this.visual,
    required this.phase,
    required this.progress,
    this.compact = false,
  });

  final _ClockVisual visual;
  final DayPhase phase;
  final double progress;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 24.0 : 26.0;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: visual.glow.withValues(alpha: 0.38),
            blurRadius: compact ? 8 : 10,
            spreadRadius: 0.5,
          ),
        ],
      ),
      child: ClipOval(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(scale: animation, child: child),
          ),
          child: CustomPaint(
            key: ValueKey<DayPhase>(phase),
            painter: _CelestialPainter(phase: phase, progress: progress),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

/// Dibuja un amanecer, un sol de dia/atardecer o una luna con crateres.
class _CelestialPainter extends CustomPainter {
  const _CelestialPainter({required this.phase, required this.progress});

  final DayPhase phase;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipPath(Path()..addOval(Offset.zero & size));
    switch (phase) {
      case DayPhase.sunrise:
        _paintSunrise(canvas, size);
      case DayPhase.day:
        _paintDay(canvas, size);
      case DayPhase.night:
        _paintNight(canvas, size);
    }
    canvas.restore();
  }

  void _paintSunrise(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    _fillSky(
      canvas,
      size,
      const [Color(0xFF3B4A6B), Color(0xFF9A3412), Color(0xFFFCD34D)],
      const [0.0, 0.62, 1.0],
    );

    final center = Offset(w * 0.5, h * 0.66);
    final sunR = w * 0.16;

    // Resplandor suave de la manana.
    _glow(canvas, center, w * 0.62, const [
      Color(0xFFFFF7ED),
      Color(0x66FDE68A),
      Color(0x00FDE68A),
    ]);

    // Rayos tenues que salen del sol naciente.
    final rayPaint = Paint()
      ..color = const Color(0xFFFFF7ED).withValues(alpha: 0.45)
      ..strokeWidth = math.max(0.8, w * 0.025)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final angle = -math.pi + i * (math.pi / 7);
      final direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        center + direction * (sunR * 1.35),
        center + direction * (sunR * 2.3),
        rayPaint,
      );
    }

    // Sol con degradado calido.
    final sunPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.25, -0.3),
        colors: [Color(0xFFFFFBEB), Color(0xFFFDE68A), Color(0xFFF59E0B)],
        stops: [0.0, 0.6, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: sunR));
    canvas.drawCircle(center, sunR, sunPaint);
    canvas.drawCircle(
      center,
      sunR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.6, w * 0.018)
        ..color = const Color(0x66FDBA74),
    );

    // Horizonte que da profundidad al amanecer.
    canvas.drawLine(
      Offset(0, h * 0.78),
      Offset(w, h * 0.78),
      Paint()
        ..color = const Color(0x6678350F)
        ..strokeWidth = math.max(0.7, w * 0.02),
    );
  }

  void _paintDay(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    _fillSky(
      canvas,
      size,
      const [Color(0xFF7DD3FC), Color(0xFFFDE68A), Color(0xFFFB923C)],
      const [0.0, 0.55, 1.0],
    );

    // El sol recorre el cielo durante el dia hasta el atardecer.
    final center = Offset(
      w * (0.30 + 0.34 * progress),
      h * (0.30 + 0.30 * progress),
    );
    final sunR = w * 0.17;
    final haloR = sunR * 1.5;

    _glow(canvas, center, w * 0.66, const [
      Color(0xFFFFFBEB),
      Color(0x88FB923C),
      Color(0x00FB923C),
    ]);

    // Halo anaranjado/ambar alrededor del sol.
    canvas.drawCircle(
      center,
      sunR * 1.22,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.7, w * 0.022)
        ..color = const Color(0x99FDE68A),
    );
    canvas.drawCircle(
      center,
      haloR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.5, w * 0.014)
        ..color = const Color(0x66FDBA74),
    );

    // Nube tenue para dar ambiente sin ensuciar el fondo.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.06, h * 0.44, w * 0.36, h * 0.11),
        Radius.circular(h * 0.055),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.22),
    );

    final sunPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.35),
        colors: [Color(0xFFFFF7ED), Color(0xFFFDE68A), Color(0xFFF59E0B)],
        stops: [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: sunR));
    canvas.drawCircle(center, sunR, sunPaint);
  }

  void _paintNight(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    _fillSky(
      canvas,
      size,
      const [Color(0xFF0B1220), Color(0xFF172554), Color(0xFF334155)],
      const [0.0, 0.6, 1.0],
    );

    // Estrellas fijas: no parpadean para no distraer.
    for (final star in _stars) {
      canvas.drawCircle(
        Offset(w * star.dx, h * star.dy),
        math.max(0.35, w * star.radius),
        Paint()..color = Colors.white.withValues(alpha: star.alpha),
      );
    }

    final center = Offset(w * 0.61, h * 0.36);
    final moonR = w * 0.19;

    // Brillo plateado/azul sutil alrededor de la luna.
    _glow(canvas, center, w * 0.68, const [
      Color(0xFFE0E7FF),
      Color(0x665DB4F5),
      Color(0x005DB4F5),
    ]);

    final moonPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.35, -0.4),
        colors: [
          Color(0xFFFFFFFF),
          Color(0xFFF1F5F9),
          Color(0xFFCBD5E1),
          Color(0xFF94A3B8),
        ],
        stops: [0.0, 0.45, 0.8, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: moonR));
    canvas.drawCircle(center, moonR, moonPaint);

    // Relieve lunar: crateres con sombra y borde iluminado.
    for (final crater in _craters) {
      final craterCenter =
          center + Offset(crater.dx * moonR, crater.dy * moonR);
      final craterR = crater.radius * moonR;
      canvas.drawCircle(
        craterCenter,
        craterR,
        Paint()..color = const Color(0xFF94A3B8).withValues(alpha: 0.42),
      );
      canvas.drawCircle(
        craterCenter.translate(-craterR * 0.25, -craterR * 0.25),
        craterR * 0.62,
        Paint()..color = const Color(0xFFE2E8F0).withValues(alpha: 0.45),
      );
    }
  }

  void _fillSky(
    Canvas canvas,
    Size size,
    List<Color> colors,
    List<double> stops,
  ) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
          stops: stops,
        ).createShader(rect),
    );
  }

  void _glow(Canvas canvas, Offset center, double radius, List<Color> colors) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(colors: colors)
            .createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  @override
  bool shouldRepaint(covariant _CelestialPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.progress != progress;

  static const List<({double dx, double dy, double radius, double alpha})>
  _stars = [
    (dx: 0.12, dy: 0.16, radius: 0.022, alpha: 0.90),
    (dx: 0.28, dy: 0.10, radius: 0.014, alpha: 0.65),
    (dx: 0.44, dy: 0.20, radius: 0.018, alpha: 0.80),
    (dx: 0.86, dy: 0.14, radius: 0.016, alpha: 0.70),
    (dx: 0.76, dy: 0.30, radius: 0.011, alpha: 0.55),
    (dx: 0.18, dy: 0.40, radius: 0.012, alpha: 0.60),
    (dx: 0.34, dy: 0.62, radius: 0.010, alpha: 0.45),
    (dx: 0.10, dy: 0.74, radius: 0.014, alpha: 0.55),
    (dx: 0.52, dy: 0.78, radius: 0.012, alpha: 0.50),
    (dx: 0.84, dy: 0.68, radius: 0.016, alpha: 0.62),
    (dx: 0.68, dy: 0.10, radius: 0.010, alpha: 0.50),
  ];

  static const List<({double dx, double dy, double radius})> _craters = [
    (dx: -0.35, dy: -0.28, radius: 0.20),
    (dx: 0.22, dy: -0.10, radius: 0.14),
    (dx: 0.05, dy: 0.34, radius: 0.17),
    (dx: -0.12, dy: 0.02, radius: 0.09),
    (dx: 0.44, dy: 0.28, radius: 0.08),
  ];
}
