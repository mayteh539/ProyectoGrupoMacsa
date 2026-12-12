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
/// - El indicador celestial cambia segun la hora de Honduras: amanecer
///   (05:00-06:59), manana (07:00-11:59), mediodia (12:00-15:59), atardecer
///   (16:00-18:29) y noche (18:30-04:59). Se pinta sin borde de "sticker":
///   solo resplandor difuso, degradados y luz atmosferica.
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
    DayPhase.morning => Icons.wb_sunny_rounded,
    DayPhase.noon => Icons.light_mode_rounded,
    DayPhase.sunset => Icons.wb_sunny_outlined,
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
    final progress = HondurasTime.phaseProgress(_now);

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
          child: Container(
            constraints: BoxConstraints(maxWidth: compact ? 176 : 232),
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
                _PhaseBadge(phase: phase, progress: progress, compact: compact),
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
    );
  }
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
                flex: 1,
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
              Flexible(
                flex: 2,
                child: Align(
                  alignment: Alignment.centerRight,
                  heightFactor: 1,
                  child: HondurasClock(compact: compact, plain: true),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Indicador celestial luminoso: sin disco duro ni borde de calcomania.
class _PhaseBadge extends StatelessWidget {
  const _PhaseBadge({
    required this.phase,
    required this.progress,
    this.compact = false,
  });

  final DayPhase phase;
  final double progress;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 32.0 : 38.0;
    return SizedBox(
      width: size,
      height: size,
      child: RepaintBoundary(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(scale: animation, child: child),
          ),
          child: ClipRect(
            child: CustomPaint(
              key: ValueKey<DayPhase>(phase),
              painter: _CelestialPainter(phase: phase, progress: progress),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dibuja el ciclo celestial con resplandor difuso y atmosfera.
///
/// Cada escena usa capas de gradientes radiales que se desvanecen a
/// transparente. No se recorta un circulo opaco: el brillo del sol o de la
/// luna flota sobre un halo suave, de modo que el conjunto se lee luminoso y
/// no como un icono plano.
class _CelestialPainter extends CustomPainter {
  const _CelestialPainter({required this.phase, required this.progress});

  final DayPhase phase;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    // Aisla la escena para poder desvanecerla hacia transparente antes de
    // tocar el borde del badge. Asi el resplandor nunca se corta en recto.
    canvas.saveLayer(Offset.zero & size, Paint());

    switch (phase) {
      case DayPhase.sunrise:
        _paintSunrise(canvas, size);
      case DayPhase.morning:
        _paintMorning(canvas, size);
      case DayPhase.noon:
        _paintNoon(canvas, size);
      case DayPhase.sunset:
        _paintSunset(canvas, size);
      case DayPhase.night:
        _paintNight(canvas, size);
    }

    _fadeAtEdges(canvas, size);
    canvas.restore();
  }

  /// Multiplica la escena por un degradado radial que llega a cero en el
  /// borde del contenedor: la luz se disuelve sin bordes rectos ni recortes.
  void _fadeAtEdges(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = const RadialGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0x00FFFFFF)],
          stops: [0.0, 0.55, 1.0],
        ).createShader(Offset.zero & size),
    );
  }

  void _paintSunrise(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Atmosfera rosa/durazno que se desvanece en los bordes.
    _ambient(
      canvas,
      Offset(w * 0.50, h * 0.58),
      w * 0.55,
      const [
        Color(0xDDFDE68A),
        Color(0x99FDBA74),
        Color(0x44F472B6),
        Color(0x00F472B6),
      ],
      const [0.0, 0.38, 0.70, 1.0],
    );
    _ambient(canvas, Offset(w * 0.50, h * 0.92), w * 0.42, const [
      Color(0x66F59E0B),
      Color(0x00F59E0B),
    ]);

    final center = Offset(
      w * (0.46 + 0.08 * progress),
      h * (0.60 - 0.10 * progress),
    );
    final sunR = w * 0.19;

    // Destellos suaves en abanico sobre el horizonte.
    _rays(
      canvas,
      center,
      sunR * 1.35,
      sunR * 2.35,
      color: const Color(0xFFFFF7ED).withValues(alpha: 0.50),
      count: 9,
      start: -math.pi - 0.25,
      sweep: math.pi + 0.5,
      width: math.max(0.7, w * 0.018),
      blur: w * 0.012,
    );

    _sunBloom(
      canvas,
      center,
      sunR,
      core: const Color(0xFFFFF7ED),
      warm: const Color(0xFFF59E0B),
    );
  }

  void _paintMorning(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Cielo azul claro con un velo dorado cerca del sol.
    _ambient(
      canvas,
      Offset(w * 0.38, h * 0.34),
      w * 0.48,
      const [Color(0xAA7DD3FC), Color(0x557DD3FC), Color(0x007DD3FC)],
      const [0.0, 0.55, 1.0],
    );

    final center = Offset(
      w * (0.42 + 0.18 * progress),
      h * (0.56 - 0.16 * progress),
    );
    final sunR = w * 0.18;

    _ambient(
      canvas,
      center,
      w * 0.46,
      const [
        Color(0xFFFFFFFF),
        Color(0xBBFEF08A),
        Color(0x33FDE68A),
        Color(0x00FDE68A),
      ],
      const [0.0, 0.35, 0.70, 1.0],
    );

    // Rayos naturales suaves y cortos.
    _rays(
      canvas,
      center,
      sunR * 1.30,
      sunR * 2.25,
      color: const Color(0xFFFFF7ED).withValues(alpha: 0.48),
      count: 8,
      start: -math.pi * 0.15,
      sweep: math.pi * 1.30,
      width: math.max(0.6, w * 0.016),
      blur: w * 0.010,
    );

    _cloud(canvas, Offset(w * 0.24, h * 0.76), w * 0.34, 0.30);
    _cloud(canvas, Offset(w * 0.74, h * 0.30), w * 0.24, 0.18);

    _sunBloom(
      canvas,
      center,
      sunR,
      core: const Color(0xFFFFF7ED),
      warm: const Color(0xFFFDE047),
      intensity: 0.95,
    );
  }

  void _paintNoon(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Bruma azul intensa alrededor del sol cenital.
    _ambient(
      canvas,
      Offset(w * 0.50, h * 0.38),
      w * 0.58,
      const [Color(0xCC38BDF8), Color(0x770EA5E9), Color(0x000EA5E9)],
      const [0.0, 0.52, 1.0],
    );

    final center = Offset(w * (0.48 + 0.06 * progress), h * 0.44);
    final sunR = w * 0.20;

    // Destello expansivo blanco-amarillo.
    _ambient(
      canvas,
      center,
      w * 0.54,
      const [
        Color(0xFFFFFFFF),
        Color(0xDDFFF7ED),
        Color(0x66FEF08A),
        Color(0x00FEF08A),
      ],
      const [0.0, 0.30, 0.64, 1.0],
    );

    // Corona radiante: rayos largos alternados con cortos.
    _rays(
      canvas,
      center,
      sunR * 1.38,
      sunR * 2.55,
      color: const Color(0xCCFFF7ED),
      count: 16,
      width: math.max(0.55, w * 0.014),
      blur: w * 0.010,
    );
    _rays(
      canvas,
      center,
      sunR * 1.50,
      sunR * 2.05,
      color: const Color(0x99FEF08A),
      count: 8,
      start: math.pi / 8,
      width: math.max(0.45, w * 0.011),
      blur: w * 0.008,
    );

    // Velo coronal amplio: se disuelve sin dibujar un aro.
    _ambient(
      canvas,
      center,
      w * 0.52,
      const [Color(0x33FFFFFF), Color(0x1AFEF08A), Color(0x00FEF08A)],
      const [0.0, 0.46, 1.0],
    );

    _sunBloom(
      canvas,
      center,
      sunR,
      core: const Color(0xFFFFFFFF),
      warm: const Color(0xFFFDE047),
      intensity: 1.0,
    );
  }

  void _paintSunset(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Cielo ambar con resplandor crepuscular.
    _ambient(
      canvas,
      Offset(w * 0.52, h * 0.60),
      w * 0.60,
      const [
        Color(0xEEFDE68A),
        Color(0xAAFB923C),
        Color(0x55EA580C),
        Color(0x00EA580C),
      ],
      const [0.0, 0.32, 0.66, 1.0],
    );
    _ambient(canvas, Offset(w * 0.50, h * 0.94), w * 0.46, const [
      Color(0x88EA580C),
      Color(0x00EA580C),
    ]);

    final center = Offset(
      w * (0.56 - 0.14 * progress),
      h * (0.44 + 0.16 * progress),
    );
    final sunR = w * 0.19;

    // Rayos crepusculares que se abren hacia arriba.
    _rays(
      canvas,
      center,
      sunR * 1.28,
      sunR * 2.55,
      color: const Color(0xFFFFE4B5).withValues(alpha: 0.42),
      count: 9,
      start: -math.pi * 0.92,
      sweep: math.pi * 1.02,
      width: math.max(0.7, w * 0.020),
      blur: w * 0.014,
    );

    _sunBloom(
      canvas,
      center,
      sunR,
      core: const Color(0xFFFFF7ED),
      warm: const Color(0xFFEA580C),
      intensity: 0.92,
    );
  }

  void _paintNight(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Velo nocturno muy tenue: sugiere la noche sin oscurecer el badge.
    _ambient(
      canvas,
      Offset(w * 0.50, h * 0.46),
      w * 0.50,
      const [Color(0x2E93B4D6), Color(0x1493B4D6), Color(0x0093B4D6)],
      const [0.0, 0.55, 1.0],
    );

    // Estrellas fijas: no parpadean para no distraer.
    for (final star in _stars) {
      canvas.drawCircle(
        Offset(w * star.dx, h * star.dy),
        math.max(0.3, w * star.radius),
        Paint()
          ..color = const Color(0xFF64748B)
              .withValues(alpha: star.alpha * 0.75),
      );
    }

    // La luna avanza lentamente y describe un arco durante la noche.
    final center = Offset(
      w * (0.44 + 0.14 * progress),
      h * (0.50 - 0.06 * math.sin(math.pi * progress)),
    );
    final moonR = w * 0.19;

    // Resplandor plateado alrededor de la luna.
    _ambient(
      canvas,
      center,
      moonR * 2.9,
      const [
        Color(0xCCE0E7FF),
        Color(0x775DB4F5),
        Color(0x225DB4F5),
        Color(0x005DB4F5),
      ],
      const [0.0, 0.32, 0.66, 1.0],
    );

    _moonBody(canvas, center, moonR);
  }

  /// Halo radial que se desvanece a transparente (sin borde visible).
  void _ambient(
    Canvas canvas,
    Offset center,
    double radius,
    List<Color> colors, [
    List<double>? stops,
  ]) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: colors,
          stops: stops,
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  /// Rayos suaves; el desenfoque evita el aspecto de lineas de caricatura.
  void _rays(
    Canvas canvas,
    Offset center,
    double inner,
    double outer, {
    required Color color,
    required int count,
    double start = 0,
    double sweep = math.pi * 2,
    required double width,
    double blur = 0,
  }) {
    final paint = Paint()
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    if (blur > 0) {
      paint.maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, blur);
    }

    for (var i = 0; i < count; i++) {
      final t = count == 1 ? 0.0 : i / count;
      final angle = start + sweep * t;
      final direction = Offset(math.cos(angle), math.sin(angle));
      final reach = outer * (0.92 + 0.08 * math.sin(i * 1.7));
      // Intensidad variable: la luz natural no tiene rayos identicos.
      final fade = 0.45 + 0.55 * math.sin((i + 1) * 1.9).abs();
      paint.color = color.withValues(alpha: color.a * fade);
      canvas.drawLine(
        center + direction * inner,
        center + direction * reach,
        paint,
      );
    }
  }

  /// Sol atmosferico: capas de luz que se disuelven antes del borde.
  ///
  /// No dibuja un disco con contorno. El nucleo pierde opacidad antes de
  /// llegar al radio y la corona exterior termina en transparente, de modo
  /// que la luz se funde con el fondo en lugar de leerse como una pelota.
  void _sunBloom(
    Canvas canvas,
    Offset center,
    double radius, {
    required Color core,
    required Color warm,
    double intensity = 1.0,
  }) {
    // Corona amplia de luz dispersa.
    _ambient(
      canvas,
      center,
      radius * 2.30,
      [
        warm.withValues(alpha: 0.30 * intensity),
        warm.withValues(alpha: 0.14 * intensity),
        warm.withValues(alpha: 0.00),
      ],
      const [0.0, 0.48, 1.0],
    );

    // Velo intermedio que une el nucleo con la atmosfera.
    _ambient(
      canvas,
      center,
      radius * 1.55,
      [
        core.withValues(alpha: 0.55 * intensity),
        warm.withValues(alpha: 0.30 * intensity),
        warm.withValues(alpha: 0.00),
      ],
      const [0.0, 0.42, 1.0],
    );

    // Nucleo luminoso sin borde: termina en transparente.
    _ambient(
      canvas,
      center,
      radius,
      [
        Colors.white.withValues(alpha: 0.98 * intensity),
        core.withValues(alpha: 0.92 * intensity),
        warm.withValues(alpha: 0.52 * intensity),
        warm.withValues(alpha: 0.00),
      ],
      const [0.0, 0.34, 0.66, 1.0],
    );

    // Destello especular difuso, ligeramente descentrado.
    canvas.drawCircle(
      center.translate(-radius * 0.22, -radius * 0.24),
      radius * 0.30,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.72 * intensity)
        ..maskFilter = ui.MaskFilter.blur(
          ui.BlurStyle.normal,
          math.max(0.6, radius * 0.24),
        ),
    );

    // Chispa calida que refuerza la dispersion de la luz.
    canvas.drawCircle(
      center.translate(radius * 0.18, radius * 0.16),
      radius * 0.10,
      Paint()
        ..color = warm.withValues(alpha: 0.55 * intensity)
        ..maskFilter = ui.MaskFilter.blur(
          ui.BlurStyle.normal,
          math.max(0.4, radius * 0.10),
        ),
    );
  }

  /// Luna atmosferica: halo plateado y cuerpo con el limbo desvanecido.
  ///
  /// El cuerpo no termina en un contorno solido; pierde opacidad antes del
  /// radio. Solo un arco de luz muy difuso sugiere el volumen.
  void _moonBody(Canvas canvas, Offset center, double radius) {
    // Halo frio amplio que se funde con el cielo nocturno.
    _ambient(
      canvas,
      center,
      radius * 2.45,
      const [Color(0x55E2E8FF), Color(0x267CC4F7), Color(0x007CC4F7)],
      const [0.0, 0.42, 1.0],
    );

    // Cuerpo luminoso con limbo desvanecido (sin borde duro).
    _ambient(
      canvas,
      center,
      radius,
      const [
        Color(0xFFFFFFFF),
        Color(0xFFF7FAFD),
        Color(0xCCDCE6F2),
        Color(0x00C6D2E2),
      ],
      const [0.0, 0.35, 0.66, 1.0],
    );

    // Sombra suave al lado inferior derecho para dar volumen.
    _ambient(
      canvas,
      center.translate(radius * 0.28, radius * 0.24),
      radius * 0.92,
      const [Color(0x000B1B33), Color(0x240B1B33), Color(0x000B1B33)],
      const [0.0, 0.60, 1.0],
    );

    // Lado iluminado: luz asimetrica, no un aro completo.
    _ambient(
      canvas,
      center.translate(-radius * 0.24, -radius * 0.26),
      radius * 0.58,
      const [Color(0x66FFFFFF), Color(0x00FFFFFF)],
      const [0.0, 1.0],
    );

    // Relieve: crateres apenas insinuados, sin bordes visibles.
    for (final crater in _craters) {
      final craterCenter =
          center + Offset(crater.dx * radius, crater.dy * radius);
      final craterR = crater.radius * radius;
      final craterRect = Rect.fromCircle(center: craterCenter, radius: craterR);
      canvas.drawCircle(
        craterCenter,
        craterR,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.30, -0.30),
            colors: [Color(0x3394A3B8), Color(0x44808FA6), Color(0x00808FA6)],
            stops: [0.0, 0.62, 1.0],
          ).createShader(craterRect),
      );
      canvas.drawCircle(
        craterCenter.translate(-craterR * 0.18, -craterR * 0.22),
        craterR * 0.48,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.26)
          ..maskFilter = ui.MaskFilter.blur(
            ui.BlurStyle.normal,
            craterR * 0.26,
          ),
      );
    }

    // Luz de limbo superior izquierda, abierta y difusa.
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius * 0.82),
      math.pi * 0.92,
      math.pi * 0.72,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.6, radius * 0.08)
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.38)
        ..maskFilter = ui.MaskFilter.blur(
          ui.BlurStyle.normal,
          math.max(0.6, radius * 0.10),
        ),
    );
  }

  /// Nube difusa de dos lobulos: solo sugiere atmosfera.
  void _cloud(Canvas canvas, Offset center, double width, double alpha) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: alpha)
      ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, width * 0.20);
    canvas.drawOval(
      Rect.fromCenter(center: center, width: width, height: width * 0.30),
      paint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(width * 0.16, -width * 0.10),
        width: width * 0.52,
        height: width * 0.26,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CelestialPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.progress != progress;

  static const List<({double dx, double dy, double radius, double alpha})>
  _stars = [
    (dx: 0.10, dy: 0.18, radius: 0.020, alpha: 0.90),
    (dx: 0.26, dy: 0.10, radius: 0.013, alpha: 0.65),
    (dx: 0.42, dy: 0.20, radius: 0.017, alpha: 0.80),
    (dx: 0.88, dy: 0.14, radius: 0.015, alpha: 0.70),
    (dx: 0.76, dy: 0.28, radius: 0.011, alpha: 0.55),
    (dx: 0.16, dy: 0.40, radius: 0.012, alpha: 0.60),
    (dx: 0.32, dy: 0.64, radius: 0.010, alpha: 0.45),
    (dx: 0.10, dy: 0.76, radius: 0.014, alpha: 0.55),
    (dx: 0.52, dy: 0.80, radius: 0.012, alpha: 0.50),
    (dx: 0.86, dy: 0.70, radius: 0.016, alpha: 0.62),
    (dx: 0.68, dy: 0.08, radius: 0.010, alpha: 0.50),
  ];

  static const List<({double dx, double dy, double radius})> _craters = [
    (dx: -0.35, dy: -0.28, radius: 0.20),
    (dx: 0.22, dy: -0.10, radius: 0.14),
    (dx: 0.05, dy: 0.34, radius: 0.17),
    (dx: -0.12, dy: 0.02, radius: 0.09),
    (dx: 0.44, dy: 0.28, radius: 0.08),
  ];
}
