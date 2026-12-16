import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/dashboard_snapshot.dart';

/// Comparacion de tickets creados vs. resueltos del periodo seleccionado.
class DashboardTrendChart extends StatelessWidget {
  const DashboardTrendChart({
    super.key,
    required this.points,
    this.height = 250,
  });

  final List<DashboardTrendPoint> points;
  final double height;

  static const Color _colorCreados = AppTheme.chartBar; // #0F4C81
  static const Color colorResueltos = Color(0xFF1D70A2);

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return SizedBox(
        height: height,
        child: const Center(
          child: Text('Sin datos para el período seleccionado.'),
        ),
      );
    }

    final colorScheme = Theme.of(context).colorScheme;
    final compacto = MediaQuery.sizeOf(context).width < 400;
    final maxValue = points
        .map(
          (point) =>
              point.creados > point.resueltos ? point.creados : point.resueltos,
        )
        .fold<int>(0, (prev, value) => value > prev ? value : prev);
    final top = (maxValue <= 4 ? 4 : maxValue + 1).toDouble();
    final interval = top <= 8 ? 1.0 : (top / 5).ceilToDouble();

    return SizedBox(
      height: height,
      child: Padding(
        // Margen derecho para que "Dic" no quede cortado en el borde.
        padding: const EdgeInsets.only(right: 16),
        child: LineChart(
          LineChartData(
            minX: 0,
            maxX: (points.length - 1).toDouble(),
            minY: 0,
            maxY: top,
            clipData: const FlClipData.all(),
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: interval,
              getDrawingHorizontalLine: (value) => FlLine(
                color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                strokeWidth: 1,
              ),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 30,
                  interval: interval,
                  getTitlesWidget: (value, meta) {
                    if (value < 0) return const SizedBox.shrink();
                    return SideTitleWidget(
                      axisSide: meta.axisSide,
                      space: 4,
                      child: Text(
                        value.toInt().toString(),
                        style: TextStyle(
                          fontSize: 10,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  },
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 30,
                  interval: 1,
                  getTitlesWidget: (value, meta) {
                    final index = value.round();
                    if ((value - index).abs() > 0.01 ||
                        index < 0 ||
                        index >= points.length) {
                      return const SizedBox.shrink();
                    }
                    return SideTitleWidget(
                      axisSide: meta.axisSide,
                      space: 6,
                      fitInside: SideTitleFitInsideData.fromTitleMeta(
                        meta,
                        distanceFromEdge: 0,
                      ),
                      child: Text(
                        points[index].label,
                        style: TextStyle(
                          fontSize: compacto ? 9 : 10,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            lineTouchData: LineTouchData(
              handleBuiltInTouches: true,
              touchSpotThreshold: 18,
              touchTooltipData: LineTouchTooltipData(
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipColor: (_) => const Color(0xFF24445C),
                tooltipRoundedRadius: 8,
                tooltipPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                getTooltipItems: (spots) {
                  if (spots.isEmpty) return const [];
                  final index = spots.first.x.round().clamp(
                    0,
                    points.length - 1,
                  );
                  final point = points[index];
                  return List<LineTooltipItem?>.generate(spots.length, (i) {
                    // Un solo tooltip combinado para evitar duplicados.
                    if (i != 0) return null;
                    return LineTooltipItem(
                      '${point.label}\n',
                      const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        height: 1.4,
                      ),
                      children: [
                        TextSpan(
                          text: 'Creados: ${point.creados}',
                          style: const TextStyle(
                            color: Color(0xFFD7E9FF),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        TextSpan(
                          text: '\nResueltos: ${point.resueltos}',
                          style: const TextStyle(
                            color: Color(0xFFBFE3F5),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    );
                  });
                },
              ),
              getTouchedSpotIndicator: (barData, spotIndexes) {
                return spotIndexes.map((index) {
                  final color = barData.color ?? _colorCreados;
                  return TouchedSpotIndicatorData(
                    FlLine(
                      color: color.withValues(alpha: 0.25),
                      strokeWidth: 1,
                      dashArray: const [4, 4],
                    ),
                    FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, bar, i) =>
                          FlDotCirclePainter(
                            radius: 4,
                            color: color,
                            strokeWidth: 2,
                            strokeColor: Colors.white,
                          ),
                    ),
                  );
                }).toList();
              },
            ),
            lineBarsData: [
              LineChartBarData(
                spots: [
                  for (var i = 0; i < points.length; i++)
                    FlSpot(i.toDouble(), points[i].creados.toDouble()),
                ],
                isCurved: true,
                curveSmoothness: 0.2,
                preventCurveOverShooting: true,
                preventCurveOvershootingThreshold: 8,
                color: _colorCreados,
                barWidth: 2.6,
                isStrokeCapRound: true,
                dotData: FlDotData(
                  show: true,
                  getDotPainter: (spot, percent, barData, index) =>
                      FlDotCirclePainter(
                        radius: 2.4,
                        color: _colorCreados,
                        strokeWidth: 1,
                        strokeColor: Colors.white,
                      ),
                ),
                belowBarData: BarAreaData(
                  show: true,
                  color: _colorCreados.withValues(alpha: 0.08),
                ),
              ),
              LineChartBarData(
                spots: [
                  for (var i = 0; i < points.length; i++)
                    FlSpot(i.toDouble(), points[i].resueltos.toDouble()),
                ],
                isCurved: true,
                curveSmoothness: 0.2,
                preventCurveOverShooting: true,
                preventCurveOvershootingThreshold: 8,
                color: colorResueltos,
                barWidth: 2.4,
                isStrokeCapRound: true,
                dashArray: const [6, 4],
                dotData: FlDotData(
                  show: true,
                  getDotPainter: (spot, percent, barData, index) =>
                      FlDotCirclePainter(
                        radius: 2.2,
                        color: colorResueltos,
                        strokeWidth: 1,
                        strokeColor: Colors.white,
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

/// Distribucion de incidencias por area de la planta.
class DashboardHorizontalBars extends StatelessWidget {
  const DashboardHorizontalBars({
    super.key,
    required this.items,
    this.color = AppTheme.chartBar,
    this.trackColor = AppTheme.chartBarTrack,
    this.maxItems = 7,
  });

  final List<DashboardDepartmentItem> items;
  final Color color;
  final Color trackColor;
  final int maxItems;

  @override
  Widget build(BuildContext context) {
    final visible = items.take(maxItems).toList();
    if (visible.isEmpty) {
      return const SizedBox(
        height: 120,
        child: Center(child: Text('Sin incidencias en el período.')),
      );
    }

    final max = visible
        .map((item) => item.total)
        .fold<int>(0, (prev, value) => value > prev ? value : prev);
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        for (final item in visible)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                SizedBox(
                  width: 116,
                  child: Text(
                    item.nombre,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: trackColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: max == 0 ? 0 : item.total / max,
                        child: Container(
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 28,
                  child: Text(
                    '${item.total}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
