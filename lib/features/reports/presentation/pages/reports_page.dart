import 'package:flutter/material.dart';

import '../../../../core/utils/honduras_time.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/models/ticket_catalog.dart';
import '../../../../core/providers/catalogs_provider.dart';
import '../../../../core/services/report_downloader.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../assets/domain/entities/equipo.dart';
import '../../../assets/presentation/providers/assets_provider.dart';
import '../../../auth/domain/entities/usuario.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/presentation/widgets/notifications_bell.dart';
import '../../../tickets/domain/entities/ticket.dart';
import '../../../tickets/presentation/providers/tickets_provider.dart';
import '../../data/services/report_exporters.dart';
import '../../domain/entities/report_models.dart';
import '../providers/reports_provider.dart';
import '../widgets/failure_chart_widget.dart';

/// Pildoras y leyendas de prioridad del informe con la escala semaforica:
/// verde = Baja, amarillo = Media, naranja = Alta, rojo = Critica.
Color _priorityColor(String clave) => AppTheme.priorityAccent(clave);

class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});

  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  bool _exporting = false;

  Future<void> _refresh() async {
    ref.invalidate(reportTicketsProvider);
    ref.invalidate(departamentosProvider);
    ref.invalidate(techniciansProvider);
    await ref.read(reportTicketsProvider.future);
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');

  String _stamp() {
    final now = HondurasTime.now();
    return '${now.year}${_twoDigits(now.month)}${_twoDigits(now.day)}'
        '_${_twoDigits(now.hour)}${_twoDigits(now.minute)}'
        '${_twoDigits(now.second)}';
  }

  /// Resumen legible de los filtros para el encabezado y la auditoria.
  String _resumenFiltros(ReportFilter filter) {
    final partes = <String>[];
    if (filter.desde != null || filter.hasta != null) {
      final desde = filter.desde == null
          ? 'inicio'
          : DateFormat('dd/MM/yyyy').format(filter.desde!);
      final hasta = filter.hasta == null
          ? 'hoy'
          : DateFormat('dd/MM/yyyy').format(filter.hasta!);
      partes.add('Fechas: $desde - $hasta');
    }
    if (filter.estado != null) {
      partes.add('Estado: ${StatusBadge.labelFor(filter.estado!)}');
    }
    if (filter.prioridad != null) {
      partes.add('Prioridad: ${PriorityBadge.labelFor(filter.prioridad!)}');
    }
    if (filter.idDepartamento != null) {
      partes.add(
        'Departamento: ${filter.departamentoNombre ?? 'ID ${filter.idDepartamento}'}',
      );
    }
    if (filter.idTecnico != null) {
      partes.add(
        'Técnico: ${filter.tecnicoNombre ?? 'ID ${filter.idTecnico}'}',
      );
    }
    return partes.isEmpty
        ? 'Sin filtros: todos los tickets'
        : partes.join(' · ');
  }

  Future<void> _export(ReportFileType type) async {
    final snapshot = ref.read(reportSnapshotProvider).value;
    if (snapshot == null) {
      showAppSnackBar(
        context,
        'Espera a que terminen de cargar los datos del informe.',
        error: true,
      );
      return;
    }

    final user = ref.read(authProvider).user;
    if (user != null && !user.puedeExportarReportes) {
      showAppSnackBar(
        context,
        'Su rol no tiene permiso para exportar informes.',
        error: true,
      );
      return;
    }

    setState(() => _exporting = true);
    try {
      final filter = ref.read(reportFilterProvider);
      final catalog = ref.read(ticketCatalogProvider).value;
      final stamp = _stamp();
      final filtros = _resumenFiltros(filter);
      final ReportFile file = type == ReportFileType.excel
          ? buildExcelReport(
              snapshot,
              filter,
              stamp,
              catalog: catalog,
              generatedBy: user?.nombreCompleto,
            )
          : await buildPdfReport(
              snapshot,
              filter,
              stamp,
              catalog: catalog,
              generatedBy: user?.nombreCompleto,
            );

      final destino = await saveReportBytes(
        file.bytes,
        file.name,
        mimeType: file.mimeType,
      );

      var avisoAuditoria = '';
      try {
        await ref
            .read(reportsRepositoryProvider)
            .registerExport(
              formato: type == ReportFileType.excel ? 'XLSX' : 'PDF',
              total: snapshot.tickets.length,
              filtros: filtros,
            );
      } catch (_) {
        avisoAuditoria = ' (no se pudo registrar en auditoría)';
      }

      if (!mounted) return;
      showAppSnackBar(context, '${file.name} · $destino$avisoAuditoria');
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'No se pudo descargar el informe: $error',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _pickDate({required bool desde}) async {
    final actual = ref.read(reportFilterProvider);
    final now = DateTime.now();
    final seleccionada = await showDatePicker(
      context: context,
      initialDate: (desde ? actual.desde : actual.hasta) ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1),
      helpText: desde ? 'Fecha desde' : 'Fecha hasta',
    );
    if (seleccionada == null || !mounted) return;

    final notifier = ref.read(reportFilterProvider.notifier);
    if (desde) {
      final hasta = ref.read(reportFilterProvider).hasta;
      if (hasta != null && seleccionada.isAfter(hasta)) {
        showAppSnackBar(
          context,
          'La fecha desde no puede ser posterior a la fecha hasta.',
          error: true,
        );
        return;
      }
      notifier.setDesde(seleccionada);
    } else {
      final inicio = ref.read(reportFilterProvider).desde;
      if (inicio != null && seleccionada.isBefore(inicio)) {
        showAppSnackBar(
          context,
          'La fecha hasta no puede ser anterior a la fecha desde.',
          error: true,
        );
        return;
      }
      notifier.setHasta(seleccionada);
    }
  }

  Widget _asyncContent<T>(
    AsyncValue<T> value,
    Widget Function(T data) builder,
  ) {
    return value.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text('Error: $error', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => ref.invalidate(reportTicketsProvider),
              child: const Text('Reintentar'),
            ),
          ],
        ),
      ),
      data: builder,
    );
  }

  Widget _snapshotCard({
    required String title,
    required IconData icon,
    required AsyncValue<ReportSnapshot> value,
    required Widget Function(ReportSnapshot snapshot) builder,
  }) {
    return SectionCard(
      title: title,
      icon: icon,
      child: _asyncContent(value, builder),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(reportFilterProvider);
    final snapshot = ref.watch(reportSnapshotProvider);
    final departamentos = ref.watch(departamentosProvider).value ?? const [];
    final tecnicos = ref.watch(techniciansProvider).value ?? const [];
    final catalog = ref.watch(ticketCatalogProvider).value;
    final estados = catalog?.activeEstados ?? const <CatalogOption>[];
    final prioridades = catalog?.activePrioridades ?? const <CatalogOption>[];

    final anchoPantalla = MediaQuery.sizeOf(context).width;
    final esMovil = anchoPantalla < 720;

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: EdgeInsets.only(left: esMovil ? 8 : 12),
          child: Image.asset(
            'assets/images/imagenTicket.png',
            width: esMovil ? 24 : 30,
            height: esMovil ? 24 : 30,
            fit: BoxFit.contain,
          ),
        ),
        titleSpacing: esMovil ? 4 : 16,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'Reportes',
            style:
                Theme.of(context).appBarTheme.titleTextStyle?.copyWith(
                  fontSize: esMovil ? 18 : null,
                  fontWeight: FontWeight.w700,
                ) ??
                const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
        actions: [
          if (esMovil) ...[
            AppHeaderActionButton(
              tooltip: 'Exportar a Excel',
              compact: true,
              onPressed: _exporting
                  ? null
                  : () => _export(ReportFileType.excel),
              icon: const Icon(Icons.table_view_rounded, size: 19),
            ),
            const SizedBox(width: 6),
            AppHeaderActionButton(
              tooltip: 'Exportar a PDF',
              compact: true,
              onPressed: _exporting ? null : () => _export(ReportFileType.pdf),
              icon: const Icon(Icons.picture_as_pdf_rounded, size: 19),
            ),
            const SizedBox(width: 6),
          ] else ...[
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilledButton.icon(
                onPressed: _exporting
                    ? null
                    : () => _export(ReportFileType.excel),
                icon: const Icon(Icons.table_view_rounded, size: 18),
                label: const Text('Excel'),
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: OutlinedButton.icon(
                onPressed: _exporting
                    ? null
                    : () => _export(ReportFileType.pdf),
                icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                label: const Text('PDF'),
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
              ),
            ),
          ],
          AppHeaderActionButton(
            tooltip: 'Actualizar',
            compact: esMovil,
            onPressed: _exporting ? null : _refresh,
            icon: Icon(Icons.refresh_rounded, size: esMovil ? 20 : 21),
          ),
          NotificationsBell(compact: esMovil),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1400),
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  _ReportFilters(
                    filter: filter,
                    departamentos: departamentos,
                    tecnicos: tecnicos,
                    estados: estados,
                    prioridades: prioridades,
                    onDesde: () => _pickDate(desde: true),
                    onHasta: () => _pickDate(desde: false),
                    onClearFechas: () =>
                        ref.read(reportFilterProvider.notifier).clearFechas(),
                    onEstado: (value) => ref
                        .read(reportFilterProvider.notifier)
                        .setEstado(value),
                    onDepartamento: (id, nombre) => ref
                        .read(reportFilterProvider.notifier)
                        .setDepartamento(id, nombre),
                    onPrioridad: (value) => ref
                        .read(reportFilterProvider.notifier)
                        .setPrioridad(value),
                    onTecnico: (id, nombre) => ref
                        .read(reportFilterProvider.notifier)
                        .setTecnico(id, nombre),
                    onReset: () =>
                        ref.read(reportFilterProvider.notifier).reset(),
                  ),
                  const SizedBox(height: 16),
                  SectionCard(
                    title: 'Métricas',
                    icon: Icons.insights_rounded,
                    child: _asyncContent(snapshot, (data) {
                      return _MetricsPreview(data: data);
                    }),
                  ),
                  const SizedBox(height: 16),
                  SectionCard(
                    title: 'Resultados',
                    icon: Icons.list_alt_rounded,
                    child: _asyncContent(
                      snapshot,
                      (data) => _ResultsTable(tickets: data.tickets),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _ChartGrid(
                    cards: [
                      _snapshotCard(
                        title: 'Por categoría',
                        icon: Icons.category_outlined,
                        value: snapshot,
                        builder: (data) => CategoryBarChart(
                          data: data.porCategoria,
                          horizontal: true,
                        ),
                      ),
                      _snapshotCard(
                        title: 'Por prioridad',
                        icon: Icons.flag_outlined,
                        value: snapshot,
                        builder: (data) => DistributionPieChart(
                          data: data.porPrioridad,
                          labelBuilder: PriorityBadge.labelFor,
                          colorBuilder: _priorityColor,
                        ),
                      ),
                      _snapshotCard(
                        title: 'Por departamento',
                        icon: Icons.apartment_rounded,
                        value: snapshot,
                        builder: (data) =>
                            CategoryBarChart(data: data.porDepartamento),
                      ),
                      _snapshotCard(
                        title: 'Por centro de costo',
                        icon: Icons.account_tree_outlined,
                        value: snapshot,
                        builder: (data) =>
                            CategoryBarChart(data: data.porCentroCosto),
                      ),
                      _snapshotCard(
                        title: 'Equipos con fallas',
                        icon: Icons.warning_amber_rounded,
                        value: snapshot,
                        builder: (data) => data.topEquipos.isEmpty
                            ? const Text('Sin datos disponibles.')
                            : _EquipmentTable(items: data.topEquipos),
                      ),
                      _snapshotCard(
                        title: 'Solicitantes frecuentes',
                        icon: Icons.people_outline_rounded,
                        value: snapshot,
                        builder: (data) => data.topRequesters.isEmpty
                            ? const Text('Sin datos disponibles.')
                            : _RequestersTable(items: data.topRequesters),
                      ),
                                            _snapshotCard(
                        title: 'Tiempos de atención y resolución',
                        icon: Icons.timer_outlined,
                        value: snapshot,
                        builder: (data) => _ResolutionMetricsPanel(snapshot: data),
                      ),
                      _snapshotCard(
                        title: 'Satisfacción',
                        icon: Icons.star_outline_rounded,
                        value: snapshot,
                        builder: (data) =>
                            _Satisfaction(satisfaccion: data.satisfaccion),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Distribuye las tarjetas de gráficos en 2 columnas en Web y 1 en Android.
class _ChartGrid extends StatelessWidget {
  const _ChartGrid({required this.cards});

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final dosColumnas = constraints.maxWidth >= 980;
        if (!dosColumnas) {
          return Column(
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(height: 16),
                cards[i],
              ],
            ],
          );
        }

        final filas = <Widget>[];
        for (var i = 0; i < cards.length; i += 2) {
          final tieneSegunda = i + 1 < cards.length;
          filas.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: cards[i]),
                const SizedBox(width: 16),
                Expanded(
                  child: tieneSegunda ? cards[i + 1] : const SizedBox.shrink(),
                ),
              ],
            ),
          );
          if (i + 2 < cards.length) {
            filas.add(const SizedBox(height: 16));
          }
        }
        return Column(children: filas);
      },
    );
  }
}

class _ReportFilters extends StatelessWidget {
  const _ReportFilters({
    required this.filter,
    required this.departamentos,
    required this.tecnicos,
    required this.estados,
    required this.prioridades,
    required this.onDesde,
    required this.onHasta,
    required this.onClearFechas,
    required this.onEstado,
    required this.onDepartamento,
    required this.onPrioridad,
    required this.onTecnico,
    required this.onReset,
  });

  final ReportFilter filter;
  final List<Departamento> departamentos;
  final List<Usuario> tecnicos;
  final List<CatalogOption> estados;
  final List<CatalogOption> prioridades;
  final VoidCallback onDesde;
  final VoidCallback onHasta;
  final VoidCallback onClearFechas;
  final ValueChanged<String?> onEstado;
  final void Function(int? id, String? nombre) onDepartamento;
  final ValueChanged<String?> onPrioridad;
  final void Function(int? id, String? nombre) onTecnico;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final esMovil = MediaQuery.sizeOf(context).width < 600;

    final limpiar = OutlinedButton.icon(
      onPressed: filter.tieneFiltros ? onReset : null,
      icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
      label: const Text('Limpiar'),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        backgroundColor: filter.tieneFiltros
            ? const Color(0xFFEAF2F7)
            : AppTheme.scaffoldBackground,
        foregroundColor: filter.tieneFiltros
            ? AppTheme.primary
            : AppTheme.inkMuted,
        side: BorderSide(
          color: filter.tieneFiltros
              ? AppTheme.primary.withValues(alpha: 0.25)
              : AppTheme.border,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(10)),
        ),
        textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
      ),
    );
    final limpiarCompacto = IconButton(
      tooltip: 'Limpiar filtros',
      onPressed: filter.tieneFiltros ? onReset : null,
      icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
      style: IconButton.styleFrom(
        backgroundColor: filter.tieneFiltros
            ? const Color(0xFFEAF2F7)
            : AppTheme.scaffoldBackground,
        foregroundColor: filter.tieneFiltros
            ? AppTheme.primary
            : AppTheme.inkMuted,
        side: BorderSide(
          color: filter.tieneFiltros
              ? AppTheme.primary.withValues(alpha: 0.25)
              : AppTheme.border,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(10)),
        ),
        minimumSize: const Size(36, 36),
        maximumSize: const Size(36, 36),
        padding: EdgeInsets.zero,
      ),
    );

    final rangoFechas = _DateRangeControl(
      desde: filter.desde,
      hasta: filter.hasta,
      onDesde: onDesde,
      onHasta: onHasta,
      onClear: filter.desde == null && filter.hasta == null
          ? null
          : onClearFechas,
    );

    final estadoItems = <DropdownMenuItem<String?>>[
      const DropdownMenuItem<String?>(value: null, child: Text('Todos')),
      ...estados.map(
        (estado) => DropdownMenuItem<String?>(
          value: estado.clave,
          child: Text(
            estado.etiqueta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    ];
    if (filter.estado != null &&
        !estados.any((estado) => estado.clave == filter.estado)) {
      estadoItems.add(
        DropdownMenuItem<String?>(
          value: filter.estado,
          child: Text(
            StatusBadge.labelFor(filter.estado!),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }

    final departamentoItems = <DropdownMenuItem<int?>>[
      const DropdownMenuItem<int?>(value: null, child: Text('Todos')),
      ...departamentos.map(
        (departamento) => DropdownMenuItem<int?>(
          value: departamento.idDepartamento,
          child: Text(
            departamento.nombreDepartamento,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    ];
    if (filter.idDepartamento != null &&
        !departamentos.any(
          (departamento) =>
              departamento.idDepartamento == filter.idDepartamento,
        )) {
      departamentoItems.add(
        DropdownMenuItem<int?>(
          value: filter.idDepartamento,
          child: Text(
            filter.departamentoNombre ?? 'Departamento',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }

    final prioridadItems = <DropdownMenuItem<String?>>[
      const DropdownMenuItem<String?>(value: null, child: Text('Todas')),
      ...prioridades.map(
        (prioridad) => DropdownMenuItem<String?>(
          value: prioridad.clave,
          child: Text(
            prioridad.etiqueta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    ];
    if (filter.prioridad != null &&
        !prioridades.any((prioridad) => prioridad.clave == filter.prioridad)) {
      prioridadItems.add(
        DropdownMenuItem<String?>(
          value: filter.prioridad,
          child: Text(
            PriorityBadge.labelFor(filter.prioridad!),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }

    final tecnicoItems = <DropdownMenuItem<int?>>[
      const DropdownMenuItem<int?>(value: null, child: Text('Todos')),
      ...tecnicos.map(
        (tecnico) => DropdownMenuItem<int?>(
          value: tecnico.idUsuario,
          child: Text(
            tecnico.nombreCompleto,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    ];
    if (filter.idTecnico != null &&
        !tecnicos.any((tecnico) => tecnico.idUsuario == filter.idTecnico)) {
      tecnicoItems.add(
        DropdownMenuItem<int?>(
          value: filter.idTecnico,
          child: Text(
            filter.tecnicoNombre ?? 'Técnico',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }

    final estadoField = DropdownButtonFormField<String?>(
      key: ValueKey('reporte-estado-${filter.estado}'),
      initialValue: filter.estado,
      isExpanded: true,
      decoration: _filterDecoration('Estado'),
      items: estadoItems,
      onChanged: onEstado,
    );

    final departamentoField = DropdownButtonFormField<int?>(
      key: ValueKey('reporte-departamento-${filter.idDepartamento}'),
      initialValue: filter.idDepartamento,
      isExpanded: true,
      decoration: _filterDecoration('Departamento'),
      items: departamentoItems,
      onChanged: (id) {
        final nombre = departamentos
            .where((item) => item.idDepartamento == id)
            .map((item) => item.nombreDepartamento)
            .firstOrNull;
        onDepartamento(id, nombre);
      },
    );

    final prioridadField = DropdownButtonFormField<String?>(
      key: ValueKey('reporte-prioridad-${filter.prioridad}'),
      initialValue: filter.prioridad,
      isExpanded: true,
      decoration: _filterDecoration('Prioridad'),
      items: prioridadItems,
      onChanged: onPrioridad,
    );

    final tecnicoField = DropdownButtonFormField<int?>(
      key: ValueKey('reporte-tecnico-${filter.idTecnico}'),
      initialValue: filter.idTecnico,
      isExpanded: true,
      decoration: _filterDecoration('Técnico'),
      items: tecnicoItems,
      onChanged: (id) {
        final nombre = tecnicos
            .where((item) => item.idUsuario == id)
            .map((item) => item.nombreCompleto)
            .firstOrNull;
        onTecnico(id, nombre);
      },
    );

    return SectionCard(
      title: 'Filtros',
      icon: Icons.filter_alt_rounded,
      trailing: esMovil ? limpiarCompacto : limpiar,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 1120) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(flex: 3, child: rangoFechas),
                const SizedBox(width: 10),
                Expanded(flex: 2, child: estadoField),
                const SizedBox(width: 10),
                Expanded(flex: 2, child: departamentoField),
                const SizedBox(width: 10),
                Expanded(flex: 2, child: prioridadField),
                const SizedBox(width: 10),
                Expanded(flex: 2, child: tecnicoField),
              ],
            );
          }

          final dosColumnas = constraints.maxWidth >= 620;
          final anchoItem = dosColumnas
              ? (constraints.maxWidth - 10) / 2
              : constraints.maxWidth;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SizedBox(width: constraints.maxWidth, child: rangoFechas),
              SizedBox(width: anchoItem, child: estadoField),
              SizedBox(width: anchoItem, child: departamentoField),
              SizedBox(width: anchoItem, child: prioridadField),
              SizedBox(width: anchoItem, child: tecnicoField),
            ],
          );
        },
      ),
    );
  }
}

InputDecoration _filterDecoration(String label) => InputDecoration(
  labelText: label,
  isDense: true,
  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
);

class _DateRangeControl extends StatelessWidget {
  const _DateRangeControl({
    required this.desde,
    required this.hasta,
    required this.onDesde,
    required this.onHasta,
    required this.onClear,
  });

  final DateTime? desde;
  final DateTime? hasta;
  final VoidCallback onDesde;
  final VoidCallback onHasta;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final formato = DateFormat('dd/MM/yy');
    final compacto = MediaQuery.sizeOf(context).width < 420;
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          SizedBox(width: compacto ? 8 : 10),
          Icon(
            Icons.calendar_month_outlined,
            size: compacto ? 15 : 17,
            color: AppTheme.secondary,
          ),
          SizedBox(width: compacto ? 2 : 6),
          Expanded(
            child: _DateSegment(
              label: 'Desde',
              value: desde == null ? 'Sin límite' : formato.format(desde!),
              onTap: onDesde,
            ),
          ),
          Container(width: 1, height: 24, color: AppTheme.border),
          Expanded(
            child: _DateSegment(
              label: 'Hasta',
              value: hasta == null ? 'Sin límite' : formato.format(hasta!),
              onTap: onHasta,
            ),
          ),
          if (onClear != null)
            IconButton(
              tooltip: 'Limpiar fechas',
              onPressed: onClear,
              icon: const Icon(Icons.close_rounded, size: 15),
              color: AppTheme.secondary,
              visualDensity: VisualDensity.compact,
              constraints: BoxConstraints.tightFor(
                width: compacto ? 28 : 34,
                height: 40,
              ),
              padding: EdgeInsets.zero,
            )
          else
            SizedBox(width: compacto ? 4 : 8),
        ],
      ),
    );
  }
}

class _DateSegment extends StatelessWidget {
  const _DateSegment({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: AppTheme.secondary,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricsPreview extends StatelessWidget {
  const _MetricsPreview({required this.data});

  final ReportSnapshot data;

  @override
  Widget build(BuildContext context) {
    final resumen = data.resumen;
    final metricas = <_Metrica>[
      _Metrica(
        'Total',
        '${resumen.totalTickets}',
        Icons.confirmation_number_rounded,
      ),
      _Metrica('Activos', '${resumen.activos}', Icons.pending_actions_rounded),
      _Metrica('En proceso', '${resumen.enProceso}', Icons.autorenew_rounded),
      _Metrica('Resueltos', '${resumen.resueltos}', Icons.task_alt_rounded),
      _Metrica('Cerrados', '${resumen.cerrados}', Icons.lock_outline_rounded),
      _Metrica(
        'Satisfacción',
        resumen.promedioSatisfaccion == null
            ? '—'
            : resumen.promedioSatisfaccion!.toStringAsFixed(1),
        Icons.star_outline_rounded,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columnas = constraints.maxWidth >= 1040
            ? 6
            : constraints.maxWidth >= 620
            ? 3
            : 2;
        const spacing = 10.0;

        final filas = <Widget>[];
        for (var i = 0; i < metricas.length; i += columnas) {
          final grupo = metricas.skip(i).take(columnas).toList();
          filas.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = 0; j < columnas; j++) ...[
                    if (j > 0) const SizedBox(width: spacing),
                    Expanded(
                      child: j < grupo.length
                          ? _MetricaTile(metrica: grupo[j])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          );
          if (i + columnas < metricas.length) {
            filas.add(const SizedBox(height: spacing));
          }
        }
        return Column(children: filas);
      },
    );
  }
}

class _Metrica {
  const _Metrica(this.label, this.value, this.icon);

  final String label;
  final String value;
  final IconData icon;
}

class _MetricaTile extends StatelessWidget {
  const _MetricaTile({required this.metrica});

  final _Metrica metrica;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: AppTheme.scaffoldBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(metrica.icon, size: 15, color: AppTheme.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  metrica.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.inkMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            metrica.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 20,
              height: 1.05,
              fontWeight: FontWeight.w800,
              color: AppTheme.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultsTable extends StatefulWidget {
  const _ResultsTable({required this.tickets});

  final List<Ticket> tickets;

  @override
  State<_ResultsTable> createState() => _ResultsTableState();
}

class _ResultsTableState extends State<_ResultsTable> {
  static const _maxFilas = 50;
  static const _anchoMinimo = 1240.0;

  final ScrollController _horizontalController = ScrollController();

  @override
  void dispose() {
    _horizontalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tickets = widget.tickets;
    if (tickets.isEmpty) {
      return const Text('Sin resultados.');
    }

    final filas = tickets.take(_maxFilas).toList();
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final anchoTabla = constraints.maxWidth < _anchoMinimo
              ? _anchoMinimo
              : constraints.maxWidth;
          return Scrollbar(
            controller: _horizontalController,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _horizontalController,
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: anchoTabla),
                child: DataTable(
                  headingRowColor: const WidgetStatePropertyAll(
                    AppTheme.surfaceSubtle,
                  ),
                  headingTextStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                  dataTextStyle: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.ink,
                  ),
                  horizontalMargin: 12,
                  columnSpacing: 16,
                  dataRowMinHeight: 44,
                  dataRowMaxHeight: 60,
                  columns: const [
                    DataColumn(label: Text('Código')),
                    DataColumn(label: Text('Fecha')),
                    DataColumn(label: Text('Departamento')),
                    DataColumn(label: Text('Empleado')),
                    DataColumn(label: Text('Centro costo')),
                    DataColumn(label: Text('Equipo')),
                    DataColumn(label: Text('Técnico')),
                    DataColumn(label: Text('Prioridad')),
                    DataColumn(label: Text('Estado')),
                    DataColumn(label: Text('Acción')),
                  ],
                  rows: [
                    for (final ticket in filas)
                      DataRow(
                        cells: [
                          DataCell(Text(ticket.folio)),
                          DataCell(
                            Text(formatFechaCorta(ticket.fechaCreacion)),
                          ),
                          DataCell(
                            _CeldaTexto(texto: ticket.nombreDepartamento),
                          ),
                          DataCell(_CeldaTexto(texto: ticket.empleadoLabel)),
                          DataCell(
                            _CeldaTexto(texto: ticket.areaCentroCostoLabel),
                          ),
                          DataCell(_CeldaTexto(texto: ticket.nombreEquipo)),
                          DataCell(
                            _CeldaTexto(
                              texto: ticket.tecnico?.trim().isNotEmpty == true
                                  ? ticket.tecnico!
                                  : 'Sin asignar',
                            ),
                          ),
                          DataCell(
                            Text(PriorityBadge.labelFor(ticket.prioridad)),
                          ),
                          DataCell(Text(StatusBadge.labelFor(ticket.estado))),
                          DataCell(
                            IconButton(
                              tooltip: 'Ver detalle del ticket',
                              onPressed: () => context.push(
                                '/tickets/${ticket.idTicket}'
                                '?folio=${Uri.encodeComponent(ticket.folio)}',
                              ),
                              icon: const Icon(
                                Icons.open_in_new_rounded,
                                size: 17,
                              ),
                              color: AppTheme.accentBlue,
                              visualDensity: VisualDensity.compact,
                              constraints: const BoxConstraints.tightFor(
                                width: 34,
                                height: 34,
                              ),
                              padding: EdgeInsets.zero,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Texto de celda con ancho acotado y elipsis para no romper la tabla.
class _CeldaTexto extends StatelessWidget {
  const _CeldaTexto({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 150),
      child: Text(
        texto,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12, color: AppTheme.ink),
      ),
    );
  }
}

class _EquipmentTable extends StatelessWidget {
  const _EquipmentTable({required this.items});

  final List<TopEquipment> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const Divider(height: 18),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      items[i].nombreEquipo,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      '${items[i].codigoActivo} · ${items[i].categoria} · '
                      '${items[i].nombreDepartamento}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              _CountPill(
                value: items[i].totalTickets,
                color: AppTheme.accentBlue,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _RequestersTable extends StatelessWidget {
  const _RequestersTable({required this.items});

  final List<TopRequester> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const Divider(height: 18),
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: AppTheme.accentTeal.withValues(alpha: 0.14),
                child: Text(
                  '${i + 1}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.accentTeal,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      items[i].nombreCompleto,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      '${items[i].usuario} · ${items[i].nombreDepartamento}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              _CountPill(
                value: items[i].totalTickets,
                color: AppTheme.accentTeal,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ResolutionMetricsPanel extends StatelessWidget {
  const _ResolutionMetricsPanel({required this.snapshot});

  final ReportSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final resumen = snapshot.resumen;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _MetricTile(
              label: 'Tiempo promedio de primera respuesta',
              value: formatDuracion(resumen.promedioMinutosPrimeraRespuesta),
              detail:
                  '${resumen.muestrasPrimeraRespuesta} ticket(s) con inicio de atención · Creación -> En proceso',
              icon: Icons.reply_outlined,
              color: AppTheme.accentTeal,
            ),
            _MetricTile(
              label: 'Tiempo promedio de resolución',
              value: formatDuracion(resumen.promedioMinutosResolucion),
              detail:
                  '${resumen.muestrasResolucion} ticket(s) resueltos con marca real · Creación -> Resuelto',
              icon: Icons.timer_outlined,
              color: AppTheme.primary,
            ),
            _MetricTile(
              label: 'Tiempo promedio externo',
              value: formatDuracion(resumen.promedioMinutosExterno),
              detail:
                  '${resumen.muestrasExternas} caso(s) con escalación y retorno · Tiempo del proveedor',
              icon: Icons.support_agent_outlined,
              color: AppTheme.accentTeal,
            ),
          ],
        ),
        const SizedBox(height: 16),
        const _SubsectionTitle('Por prioridad'),
        const SizedBox(height: 8),
        _PriorityResolutionBars(items: snapshot.tiemposResolucionPorPrioridad),
        const SizedBox(height: 16),
        const _SubsectionTitle('Por categoría'),
        const SizedBox(height: 8),
        _CategoryResolutionBars(items: snapshot.tiemposResolucion),
        const SizedBox(height: 16),
        const _SubsectionTitle('Tiempo externo por proveedor / sistema'),
        const SizedBox(height: 8),
        _CategoryResolutionBars(
          items: snapshot.tiemposExternos,
          unidad: 'caso(s)',
        ),
      ],
    );
  }
}

class _SubsectionTitle extends StatelessWidget {
  const _SubsectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppTheme.ink,
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    required this.detail,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final String detail;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 220, maxWidth: 360),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceSubtle,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: const TextStyle(fontSize: 10.5, color: AppTheme.inkMuted),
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

class _PriorityResolutionBars extends StatelessWidget {
  const _PriorityResolutionBars({required this.items});

  final List<TimeMetric> items;

  static Color _color(String key) => switch (key) {
        'CRITICA' => const Color(0xFFEF4444),
        'ALTA' => const Color(0xFFF97316),
        'MEDIA' => const Color(0xFFEAB308),
        'BAJA' => const Color(0xFF22C55E),
        _ => AppTheme.chartBar,
      };

  @override
  Widget build(BuildContext context) {
    final maxValue = items
        .map((item) => item.promedioMinutos ?? 0)
        .fold<double>(0, (a, b) => b > a ? b : a);
    return Column(
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final narrow = constraints.maxWidth < 460;
                final valueLabel = formatDuracion(item.promedioMinutos);
                final detail = '${item.muestras}/${item.total} con marca real';
                final bar = _MetricBar(
                  fraction:
                      maxValue == 0 ? 0 : (item.promedioMinutos ?? 0) / maxValue,
                  color: _color(item.key),
                );
                final label = Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: _color(item.key),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        valueLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.ink,
                        ),
                      ),
                    ),
                  ],
                );
                final meta = Text(
                  detail,
                  style: const TextStyle(fontSize: 10.5, color: AppTheme.inkMuted),
                );
                if (narrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      label,
                      const SizedBox(height: 4),
                      bar,
                      const SizedBox(height: 2),
                      meta,
                    ],
                  );
                }
                return Row(
                  children: [
                    SizedBox(width: 140, child: label),
                    const SizedBox(width: 10),
                    Expanded(child: bar),
                    const SizedBox(width: 10),
                    SizedBox(width: 130, child: meta),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }
}

class _CategoryResolutionBars extends StatelessWidget {
  const _CategoryResolutionBars({
    required this.items,
    this.unidad = 'ticket(s)',
  });

  final List<TimeMetric> items;
  final String unidad;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Text(
        'Sin datos disponibles.',
        style: TextStyle(color: AppTheme.inkMuted),
      );
    }
    final visible = items.take(8).toList();
    final maxValue = visible
        .map((item) => item.promedioMinutos ?? 0)
        .fold<double>(0, (a, b) => b > a ? b : a);
    return Column(
      children: [
        for (final item in visible)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final narrow = constraints.maxWidth < 460;
                final valueLabel = formatDuracion(item.promedioMinutos);
                final bar = _MetricBar(
                  fraction:
                      maxValue == 0 ? 0 : (item.promedioMinutos ?? 0) / maxValue,
                  color: AppTheme.chartBar,
                );
                final right = Text(
                  '$valueLabel · ${item.muestras} $unidad',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: AppTheme.inkMuted),
                );
                if (narrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      bar,
                      const SizedBox(height: 2),
                      right,
                    ],
                  );
                }
                return Row(
                  children: [
                    SizedBox(
                      width: 160,
                      child: Text(
                        item.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: bar),
                    const SizedBox(width: 10),
                    SizedBox(width: 150, child: right),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }
}

class _MetricBar extends StatelessWidget {
  const _MetricBar({required this.fraction, required this.color});

  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 10,
      decoration: BoxDecoration(
        color: AppTheme.chartBarTrack,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.border),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: fraction.clamp(0.0, 1.0),
          child: Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.value, required this.color});

  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$value',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _Satisfaction extends StatelessWidget {
  const _Satisfaction({required this.satisfaccion});

  final SatisfactionSummary satisfaccion;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 20,
          runSpacing: 12,
          children: [
            _SatisfactionStat(
              label: 'Promedio',
              value: satisfaccion.promedioSatisfaccion == null
                  ? '—'
                  : '${satisfaccion.promedioSatisfaccion!.toStringAsFixed(1)}/5',
              color: AppTheme.accentBlue,
            ),
            _SatisfactionStat(
              label: 'Encuestas',
              value: '${satisfaccion.totalEncuestas}',
              color: AppTheme.primary,
            ),
            _SatisfactionStat(
              label: 'Solucionados',
              value: '${satisfaccion.solucionados}',
              color: AppTheme.accentTeal,
            ),
            _SatisfactionStat(
              label: 'No solucionados',
              value: '${satisfaccion.noSolucionados}',
              color: AppTheme.danger,
            ),
          ],
        ),
        const SizedBox(height: 16),
        SatisfactionBarChart(data: satisfaccion.distribucion),
      ],
    );
  }
}

class _SatisfactionStat extends StatelessWidget {
  const _SatisfactionStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final esAlerta = color == AppTheme.danger;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: esAlerta ? AppTheme.dangerSoft : color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: esAlerta ? Border.all(color: AppTheme.dangerBorder) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(label, style: const TextStyle(fontSize: 10)),
        ],
      ),
    );
  }
}
