import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/models/ticket_catalog.dart';
import '../../../../core/providers/catalogs_provider.dart';
import '../../../../core/services/report_downloader.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../assets/domain/entities/equipo.dart';
import '../../../assets/presentation/providers/assets_provider.dart';
import '../../../auth/domain/entities/usuario.dart';
import '../../../notifications/presentation/widgets/notifications_bell.dart';
import '../../../tickets/domain/entities/ticket.dart';
import '../../../tickets/presentation/providers/tickets_provider.dart';
import '../../data/services/report_exporters.dart';
import '../../domain/entities/report_models.dart';
import '../providers/reports_provider.dart';
import '../widgets/failure_chart_widget.dart';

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
    final now = DateTime.now();
    return '${now.year}${_twoDigits(now.month)}${_twoDigits(now.day)}'
        '_${_twoDigits(now.hour)}${_twoDigits(now.minute)}'
        '${_twoDigits(now.second)}';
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

    setState(() => _exporting = true);
    try {
      final filter = ref.read(reportFilterProvider);
      final catalog = ref.read(ticketCatalogProvider).value;
      final stamp = _stamp();
      final ReportFile file = type == ReportFileType.excel
          ? buildExcelReport(snapshot, filter, stamp, catalog)
          : await buildPdfReport(snapshot, filter, stamp, catalog);

      final destino = await saveReportBytes(
        file.bytes,
        file.name,
        mimeType: file.mimeType,
      );
      if (!mounted) return;
      showAppSnackBar(context, '${file.name} · $destino');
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
    final estados =
        ref.watch(ticketCatalogProvider).value?.activeEstados ??
        const <CatalogOption>[];
    final prioridades =
        ref.watch(ticketCatalogProvider).value?.activePrioridades ??
        const <CatalogOption>[];

    final anchoPantalla = MediaQuery.sizeOf(context).width;
    final esMovil = anchoPantalla < 600;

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
            style: Theme.of(context).appBarTheme.titleTextStyle?.copyWith(
                  fontSize: esMovil ? 18 : null,
                  fontWeight: FontWeight.w700,
                ) ??
                const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
        actions: [
          if (esMovil) ...[
            IconButton(
              tooltip: 'Exportar a Excel',
              onPressed: _exporting ? null : () => _export(ReportFileType.excel),
              icon: const Icon(Icons.table_view_rounded, size: 20),
              color: Theme.of(context).colorScheme.primary,
              constraints: const BoxConstraints.tightFor(width: 40, height: 48),
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
            ),
            IconButton(
              tooltip: 'Exportar a PDF',
              onPressed: _exporting ? null : () => _export(ReportFileType.pdf),
              icon: const Icon(Icons.picture_as_pdf_rounded, size: 20),
              color: Theme.of(context).colorScheme.primary,
              constraints: const BoxConstraints.tightFor(width: 40, height: 48),
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
            ),
          ] else ...[
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: FilledButton.icon(
                onPressed: _exporting ? null : () => _export(ReportFileType.excel),
                icon: const Icon(Icons.table_view_rounded, size: 18),
                label: const Text('Excel'),
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: FilledButton.icon(
                onPressed: _exporting ? null : () => _export(ReportFileType.pdf),
                icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                label: const Text('PDF'),
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
              ),
            ),
          ],
          IconButton(
            tooltip: 'Actualizar',
            onPressed: _exporting ? null : _refresh,
            icon: const Icon(Icons.refresh_rounded),
            constraints: esMovil
                ? const BoxConstraints.tightFor(width: 40, height: 48)
                : null,
            padding: esMovil ? EdgeInsets.zero : null,
            visualDensity: esMovil ? VisualDensity.compact : null,
          ),
          NotificationsBell(compact: esMovil),
        ],
      ),
      body: RefreshIndicator(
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
              onClearDesde: () =>
                  ref.read(reportFilterProvider.notifier).clearDesde(),
              onClearHasta: () =>
                  ref.read(reportFilterProvider.notifier).clearHasta(),
              onEstado: (value) =>
                  ref.read(reportFilterProvider.notifier).setEstado(value),
              onDepartamento: (id, nombre) => ref
                  .read(reportFilterProvider.notifier)
                  .setDepartamento(id, nombre),
              onPrioridad: (value) =>
                  ref.read(reportFilterProvider.notifier).setPrioridad(value),
              onTecnico: (id, nombre) =>
                  ref.read(reportFilterProvider.notifier).setTecnico(id, nombre),
              onReset: () => ref.read(reportFilterProvider.notifier).reset(),
            ),
            const SizedBox(height: 16),
            SectionCard(
              title: 'Vista previa de métricas',
              icon: Icons.insights_rounded,
              trailing: snapshot.value == null
                  ? null
                  : Text(
                      '${snapshot.value!.tickets.length} ticket(s)',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
              child: _asyncContent(snapshot, (data) {
                return _MetricsPreview(data: data);
              }),
            ),
            const SizedBox(height: 16),
            SectionCard(
              title: 'Resultados filtrados',
              icon: Icons.list_alt_rounded,
              child: _asyncContent(
                snapshot,
                (data) => _ResultsTable(tickets: data.tickets),
              ),
            ),
            const SizedBox(height: 16),
            _snapshotCard(
              title: 'Tickets por categoría',
              icon: Icons.category_outlined,
              value: snapshot,
              builder: (data) => CategoryBarChart(data: data.porCategoria),
            ),
            const SizedBox(height: 16),
            _snapshotCard(
              title: 'Tickets por prioridad',
              icon: Icons.flag_outlined,
              value: snapshot,
              builder: (data) => DistributionPieChart(
                data: data.porPrioridad,
                labelBuilder: PriorityBadge.labelFor,
                colors: const [
                  Color(0xFF2E7D32),
                  Color(0xFF1565C0),
                  Color(0xFFEF6C00),
                  Color(0xFFC62828),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _snapshotCard(
              title: 'Tickets por departamento',
              icon: Icons.apartment_rounded,
              value: snapshot,
              builder: (data) =>
                  CategoryBarChart(data: data.porDepartamento),
            ),
            const SizedBox(height: 16),
            _snapshotCard(
              title: 'Tickets por centro de costo',
              icon: Icons.account_tree_outlined,
              value: snapshot,
              builder: (data) =>
                  CategoryBarChart(data: data.porCentroCosto),
            ),
            const SizedBox(height: 16),
            _snapshotCard(
              title: 'Equipos con más fallas',
              icon: Icons.warning_amber_rounded,
              value: snapshot,
              builder: (data) => data.topEquipos.isEmpty
                  ? const Text('Sin datos disponibles.')
                  : _EquipmentTable(items: data.topEquipos),
            ),
            const SizedBox(height: 16),
            _snapshotCard(
              title: 'Solicitantes con más tickets',
              icon: Icons.people_outline_rounded,
              value: snapshot,
              builder: (data) => data.topRequesters.isEmpty
                  ? const Text('Sin datos disponibles.')
                  : _RequestersTable(items: data.topRequesters),
            ),
            const SizedBox(height: 16),
            _snapshotCard(
              title: 'Tiempos de resolución',
              icon: Icons.timer_outlined,
              value: snapshot,
              builder: (data) => data.tiemposResolucion.isEmpty
                  ? const Text('Sin datos disponibles.')
                  : _ResolutionTable(items: data.tiemposResolucion),
            ),
            const SizedBox(height: 16),
            _snapshotCard(
              title: 'Satisfacción de los solicitantes',
              icon: Icons.star_outline_rounded,
              value: snapshot,
              builder: (data) => _Satisfaction(satisfaccion: data.satisfaccion),
            ),
          ],
        ),
      ),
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
    required this.onClearDesde,
    required this.onClearHasta,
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
  final VoidCallback onClearDesde;
  final VoidCallback onClearHasta;
  final ValueChanged<String?> onEstado;
  final void Function(int? id, String? nombre) onDepartamento;
  final ValueChanged<String?> onPrioridad;
  final void Function(int? id, String? nombre) onTecnico;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    final esMovil = ancho < 600;
    final anchoCampo = esMovil
        ? (ancho - 64).clamp(200.0, 360.0).toDouble()
        : 210.0;
    final anchoFecha = esMovil ? anchoCampo - 52 : 210.0;

    return SectionCard(
      title: 'Filtros del informe',
      icon: Icons.filter_alt_rounded,
      trailing: TextButton.icon(
        onPressed: filter.tieneFiltros ? onReset : null,
        icon: const Icon(Icons.clear_all_rounded, size: 16),
        label: const Text('Limpiar'),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          SizedBox(
            width: anchoFecha,
            child: _DateButton(
              label: 'Desde',
              value: filter.desde,
              onTap: onDesde,
            ),
          ),
          SizedBox(
            width: esMovil ? 40 : 48,
            child: IconButton(
              tooltip: 'Quitar fecha desde',
              onPressed: filter.desde == null ? null : onClearDesde,
              icon: const Icon(Icons.event_busy_rounded, size: 18),
              constraints: const BoxConstraints.tightFor(height: 48),
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
            ),
          ),
          SizedBox(
            width: anchoFecha,
            child: _DateButton(
              label: 'Hasta',
              value: filter.hasta,
              onTap: onHasta,
            ),
          ),
          SizedBox(
            width: esMovil ? 40 : 48,
            child: IconButton(
              tooltip: 'Quitar fecha hasta',
              onPressed: filter.hasta == null ? null : onClearHasta,
              icon: const Icon(Icons.event_busy_rounded, size: 18),
              constraints: const BoxConstraints.tightFor(height: 48),
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
            ),
          ),
          SizedBox(
            width: anchoCampo,
            child: DropdownButtonFormField<String?>(
              initialValue: filter.estado,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Estado del ticket',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Todos los estados'),
                ),
                ...estados.map(
                  (estado) => DropdownMenuItem<String?>(
                    value: estado.clave,
                    child: Text(estado.etiqueta),
                  ),
                ),
              ],
              onChanged: onEstado,
            ),
          ),
          SizedBox(
            width: anchoCampo,
            child: DropdownButtonFormField<int?>(
              initialValue: filter.idDepartamento,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Departamento',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Todos los departamentos'),
                ),
                ...departamentos.map(
                  (departamento) => DropdownMenuItem<int?>(
                    value: departamento.idDepartamento,
                    child: Text(departamento.nombreDepartamento),
                  ),
                ),
              ],
              onChanged: (id) {
                final nombre = departamentos
                    .where((item) => item.idDepartamento == id)
                    .map((item) => item.nombreDepartamento)
                    .firstOrNull;
                onDepartamento(id, nombre);
              },
            ),
          ),
          SizedBox(
            width: anchoCampo,
            child: DropdownButtonFormField<String?>(
              initialValue: filter.prioridad,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Prioridad',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Todas las prioridades'),
                ),
                ...prioridades.map(
                  (prioridad) => DropdownMenuItem<String?>(
                    value: prioridad.clave,
                    child: Text(prioridad.etiqueta),
                  ),
                ),
              ],
              onChanged: onPrioridad,
            ),
          ),
          SizedBox(
            width: anchoCampo,
            child: DropdownButtonFormField<int?>(
              initialValue: filter.idTecnico,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Técnico asignado',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Todos los técnicos'),
                ),
                ...tecnicos.map(
                  (tecnico) => DropdownMenuItem<int?>(
                    value: tecnico.idUsuario,
                    child: Text(tecnico.nombreCompleto),
                  ),
                ),
              ],
              onChanged: (id) {
                final nombre = tecnicos
                    .where((item) => item.idUsuario == id)
                    .map((item) => item.nombreCompleto)
                    .firstOrNull;
                onTecnico(id, nombre);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final DateTime? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.calendar_month_outlined, size: 18),
      label: Text(
        value == null
            ? '$label: sin límite'
            : '$label: ${DateFormat('dd/MM/yyyy').format(value!)}',
        maxLines: 2,
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      ),
    );
  }
}

class _MetricsPreview extends StatelessWidget {
  const _MetricsPreview({required this.data});

  static const _navy = Color(0xFF0F3D5E);
  static const _ink = Color(0xFF0F172A);
  static const _border = Color(0xFFE2E8F0);
  static const _muted = Color(0xFF475569);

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
        final ancho = constraints.maxWidth;
        final columnas = ancho >= 280 ? 3 : 2;
        final anchoCelda = ancho / columnas;
        final filas = <List<_Metrica>>[];
        for (var i = 0; i < metricas.length; i += columnas) {
          filas.add(metricas.skip(i).take(columnas).toList());
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                color: Colors.white,
                child: Table(
                  columnWidths: {
                    for (var i = 0; i < columnas; i++)
                      i: FixedColumnWidth(anchoCelda),
                  },
                  border: TableBorder.all(color: _border, width: 1),
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  children: [
                    for (final fila in filas)
                      TableRow(
                        children: [
                          for (final metrica in fila)
                            _MetricaCell(metrica: metrica),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Totales por estado: ${data.totalesPorEstado.entries.map((entry) => '${StatusBadge.labelFor(entry.key)} ${entry.value}').join(' · ')}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: _muted,
                  ),
            ),
          ],
        );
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

class _MetricaCell extends StatelessWidget {
  const _MetricaCell({required this.metrica});

  final _Metrica metrica;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(metrica.icon, size: 14, color: _MetricsPreview._navy),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  metrica.label,
                  maxLines: 2,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _MetricsPreview._ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            metrica.value,
            style: const TextStyle(
              fontSize: 18,
              height: 1,
              fontWeight: FontWeight.w800,
              color: _MetricsPreview._ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultsTable extends StatelessWidget {
  const _ResultsTable({required this.tickets});

  static const _maxFilas = 50;

  final List<Ticket> tickets;

  @override
  Widget build(BuildContext context) {
    if (tickets.isEmpty) {
      return const Text('No hay tickets con los filtros seleccionados.');
    }

    final filas = tickets.take(_maxFilas).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          filas.length == tickets.length
              ? '${tickets.length} ticket(s) en el resultado.'
              : 'Mostrando ${filas.length} de ${tickets.length} ticket(s). '
                  'Exporta el informe para ver el detalle completo.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('Código')),
              DataColumn(label: Text('Fecha')),
              DataColumn(label: Text('Departamento')),
              DataColumn(label: Text('Empleado')),
              DataColumn(label: Text('Centro de costo')),
              DataColumn(label: Text('Equipo')),
              DataColumn(label: Text('Técnico')),
              DataColumn(label: Text('Prioridad')),
              DataColumn(label: Text('Estado')),
              DataColumn(label: Text('Asunto')),
              DataColumn(label: Text('Resolución')),
            ],
            rows: [
              for (final ticket in filas)
                DataRow(
                  cells: [
                    DataCell(Text(ticket.folio)),
                    DataCell(Text(formatFechaCorta(ticket.fechaCreacion))),
                    DataCell(Text(ticket.nombreDepartamento)),
                    DataCell(Text(ticket.empleadoLabel)),
                    DataCell(Text(ticket.areaCentroCostoLabel)),
                    DataCell(Text(ticket.nombreEquipo)),
                    DataCell(
                      Text(
                        ticket.tecnico?.trim().isNotEmpty == true
                            ? ticket.tecnico!
                            : 'Sin asignar',
                      ),
                    ),
                    DataCell(Text(PriorityBadge.labelFor(ticket.prioridad))),
                    DataCell(Text(StatusBadge.labelFor(ticket.estado))),
                    DataCell(
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 240),
                        child: Text(
                          ticket.asunto,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    DataCell(Text(formatFechaCorta(ticket.fechaResolucion))),
                  ],
                ),
            ],
          ),
        ),
      ],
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
                color: const Color(0xFF0B5FA5),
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
                backgroundColor: chartPalette[i % chartPalette.length]
                    .withValues(alpha: 0.14),
                child: Text(
                  '${i + 1}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: chartPalette[i % chartPalette.length],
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
                color: const Color(0xFF6A1B9A),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ResolutionTable extends StatelessWidget {
  const _ResolutionTable({required this.items});

  final List<ResolutionTime> items;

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
                      items[i].tecnico,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      '${items[i].nombreCategoria} · ${items[i].resueltos} resuelto(s)',
                      style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF00897B).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  formatDuracion(items[i].promedioMinutos),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF00695C),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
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
              color: const Color(0xFFF9A825),
            ),
            _SatisfactionStat(
              label: 'Encuestas',
              value: '${satisfaccion.totalEncuestas}',
              color: const Color(0xFF0B5FA5),
            ),
            _SatisfactionStat(
              label: 'Solucionados',
              value: '${satisfaccion.solucionados}',
              color: const Color(0xFF2E7D32),
            ),
            _SatisfactionStat(
              label: 'No solucionados',
              value: '${satisfaccion.noSolucionados}',
              color: const Color(0xFFC62828),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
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
