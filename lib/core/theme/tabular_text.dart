import 'package:flutter/material.dart';

/// Numeros tabulares: cada digito ocupa el mismo ancho, de modo que fechas,
/// horas, marcas de tiempo y contadores de duracion no "bailan" al cambiar.
const List<FontFeature> kTabularFigures = <FontFeature>[
  FontFeature.tabularFigures(),
];

/// Aplica numeros tabulares a un estilo existente (o crea uno base).
TextStyle tabularFigures(TextStyle? base) =>
    (base ?? const TextStyle()).copyWith(fontFeatures: kTabularFigures);

/// Atajo para marcar un [TextStyle] como numerico tabular.
extension TabularFiguresX on TextStyle {
  TextStyle get tabular => copyWith(fontFeatures: kTabularFigures);
}
