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
  const HondurasClock({super.key, this.compact = false});

  /// Modo compacto para pantallas angostas: oculta la fecha y reduce tamano.
  final bool compact;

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
            padding: EdgeInsets.fromLTRB(
              compact ? 7 : 9,
              compact ? 5 : 7,
              compact ? 9 : 11,
              compact ? 5 : 7,
            ),
            decoration: BoxDecoration(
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

/// Coloca el reloj en una esquina segura y por encima de la navegacion.
///
/// El [IgnorePointer] garantiza que el reloj nunca consuma toques: los botones
/// y campos que queden debajo siguen respondiendo con normalidad.
class FloatingHondurasClock extends StatelessWidget {
  const FloatingHondurasClock({super.key});

  /// Ancho a partir del cual la app usa panel lateral (sin barra inferior).
  static const double _wideBreakpoint = 900;

  /// Ancho del panel lateral colapsado (900-1149 px).
  static const double _sidebarCollapsed = 84;

  /// Ancho del panel lateral extendido (>=1150 px).
  static const double _sidebarExtended = 224;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= _wideBreakpoint;
    final compact = !isWide;

    if (isWide) {
      // Web/escritorio: el menú lateral vive a la izquierda, así que el reloj
      // se desplaza al área de contenido (a la derecha del panel) para no
      // tapar ningún elemento del menú ni el FAB de la esquina inferior.
      final sidebar = width >= 1150 ? _sidebarExtended : _sidebarCollapsed;
      return Positioned.fill(
        child: SafeArea(
          child: Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: EdgeInsets.only(
                left: sidebar + 16,
                right: 16,
                bottom: 16,
              ),
              child: const IgnorePointer(child: HondurasClock()),
            ),
          ),
        ),
      );
    }

    // Android/pantallas angostas: barra de navegación inferior, por lo que el
    // reloj compacto se ancla arriba de la barra y a la derecha. Así no tapa
    // títulos alineados a la izquierda (p. ej. "Métricas") ni el menú lateral.
    return Positioned.fill(
      child: SafeArea(
        child: Align(
          alignment: Alignment.bottomRight,
          child: Padding(
            padding: const EdgeInsets.only(left: 12, right: 12, bottom: 86),
            child: IgnorePointer(child: HondurasClock(compact: compact)),
          ),
        ),
      ),
    );
  }
}

/// Franja inferior reservada para el reloj en pantallas angostas.
///
/// A diferencia del reloj flotante, esta franja ocupa espacio real en el
/// layout (debajo de la barra de navegacion) por lo que nunca se superpone con
/// tarjetas, titulos como "Metricas" ni con el contenido que se desplaza.
class HondurasClockFooter extends StatelessWidget {
  const HondurasClockFooter({super.key});

  /// Alto interno de la franja (sin contar el safe area del sistema).
  static const double contentHeight = 46;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppTheme.scaffoldBackground,
        border: Border(top: BorderSide(color: AppTheme.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: contentHeight,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: Alignment.centerRight,
              child: IgnorePointer(child: HondurasClock(compact: true)),
            ),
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
