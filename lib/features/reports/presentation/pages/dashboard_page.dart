import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../assets/domain/entities/equipo.dart';
import '../../../assets/presentation/providers/assets_provider.dart';
import '../../../notifications/presentation/widgets/notifications_bell.dart';
import '../../domain/entities/dashboard_snapshot.dart';
import '../providers/reports_provider.dart';
import '../widgets/dashboard_charts.dart';
import '../widgets/failure_chart_widget.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  Timer? _autoRefresh;

  @override
  void initState() {
    super.initState();
    // Además de los eventos Socket.io, el centro de mando se actualiza solo
    // para reflejar cambios que no generan notificacion.
    _autoRefresh = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) ref.invalidate(dashboardTicketsProvider);
    });
  }

  @override
  void dispose() {
    _autoRefresh?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(dashboardTicketsProvider);
    try {
      await ref.read(dashboardTicketsProvider.future);
    } catch (_) {
      // AppErrorView ya muestra el detalle del error.
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshotAsync = ref.watch(dashboardSnapshotProvider);
    final filter = ref.watch(dashboardFilterProvider);
    final departamentos =
        ref.watch(departamentosProvider).value ?? const <Departamento>[];

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Image.asset(
            'assets/images/imagenTicket.png',
            width: 30,
            height: 30,
            fit: BoxFit.contain,
          ),
        ),
        title: const Text('Centro de mando'),
        actions: [
          IconButton(
            tooltip: 'Actualizar ahora',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const NotificationsBell(),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            _FilterBar(filter: filter, departamentos: departamentos),
            const SizedBox(height: 16),
            snapshotAsync.when(
              loading: () => const AppLoadingView(
                message: 'Actualizando indicadores en tiempo real...',
              ),
              error: (error, _) =>
                  AppErrorView(message: error.toString(), onRetry: _refresh),
              data: (snapshot) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (snapshot.alertas.isNotEmpty) ...[
                    _AlertsBanner(
                      alerts: snapshot.alertas,
                      total: snapshot.kpis.criticosActivos,
                    ),
                    const SizedBox(height: 16),
                  ],
                  _KpiGrid(kpis: snapshot.kpis),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 900;
                      final tendencia = _Panel(
                        title: 'Tendencia de tickets',
                        subtitle: 'Creados vs. resueltos en el período',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Wrap(
                              spacing: 16,
                              children: [
                                ChartLegendDot(
                                  color: AppTheme.primary,
                                  label: 'Creados',
                                ),
                                ChartLegendDot(
                                  color: AppTheme.tertiary,
                                  label: 'Resueltos',
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            DashboardTrendChart(points: snapshot.tendencia),
                          ],
                        ),
                      );
                      final departamentosCard = _Panel(
                        title: 'Incidencias por departamento',
                        subtitle: 'Áreas con más solicitudes',
                        child: DashboardHorizontalBars(
                          items: snapshot.porDepartamento,
                        ),
                      );

                      if (!wide) {
                        return Column(
                          children: [
                            tendencia,
                            const SizedBox(height: 16),
                            departamentosCard,
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: tendencia),
                          const SizedBox(width: 16),
                          Expanded(flex: 2, child: departamentosCard),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 900;
                      final tecnicos = _Panel(
                        title: 'Carga y efectividad por técnico',
                        subtitle: 'Asignados y resueltos en el período',
                        child: snapshot.tecnicos.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.symmetric(vertical: 32),
                                child: Center(
                                  child: Text(
                                    'Sin técnicos con tickets en el período.',
                                  ),
                                ),
                              )
                            : Column(
                                children: [
                                  for (
                                    var i = 0;
                                    i < snapshot.tecnicos.length;
                                    i++
                                  ) ...[
                                    if (i > 0) const Divider(height: 18),
                                    _TechnicianRow(item: snapshot.tecnicos[i]),
                                  ],
                                ],
                              ),
                      );
                      final equipos = _Panel(
                        title: 'Top equipos con más fallas',
                        subtitle: 'Prioridad para mantenimiento preventivo',
                        child: snapshot.topEquipos.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.symmetric(vertical: 32),
                                child: Center(
                                  child: Text(
                                    'Sin equipos registrados en el período.',
                                  ),
                                ),
                              )
                            : Column(
                                children: [
                                  for (
                                    var i = 0;
                                    i < snapshot.topEquipos.length;
                                    i++
                                  ) ...[
                                    if (i > 0) const Divider(height: 18),
                                    _EquipmentRow(
                                      index: i + 1,
                                      equipo: snapshot.topEquipos[i],
                                    ),
                                  ],
                                ],
                              ),
                      );

                      if (!wide) {
                        return Column(
                          children: [
                            tecnicos,
                            const SizedBox(height: 16),
                            equipos,
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: tecnicos),
                          const SizedBox(width: 16),
                          Expanded(flex: 2, child: equipos),
                        ],
                      );
                    },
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

class _FilterBar extends ConsumerWidget {
  const _FilterBar({required this.filter, required this.departamentos});

  final DashboardFilterState filter;
  final List<Departamento> departamentos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final notifier = ref.read(dashboardFilterProvider.notifier);

    final opciones = <_DepartmentOption>[
      for (final departamento in departamentos)
        _DepartmentOption(
          nombre: departamento.nombreDepartamento,
          id: departamento.idDepartamento,
        ),
    ];
    if (filter.departamentoNombre != null &&
        !opciones.any((option) => option.nombre == filter.departamentoNombre)) {
      opciones.add(
        _DepartmentOption(
          nombre: filter.departamentoNombre!,
          id: filter.idDepartamento,
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppTheme.tertiary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'En vivo',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const Text(
            'Período',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          Wrap(
            spacing: 4,
            children: [
              for (final period in DashboardPeriod.values)
                ChoiceChip(
                  label: Text(period.label),
                  selected: filter.period == period,
                  visualDensity: VisualDensity.compact,
                  showCheckmark: false,
                  onSelected: (_) => notifier.setPeriod(period),
                ),
            ],
          ),
          const Text(
            'Departamento',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          SizedBox(
            width: 210,
            child: DropdownButton<String?>(
              value: filter.departamentoNombre,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              hint: const Text('Todos'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Todos'),
                ),
                for (final option in opciones)
                  DropdownMenuItem<String?>(
                    value: option.nombre,
                    child: Text(option.nombre, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (nombre) {
                if (nombre == null) {
                  notifier.setDepartamento();
                  return;
                }
                final opcion = opciones.firstWhere(
                  (option) => option.nombre == nombre,
                );
                notifier.setDepartamento(id: opcion.id, nombre: opcion.nombre);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DepartmentOption {
  const _DepartmentOption({required this.nombre, this.id});

  final String nombre;
  final int? id;
}

class _AlertsBanner extends StatelessWidget {
  const _AlertsBanner({required this.alerts, required this.total});

  final List<DashboardAlert> alerts;
  final int total;

  static const _alertColor = Color(0xFFC62828);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _alertColor.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.priority_high_rounded,
                size: 18,
                color: _alertColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$total ticket(s) crítico(s) o de alta prioridad sin atender',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _alertColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final alert in alerts)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    alert.folio,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${alert.asunto} · ${alert.departamento}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.kpis});

  final DashboardKpis kpis;

  @override
  Widget build(BuildContext context) {
    final items = [
      _KpiData(
        label: 'Tickets pendientes',
        value: '${kpis.pendientes}',
        caption: '${kpis.sinAsignar} sin asignar',
        icon: Icons.pending_actions_outlined,
        color: AppTheme.primary,
      ),
      _KpiData(
        label: 'Tiempo promedio de resolución',
        value: kpis.promedioResolucionMinutos == null
            ? '—'
            : formatDuracion(kpis.promedioResolucionMinutos),
        caption: 'Desde creación hasta resolución',
        icon: Icons.timer_outlined,
        color: AppTheme.primary,
      ),
      _KpiData(
        label: 'Tasa de resolución',
        value: '${kpis.tasaResolucion.toStringAsFixed(1)}%',
        caption: '${kpis.resueltos} de ${kpis.total} tickets',
        icon: Icons.task_alt_outlined,
        color: AppTheme.tertiary,
      ),
      _KpiData(
        label: 'Críticos / alta prioridad',
        value: '${kpis.criticosActivos}',
        caption: 'Requieren atención urgente',
        icon: Icons.priority_high_rounded,
        color: const Color(0xFFC62828),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 4
            : constraints.maxWidth >= 560
            ? 2
            : 1;
        const spacing = 12.0;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: _KpiCard(data: item),
              ),
          ],
        );
      },
    );
  }
}

class _KpiData {
  const _KpiData({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final Color color;
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.data});

  final _KpiData data;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: data.color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(data.icon, size: 18, color: data.color),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            data.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 26,
              height: 1.1,
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            data.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF191C1E),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            data.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF191C1E),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _TechnicianRow extends StatelessWidget {
  const _TechnicianRow({required this.item});

  final DashboardTechnicianItem item;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: AppTheme.primary.withValues(alpha: 0.10),
              child: const Icon(
                Icons.person_outline_rounded,
                size: 17,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                item.nombre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '${item.resueltos}/${item.asignados}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 6,
          decoration: BoxDecoration(
            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: item.efectividad,
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EquipmentRow extends StatelessWidget {
  const _EquipmentRow({required this.index, required this.equipo});

  final int index;
  final DashboardEquipmentItem equipo;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppTheme.primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$index',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppTheme.primary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                equipo.codigo.isEmpty ? equipo.nombre : equipo.codigo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${equipo.nombre} · ${equipo.departamento}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${equipo.total}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
            Text(
              '${equipo.abiertos} abiertos',
              style: TextStyle(
                fontSize: 10,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
