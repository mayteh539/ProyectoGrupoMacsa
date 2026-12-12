import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/report_models.dart';

const List<Color> chartPalette = AppTheme.chartPalette;

class TrendLineChart extends StatelessWidget {
  const TrendLineChart({super.key, required this.points, this.height = 240});

  final List<TrendPoint> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return SizedBox(
        height: height,
        child: const Center(
          child: Text('Sin datos de tendencia para el periodo.'),
        ),
      );
    }

    final maxY = points
        .map((p) => p.total)
        .fold<int>(0, (prev, value) => value > prev ? value : prev);
    final top = (maxY <= 4 ? 4 : maxY + 1).toDouble();
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: (points.length - 1).toDouble(),
          minY: 0,
          maxY: top,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: top <= 8 ? 1 : (top / 5).ceilToDouble(),
            getDrawingHorizontalLine: (value) => FlLine(
              color: colorScheme.outlineVariant.withValues(alpha: 0.4),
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
                interval: top <= 8 ? 1 : (top / 5).ceilToDouble(),
                getTitlesWidget: (value, meta) => Text(
                  value.toInt().toString(),
                  style: TextStyle(
                    fontSize: 10,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: points.length <= 7
                    ? 1
                    : (points.length / 5).ceilToDouble(),
                getTitlesWidget: (value, meta) {
                  final index = value.round();
                  if (index < 0 || index >= points.length) {
                    return const SizedBox.shrink();
                  }
                  final dia = points[index].dia;
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      _shortDate(dia),
                      style: TextStyle(
                        fontSize: 10,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (spots) => spots
                  .map(
                    (spot) => LineTooltipItem(
                      '${_shortDate(points[spot.x.round()].dia)}\n'
                      'Creados: ${spot.y.toInt()}',
                      const TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  )
                  .toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (var i = 0; i < points.length; i++)
                  FlSpot(i.toDouble(), points[i].total.toDouble()),
              ],
              isCurved: true,
              curveSmoothness: 0.25,
              color: chartPalette.first,
              barWidth: 3,
              dotData: FlDotData(show: points.length <= 10),
              belowBarData: BarAreaData(
                show: true,
                color: chartPalette.first.withValues(alpha: 0.12),
              ),
            ),
            LineChartBarData(
              spots: [
                for (var i = 0; i < points.length; i++)
                  FlSpot(i.toDouble(), points[i].atendidos.toDouble()),
              ],
              isCurved: true,
              curveSmoothness: 0.25,
              color: AppTheme.chartBarSoft,
              barWidth: 2,
              dashArray: const [6, 4],
              dotData: const FlDotData(show: false),
            ),
          ],
        ),
      ),
    );
  }

  String _shortDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    return '${date.day}/${date.month}';
  }
}

class DistributionPieChart extends StatelessWidget {
  const DistributionPieChart({
    super.key,
    required this.data,
    this.height = 240,
    this.labelBuilder,
    this.colors = chartPalette,
    this.colorBuilder,
  });

  final List<CountByKey> data;
  final double height;
  final String Function(String clave)? labelBuilder;
  final List<Color> colors;
  final Color Function(String clave)? colorBuilder;

  Color _colorFor(int index) =>
      colorBuilder?.call(data[index].clave) ?? colors[index % colors.length];

  /// Elige texto claro u oscuro segun el brillo del segmento para que el
  /// numero conserve contraste alto en la escala semaforica.
  Color _titleColorFor(int index) => _colorFor(index).computeLuminance() > 0.3
      ? const Color(0xFF0F172A)
      : Colors.white;

  @override
  Widget build(BuildContext context) {
    final total = data.fold<int>(0, (prev, item) => prev + item.total);
    if (total == 0) {
      return SizedBox(
        height: height,
        child: const Center(child: Text('Sin datos para mostrar.')),
      );
    }

    final colorScheme = Theme.of(context).colorScheme;

    final pastel = PieChart(
      PieChartData(
        sectionsSpace: 2,
        centerSpaceRadius: 36,
        sections: [
          for (var i = 0; i < data.length; i++)
            PieChartSectionData(
              value: data[i].total.toDouble(),
              color: _colorFor(i),
              radius: 40,
              title: data[i].total.toString(),
              titleStyle: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: _titleColorFor(i),
              ),
            ),
        ],
      ),
    );

    final leyenda = SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < data.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: _colorFor(i),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      labelBuilder?.call(data[i].clave) ?? data[i].clave,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${data[i].total}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );

    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 400) {
            return Column(
              children: [
                Expanded(flex: 5, child: pastel),
                const SizedBox(height: 6),
                Expanded(flex: 4, child: leyenda),
              ],
            );
          }
          return Row(
            children: [
              Expanded(flex: 3, child: pastel),
              const SizedBox(width: 12),
              Expanded(flex: 4, child: leyenda),
            ],
          );
        },
      ),
    );
  }
}

class CategoryBarChart extends StatelessWidget {
  const CategoryBarChart({
    super.key,
    required this.data,
    this.height = 260,
    this.maxBars = 7,
    this.color = AppTheme.chartBar,
    this.horizontal = false,
  });

  final List<CountByKey> data;
  final double height;
  final int maxBars;
  final Color color;

  /// Barras horizontales ordenadas de mayor a menor. La vista vertical se
  /// conserva por defecto para no alterar las demas tarjetas del reporte.
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return SizedBox(
        height: height,
        child: const Center(child: Text('Sin datos para mostrar.')),
      );
    }

    if (horizontal) {
      return _HorizontalCategoryBarChart(
        data: data,
        height: height,
        maxBars: maxBars,
        color: color,
      );
    }

    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // En pantallas estrechas se muestran menos barras y etiquetas más
          // anchas para que no se corten con puntos suspensivos.
          final compacto = constraints.maxWidth < 420;
          final limite = compacto ? (maxBars < 4 ? maxBars : 4) : maxBars;
          final items = data.take(limite).toList();

          final maxValue = items
              .map((item) => item.total)
              .fold<int>(0, (prev, value) => value > prev ? value : prev);
          final top = (maxValue <= 4 ? 4 : maxValue + 1).toDouble();
          final anchoEtiqueta = compacto
              ? ((constraints.maxWidth - 48) / items.length).clamp(56.0, 84.0)
              : 64.0;

          return BarChart(
            BarChartData(
              maxY: top,
              alignment: BarChartAlignment.spaceAround,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: top <= 8 ? 1 : (top / 4).ceilToDouble(),
                getDrawingHorizontalLine: (value) => FlLine(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.4),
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
                    reservedSize: 28,
                    interval: top <= 8 ? 1 : (top / 4).ceilToDouble(),
                    getTitlesWidget: (value, meta) => Text(
                      value.toInt().toString(),
                      style: TextStyle(
                        fontSize: 10,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 46,
                    getTitlesWidget: (value, meta) {
                      final index = value.round();
                      if (index < 0 || index >= items.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: SizedBox(
                          width: anchoEtiqueta,
                          child: Text(
                            items[index].clave,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9.5,
                              height: 1.15,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                      BarTooltipItem(
                        '${items[groupIndex].clave}\n'
                        '${rod.toY.toInt()} ticket(s)',
                        const TextStyle(color: Colors.white, fontSize: 11),
                      ),
                ),
              ),
              barGroups: [
                for (var i = 0; i < items.length; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: items[i].total.toDouble(),
                        width: compacto ? 18 : 22,
                        color: color,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(6),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Barras horizontales para “Por categoría”: categorías a la izquierda,
/// escala inferior y barras ordenadas de mayor a menor.
class _HorizontalCategoryBarChart extends StatelessWidget {
  const _HorizontalCategoryBarChart({
    required this.data,
    required this.height,
    required this.maxBars,
    required this.color,
  });

  final List<CountByKey> data;
  final double height;
  final int maxBars;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final ordenadas = [...data]
      ..sort((a, b) {
        final porTotal = b.total.compareTo(a.total);
        return porTotal != 0 ? porTotal : a.clave.compareTo(b.clave);
      });
    final visibles = ordenadas.take(maxBars).toList(growable: false);
    final maxValue = visibles.fold<int>(
      0,
      (prev, item) => item.total > prev ? item.total : prev,
    );

    // Escala con 5 marcas exactas (0, 25 %, 50 %, 75 % y 100 %).
    final bruto = maxValue <= 4 ? 4 : maxValue + 1;
    final intervalo = bruto <= 8 ? 1 : (bruto / 4).ceil();
    final tope = (intervalo * 4).toDouble();
    final marcas = <int>[for (var i = 0; i <= 4; i++) intervalo * i];

    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final anchoEtiqueta = (constraints.maxWidth * 0.34)
              .clamp(92.0, 168.0)
              .toDouble();
          const anchoValor = 36.0;
          final altoBarra = visibles.length <= 4
              ? 20.0
              : (visibles.length <= 6 ? 17.0 : 14.0);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: anchoEtiqueta,
                      child: Column(
                        children: [
                          for (final item in visibles)
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 10),
                                  child: Tooltip(
                                    message: item.clave,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerRight,
                                      child: SizedBox(
                                        width: anchoEtiqueta - 10,
                                        child: Text(
                                          item.clave,
                                          textAlign: TextAlign.right,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            height: 1.15,
                                            fontWeight: FontWeight.w600,
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            right: anchoValor,
                            child: CustomPaint(
                              painter: _DottedVerticalGridPainter(
                                divisions: 4,
                                color: colorScheme.outlineVariant.withValues(
                                  alpha: 0.50,
                                ),
                              ),
                            ),
                          ),
                          Column(
                            children: [
                              for (final item in visibles)
                                Expanded(
                                  child: _HorizontalBarRow(
                                    total: item.total,
                                    maxTotal: tope,
                                    color: color,
                                    gutter: anchoValor,
                                    barHeight: altoBarra,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 20,
                child: Row(
                  children: [
                    SizedBox(width: anchoEtiqueta),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(
                          right: anchoValor,
                          left: 1,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (final marca in marcas)
                              Text(
                                '$marca',
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Fila de una barra horizontal con su valor a la derecha, sin encimarse.
class _HorizontalBarRow extends StatelessWidget {
  const _HorizontalBarRow({
    required this.total,
    required this.maxTotal,
    required this.color,
    required this.gutter,
    required this.barHeight,
  });

  final int total;
  final double maxTotal;
  final Color color;
  final double gutter;
  final double barHeight;

  @override
  Widget build(BuildContext context) {
    final fraccion = (total / maxTotal).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final util = (constraints.maxWidth - gutter).clamp(
          0.0,
          constraints.maxWidth,
        );
        final anchoBarra = util * fraccion;

        return Row(
          children: [
            SizedBox(
              width: anchoBarra,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  height: barHeight,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(2),
                      right: Radius.circular(6),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '$total',
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.fade,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Guias verticales punteadas que acompanan la escala de la grafica.
class _DottedVerticalGridPainter extends CustomPainter {
  const _DottedVerticalGridPainter({
    required this.divisions,
    required this.color,
  });

  final int divisions;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (divisions <= 0 || size.width <= 0 || size.height <= 0) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    const dash = 3.0;
    const gap = 4.0;

    for (var i = 0; i <= divisions; i++) {
      final x = size.width * i / divisions;
      var y = 0.0;
      while (y < size.height) {
        final bottom = y + dash < size.height ? y + dash : size.height;
        canvas.drawLine(Offset(x, y), Offset(x, bottom), paint);
        y += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DottedVerticalGridPainter oldDelegate) =>
      oldDelegate.divisions != divisions || oldDelegate.color != color;
}

class SatisfactionBarChart extends StatelessWidget {
  const SatisfactionBarChart({
    super.key,
    required this.data,
    this.height = 200,
  });

  final List<CountByKey> data;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return SizedBox(
        height: height,
        child: const Center(child: Text('Aun no hay encuestas respondidas.')),
      );
    }

    final maxValue = data
        .map((item) => item.total)
        .fold<int>(0, (prev, value) => value > prev ? value : prev);
    final top = (maxValue <= 3 ? 3 : maxValue + 1).toDouble();
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          maxY: top,
          alignment: BarChartAlignment.spaceAround,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: top <= 6 ? 1 : (top / 4).ceilToDouble(),
            getDrawingHorizontalLine: (value) => FlLine(
              color: colorScheme.outlineVariant.withValues(alpha: 0.4),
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
                reservedSize: 26,
                interval: top <= 6 ? 1 : (top / 4).ceilToDouble(),
                getTitlesWidget: (value, meta) => Text(
                  value.toInt().toString(),
                  style: TextStyle(
                    fontSize: 10,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                getTitlesWidget: (value, meta) {
                  final index = value.round();
                  if (index < 0 || index >= data.length) {
                    return const SizedBox.shrink();
                  }
                  final level = int.tryParse(data[index].clave) ?? index + 1;
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '$level',
                      style: TextStyle(
                        fontSize: 11,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < data.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: data[i].total.toDouble(),
                    width: 26,
                    color: AppTheme.chartBar,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class ChartLegendDot extends StatelessWidget {
  const ChartLegendDot({super.key, required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

String formatTrendLabel(String dia) {
  final date = DateTime.tryParse(dia);
  if (date == null) return dia;
  return formatFechaCorta(date.toIso8601String());
}
