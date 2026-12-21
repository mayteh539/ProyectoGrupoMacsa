import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  // Unico color corporativo y sus tonos institucionales.
  static const Color primary = Color(0xFF1E56C8);
  static const Color primarySoft = Color(0xFF6E8BA1);

  // Secundarios neutros para acciones y navegacion no principal.
  static const Color secondary = Color(0xFF52637A);
  static const Color tertiary = accentTeal;
  static const Color success = accentTeal;
  static const Color seed = primary;
  static const Color accent = accentTeal;

  // Acentos institucionales para datos y estados.
  static const Color accentBlue = Color(0xFF0284C7);
  static const Color accentTeal = Color(0xFF0E7490);

  // Rojo corporativo suave para alertas e indicadores criticos: resalta sin
  // resultar agresivo. Se usa fondo, borde y texto/icono por separado.
  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color dangerBorder = Color(0xFFFECACA);

  // Aviso de ticket resuelto para el solicitante: morado suave, visible y
  // legible sobre las tarjetas blancas del tablero.
  static const Color resolved = Color(0xFF6D28D9);
  static const Color resolvedSoft = Color(0xFFF5F3FF);
  static const Color resolvedBorder = Color(0xFFDDD6FE);

  // Etiquetas de prioridad: fondo, borde y texto aplicados unicamente en la
  // pildora de prioridad; las tarjetas conservan fondo blanco y borde sutil.
  // La escala es semaforica de alto contraste: verde -> amarillo -> naranja ->
  // rojo, de modo que cada nivel se distingue de inmediato.
  // Acentos solidos para graficos, leyendas e indicadores principales.
  static const Color priorityLowAccent = Color(0xFF22C55E);
  static const Color priorityMediumAccent = Color(0xFFEAB308);
  static const Color priorityHighAccent = Color(0xFFF97316);
  static const Color priorityCriticalAccent = Color(0xFFEF4444);

  // Variantes suaves para la pildora: fondo, borde y texto legible.
  static const Color priorityLow = Color(0xFF166534);
  static const Color priorityLowSoft = Color(0xFFDCFCE7);
  static const Color priorityLowBorder = Color(0xFF4ADE80);
  static const Color priorityMedium = Color(0xFF854D0E);
  static const Color priorityMediumSoft = Color(0xFFFEF9C3);
  static const Color priorityMediumBorder = Color(0xFFFACC15);
  static const Color priorityHigh = Color(0xFF9A3412);
  static const Color priorityHighSoft = Color(0xFFFFEDD5);
  static const Color priorityHighBorder = Color(0xFFFB923C);
  static const Color priorityCritical = Color(0xFF991B1B);
  static const Color priorityCriticalSoft = Color(0xFFFEE2E2);
  static const Color priorityCriticalBorder = Color(0xFFF87171);

  /// Acento solido de la prioridad para graficos y leyendas.
  static Color priorityAccent(String prioridad) {
    return switch (prioridad.toUpperCase()) {
      'BAJA' => priorityLowAccent,
      'MEDIA' => priorityMediumAccent,
      'ALTA' => priorityHighAccent,
      'CRITICA' => priorityCriticalAccent,
      _ => secondary,
    };
  }

  static ({Color background, Color border, Color foreground}) priorityColors(
    String prioridad,
  ) {
    return switch (prioridad.toUpperCase()) {
      'BAJA' => (
        background: priorityLowSoft,
        border: priorityLowBorder,
        foreground: priorityLow,
      ),
      'MEDIA' => (
        background: priorityMediumSoft,
        border: priorityMediumBorder,
        foreground: priorityMedium,
      ),
      'ALTA' => (
        background: priorityHighSoft,
        border: priorityHighBorder,
        foreground: priorityHigh,
      ),
      'CRITICA' => (
        background: priorityCriticalSoft,
        border: priorityCriticalBorder,
        foreground: priorityCritical,
      ),
      _ => (background: surfaceSubtle, border: border, foreground: secondary),
    };
  }

  // Neutros de apoyo para texto, bordes y fondos secundarios.
  static const Color ink = Color(0xFF0F172A);
  static const Color inkMuted = Color(0xFF52637A);
  static const Color border = Color(0xFFC8D8E0);
  static const Color surfaceSubtle = Color(0xFFEAF1F8);

  // Superficies del marco de navegacion azulado.
  static const Color sidebarBackground = Color(0xFFEBF3FA);
  static const Color sidebarActive = Color(0xFFCBE1FA);

  // Azul Petroleo corporativo exigido por Soporte externo en acciones
  // principales (FAB) y series de graficas (Dashboard y Reportes).
  static const Color petroleum = Color(0xFF0F4C81);
  static const Color chartBar = petroleum;
  static const Color chartBarSoft = Color(0xFF4A7FB3);
  static const Color chartBarTrack = Color(0xFFE6EFF8);

  // Series para graficos: azul petroleo y tonos azulados sobrios.
  static const List<Color> chartPalette = [
    Color(0xFF0F4C81),
    Color(0xFF4A7FB3),
    Color(0xFF0E7490),
    Color(0xFF0284C7),
    Color(0xFF155E75),
    Color(0xFF52637A),
    Color(0xFF7C8FA3),
  ];

  // Fondo general claro y limpio
  static const Color scaffoldBackground = Color(0xFFF1F6FB);

  /// Tipografia base con numeros tabulares en todo el sistema: fechas, horas,
  /// marcas de tiempo y contadores de duracion quedan alineados en columnas.
  static TextTheme _tabularTextTheme(TextTheme base) {
    TextStyle? tabular(TextStyle? style) =>
        style?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return base.copyWith(
      displayLarge: tabular(base.displayLarge),
      displayMedium: tabular(base.displayMedium),
      displaySmall: tabular(base.displaySmall),
      headlineLarge: tabular(base.headlineLarge),
      headlineMedium: tabular(base.headlineMedium),
      headlineSmall: tabular(base.headlineSmall),
      titleLarge: tabular(base.titleLarge),
      titleMedium: tabular(base.titleMedium),
      titleSmall: tabular(base.titleSmall),
      bodyLarge: tabular(base.bodyLarge),
      bodyMedium: tabular(base.bodyMedium),
      bodySmall: tabular(base.bodySmall),
      labelLarge: tabular(base.labelLarge),
      labelMedium: tabular(base.labelMedium),
      labelSmall: tabular(base.labelSmall),
    );
  }

  static ThemeData get light {
    final baseColorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
    );

    final colorScheme = baseColorScheme.copyWith(
      primary: primary,
      onPrimary: Colors.white,
      secondary: secondary,
      onSecondary: Colors.white,
      tertiary: tertiary,
      onTertiary: Colors.white,
      surface: Colors.white,
      onSurface: ink,
      onSurfaceVariant: inkMuted,
      outline: const Color(0xFF94A3B8),
      outlineVariant: border,
      error: danger,
      onError: Colors.white,
      errorContainer: dangerSoft,
      onErrorContainer: danger,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackground,
      textTheme: _tabularTextTheme(Typography.material2021().black),
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        backgroundColor: scaffoldBackground,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: inkMuted, size: 22),
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: border),
        ),
      ),
      drawerTheme: const DrawerThemeData(backgroundColor: sidebarBackground),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: sidebarBackground,
        indicatorColor: sidebarActive,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
        selectedIconTheme: IconThemeData(color: primary, size: 22),
        unselectedIconTheme: IconThemeData(color: inkMuted, size: 22),
        selectedLabelTextStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: primary,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: inkMuted,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: sidebarBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 64,
        indicatorColor: sidebarActive,
        indicatorShape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: primary, size: 22);
          }
          return const IconThemeData(color: inkMuted, size: 22);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? primary : inkMuted,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        hoverColor: Colors.transparent,
        hintStyle: const TextStyle(color: inkMuted, fontSize: 13.5),
        labelStyle: const TextStyle(color: inkMuted, fontSize: 13.5),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: primary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: inkMuted,
          hoverColor: primary.withValues(alpha: 0.06),
          highlightColor: primary.withValues(alpha: 0.08),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
          ),
        ),
      ),
      // Boton principal: azul marino corporativo, sin elevacion y con
      // espaciado uniforme en cualquier tamano de pantalla.
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFFCBD5E1),
              disabledForegroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              textStyle: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.1,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ).copyWith(
              overlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
                if (states.contains(WidgetState.pressed)) {
                  return Colors.white.withValues(alpha: 0.18);
                }
                if (states.contains(WidgetState.hovered)) {
                  return Colors.white.withValues(alpha: 0.10);
                }
                return null;
              }),
            ),
      ),
      // Boton secundario: fondo blanco, borde sutil y texto azul marino.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              foregroundColor: primary,
              backgroundColor: Colors.white,
              disabledForegroundColor: inkMuted.withValues(alpha: 0.45),
              disabledBackgroundColor: scaffoldBackground,
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              side: const BorderSide(color: border),
              textStyle: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.1,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ).copyWith(
              overlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
                if (states.contains(WidgetState.pressed)) {
                  return primary.withValues(alpha: 0.10);
                }
                if (states.contains(WidgetState.hovered)) {
                  return primary.withValues(alpha: 0.05);
                }
                return null;
              }),
            ),
      ),
      // Botones elevados heredados: mismo acabado limpio en blanco.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          foregroundColor: primary,
          backgroundColor: Colors.white,
          disabledForegroundColor: inkMuted.withValues(alpha: 0.45),
          disabledBackgroundColor: scaffoldBackground,
          elevation: 0,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: const BorderSide(color: border),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      // Acciones terciarias: acento turquesa suave corporativo.
      textButtonTheme: TextButtonThemeData(
        style:
            TextButton.styleFrom(
              foregroundColor: accentTeal,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ).copyWith(
              overlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
                if (states.contains(WidgetState.pressed)) {
                  return accentTeal.withValues(alpha: 0.12);
                }
                if (states.contains(WidgetState.hovered)) {
                  return accentTeal.withValues(alpha: 0.06);
                }
                return null;
              }),
            ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: const Color(0xFFE6F4F7),
        checkmarkColor: accentTeal,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        pressElevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        side: WidgetStateBorderSide.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return BorderSide(color: accentTeal.withValues(alpha: 0.4));
          }
          return const BorderSide(color: border);
        }),
        labelStyle: WidgetStateTextStyle.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? accentTeal : ink,
          );
        }),
      ),
      dividerTheme: const DividerThemeData(color: border, space: 1),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
