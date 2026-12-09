import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/tabular_text.dart';
import '../utils/honduras_time.dart';

/// Reloj flotante con la hora oficial de Honduras (UTC-6).
///
/// - Se actualiza cada segundo y cancela su [Timer] en [dispose].
/// - Usa numeros tabulares para que fecha, hora y segundos no se muevan ni
///   desborden en pantallas angostas.
/// - El icono cambia entre sol de manana, sol de tarde (con transicion de color
///   progresiva) y luna de noche.
class HondurasClock extends StatefulWidget {
  const HondurasClock({super.key, this.compact = false, this.plain = false});

  /// Modo compacto para pantallas angostas: oculta la fecha y reduce tamano.
  final bool compact;

  /// Sin tarjeta, borde ni sombra: se integra a la barra superior.
  final bool plain;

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
    final visual = _ClockVisual.resolve(
      phase,
      HondurasTime.afternoonProgress(_now),
    );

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
                _PhaseBadge(visual: visual, compact: compact),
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
      color: Colors.white,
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

/// Icono y paleta segun el momento del dia.
class _ClockVisual {
  const _ClockVisual({
    required this.icon,
    required this.iconColor,
    required this.background,
  });

  final IconData icon;
  final Color iconColor;
  final Color background;

  factory _ClockVisual.resolve(DayPhase phase, double afternoonProgress) {
    switch (phase) {
      case DayPhase.morning:
        return const _ClockVisual(
          icon: Icons.wb_sunny_rounded,
          iconColor: Color(0xFFF59E0B),
          background: Color(0xFFFEF3C7),
        );
      case DayPhase.afternoon:
        // El sol se intensifica hacia el atardecer: de ambar a naranja.
        final iconColor = Color.lerp(
          const Color(0xFFF59E0B),
          const Color(0xFFEA580C),
          afternoonProgress,
        )!;
        final background = Color.lerp(
          const Color(0xFFFEF3C7),
          const Color(0xFFFFEDD5),
          afternoonProgress,
        )!;
        return _ClockVisual(
          icon: afternoonProgress >= 0.75
              ? Icons.wb_twilight
              : Icons.wb_sunny_rounded,
          iconColor: iconColor,
          background: background,
        );
      case DayPhase.night:
        return const _ClockVisual(
          icon: Icons.nightlight_round,
          iconColor: AppTheme.primary,
          background: Color(0xFFE2E8F0),
        );
    }
  }
}

class _PhaseBadge extends StatelessWidget {
  const _PhaseBadge({required this.visual, this.compact = false});

  final _ClockVisual visual;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 26.0 : 30.0;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: visual.background,
        shape: BoxShape.circle,
        border: Border.all(color: visual.iconColor.withValues(alpha: 0.18)),
      ),
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(scale: animation, child: child),
          ),
          child: Icon(
            visual.icon,
            key: ValueKey<IconData>(visual.icon),
            size: compact ? 15 : 17,
            color: visual.iconColor,
          ),
        ),
      ),
    );
  }
}
