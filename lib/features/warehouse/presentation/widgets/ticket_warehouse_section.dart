import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/export/export_action.dart';
import '../../../../core/export/export_models.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../tickets/domain/entities/ticket.dart';
import '../../domain/entities/purchase_order_models.dart';
import '../providers/warehouse_provider.dart';

/// Sección "Detalle de consumo / Bodega" dentro del detalle de ticket.
/// Permite consultar catálogo (repuestos/herramientas), registrar consumo o
/// préstamo, y solicitar orden de compra cuando no hay stock.
class TicketWarehouseSection extends ConsumerStatefulWidget {
  const TicketWarehouseSection({super.key, required this.ticket});

  final Ticket ticket;

  @override
  ConsumerState<TicketWarehouseSection> createState() =>
      _TicketWarehouseSectionState();
}

class _TicketWarehouseSectionState
    extends ConsumerState<TicketWarehouseSection> {
  String _query = '';
  String _tipoFiltro = 'Todos';

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(warehouseProvider);
    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Text('No se pudo cargar bodega: $e'),
      data: (store) => _build(context, store),
    );
  }

  Widget _build(BuildContext context, WarehouseStoreData store) {
    final theme = Theme.of(context);
    final ticket = widget.ticket;
    final materials = store.materials.where((m) {
      final q = _query.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          m.codigo.toLowerCase().contains(q) ||
          m.nombre.toLowerCase().contains(q) ||
          m.categoria.toLowerCase().contains(q) ||
          m.ubicacion.toLowerCase().contains(q);
      final matchesTipo = _tipoFiltro == 'Todos' || m.tipo == _tipoFiltro;
      return matchesQuery && matchesTipo;
    }).toList();

    final movements = store.movements
        .where((m) => m.idTicket == ticket.idTicket)
        .toList();
    final requests = store.requests
        .where((r) => r.idTicket == ticket.idTicket)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded),
                  hintText: 'Buscar por código, nombre, categoría o ubicación',
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            const SizedBox(width: 8),
            DropdownButtonHideUnderline(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: AppTheme.border),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButton<String>(
                  value: _tipoFiltro,
                  items: const [
                    DropdownMenuItem(value: 'Todos', child: Text('Todos')),
                    DropdownMenuItem(
                      value: 'Repuesto / Consumible',
                      child: Text('Repuesto / Consumible'),
                    ),
                    DropdownMenuItem(
                      value: 'Herramienta',
                      child: Text('Herramienta'),
                    ),
                  ],
                  onChanged: (v) => setState(() => _tipoFiltro = v ?? 'Todos'),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.surfaceSubtle,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.border),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline_rounded,
                  size: 18, color: AppTheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Repuestos/consumibles se descuentan del stock. Las herramientas se registran como "En préstamo" (no descuento definitivo).',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: AppTheme.inkMuted),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (materials.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('No hay artículos que coincidan con el filtro.'),
          )
        else
          LayoutBuilder(builder: (context, constraints) {
            // Responsive: on narrow screens use cards; on wide use a table.
            if (constraints.maxWidth < 760) {
              return Column(
                children: [
                  for (final m in materials) _materialCard(context, m),
                ],
              );
            }
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: DataTable(
                  headingRowColor:
                      const WidgetStatePropertyAll(Color(0xFFF1F6FB)),
                  headingTextStyle: const TextStyle(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  dataTextStyle:
                      const TextStyle(fontSize: 12, color: AppTheme.ink),
                  columnSpacing: 18,
                  columns: const [
                    DataColumn(label: Text('Código')),
                    DataColumn(label: Text('Nombre')),
                    DataColumn(label: Text('Tipo')),
                    DataColumn(label: Text('Stock'), numeric: true),
                    DataColumn(label: Text('Ubicación')),
                    DataColumn(label: Text('Acción')),
                  ],
                  rows: [
                    for (final m in materials)
                      DataRow(cells: [
                        DataCell(Text(m.codigo)),
                        DataCell(SizedBox(
                          width: 220,
                          child: Text(m.nombre,
                              overflow: TextOverflow.ellipsis, maxLines: 2),
                        )),
                        DataCell(_tipoChip(m.tipo)),
                        DataCell(_stockCell(m)),
                        DataCell(SizedBox(
                          width: 180,
                          child: Text(m.ubicacion,
                              overflow: TextOverflow.ellipsis, maxLines: 2),
                        )),
                        DataCell(_actionForMaterial(context, m)),
                      ]),
                  ],
                ),
              ),
            );
          }),

        if (movements.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Consumos / préstamos registrados en este ticket',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final m in movements) _movementTile(context, m),
        ],
        if (requests.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Solicitudes de orden de compra (ticket)',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final r in requests) _requestTile(context, r),
        ],
      ],
    );
  }

  Widget _tipoChip(String tipo) {
    final esHerr = tipo.toLowerCase().contains('herramienta');
    final color = esHerr ? const Color(0xFF7C3AED) : AppTheme.primary;
    final bg = esHerr ? const Color(0xFFF5F3FF) : const Color(0xFFF1F6FB);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        esHerr ? 'Herramienta' : 'Repuesto / Consumible',
        style:
            TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }

  Widget _stockCell(WarehouseMaterial m) {
    final sinStock = m.stockBodega <= 0;
    return Text(
      '${m.stockBodega} ${m.unidad}',
      style: TextStyle(
        fontWeight: FontWeight.w700,
        color: sinStock ? AppTheme.danger : AppTheme.ink,
      ),
    );
  }

  Widget _actionForMaterial(BuildContext context, WarehouseMaterial m) {
    final sinStock = m.stockBodega <= 0;
    if (sinStock) {
      return Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const _StockAlertBadge(),
          FilledButton.tonalIcon(
            onPressed: () => _openPurchaseRequest(context, m),
            icon: const Icon(Icons.shopping_cart_outlined, size: 16),
            label: const Text('Solicitar orden de compra'),
            style: FilledButton.styleFrom(
              foregroundColor: AppTheme.primary,
              backgroundColor: const Color(0xFFF1F6FB),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      );
    }
    return FilledButton.icon(
      onPressed: () => _openConsumeDialog(context, m),
      icon: Icon(
        m.esHerramienta ? Icons.handyman_outlined : Icons.inventory_2_outlined,
        size: 16,
      ),
      label: Text(m.esHerramienta ? 'Registrar préstamo' : 'Registrar consumo'),
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  Widget _materialCard(BuildContext context, WarehouseMaterial m) {
    final sinStock = m.stockBodega <= 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: sinStock ? AppTheme.dangerBorder : AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('${m.codigo} · ${m.nombre}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: AppTheme.ink)),
              ),
              _tipoChip(m.tipo),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _kv('Stock', '${m.stockBodega} ${m.unidad}',
                  valueColor: sinStock ? AppTheme.danger : AppTheme.ink),
              _kv('Ubicación', m.ubicacion),
              _kv('Categoría', m.categoria),
            ],
          ),
          if (sinStock) ...[
            const SizedBox(height: 8),
            const _StockAlertBanner(),
          ],
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: _actionForMaterial(context, m),
          ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v, {Color? valueColor}) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(fontSize: 12, color: AppTheme.inkMuted),
        children: [
          TextSpan(text: '$k: ', style: const TextStyle(fontWeight: FontWeight.w600)),
          TextSpan(
            text: v,
            style: TextStyle(color: valueColor ?? AppTheme.ink),
          ),
        ],
      ),
    );
  }

  Widget _movementTile(BuildContext context, WarehouseMovement m) {
    final esPrestamo = m.esPrestamo;
    final activo = m.activoPrestamo;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            esPrestamo ? Icons.handyman_outlined : Icons.inventory_2_outlined,
            color: activo ? const Color(0xFF7C3AED) : AppTheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${m.codigo} - ${m.nombre}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  '${m.modo} · ${m.cantidad} ${m.tipo.contains("Herramienta") ? "unidad(es)" : "unidad(es)"} · Estado: ${m.estado}',
                  style: const TextStyle(fontSize: 12, color: AppTheme.inkMuted),
                ),
                Text(
                  'Por ${m.usuario} · ${formatFecha(m.fechaIso)} (Honduras UTC-6)',
                  style: const TextStyle(fontSize: 12, color: AppTheme.inkMuted),
                ),
                if (m.motivo.trim().isNotEmpty)
                  Text('Motivo: ${m.motivo}',
                      style:
                          const TextStyle(fontSize: 12, color: AppTheme.inkMuted)),
              ],
            ),
          ),
          if (activo)
            TextButton(
              onPressed: () => _returnLoan(context, m),
              child: const Text('Marcar devuelto'),
            ),
        ],
      ),
    );
  }

  Widget _requestTile(BuildContext context, PurchaseOrderRequest r) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F6FB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.shopping_cart_outlined, color: AppTheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${r.folioSolicitud} · ${r.estado}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  '${r.items.isNotEmpty ? r.items.first.material : "—"} · Cant.: ${r.totalCantidadSolicitada} · ${formatFecha(r.fechaCreacionIso)} (UTC-6)',
                  style: const TextStyle(fontSize: 12, color: AppTheme.inkMuted),
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: () => _exportRequest(context, r),
            icon: const Icon(Icons.print_outlined, size: 18),
            label: const Text('Imprimir / Exportar'),
          ),
        ],
      ),
    );
  }

  Future<void> _openConsumeDialog(
      BuildContext context, WarehouseMaterial material) async {
    final ticket = widget.ticket;
    final cantidadCtrl = TextEditingController(text: '1');
    final motivoCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final esHerramienta = material.esHerramienta;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(esHerramienta
            ? 'Registrar préstamo de herramienta'
            : 'Registrar consumo de bodega'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${material.codigo} · ${material.nombre}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    'Tipo: ${material.tipo} · Stock disponible: ${material.stockBodega} ${material.unidad}\nUbicación: ${material.ubicacion}',
                    style:
                        const TextStyle(fontSize: 12, color: AppTheme.inkMuted),
                  ),
                  if (esHerramienta) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F3FF),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFDDD6FE)),
                      ),
                      child: const Text(
                        'La herramienta se registrará como "En préstamo" y se descontará del disponible mientras no se devuelva (no es descuento definitivo).',
                        style: TextStyle(fontSize: 12, color: Color(0xFF5B21B6)),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: cantidadCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: 'Cantidad *',
                      helperText:
                          'Disponible: ${material.stockBodega} ${material.unidad}',
                    ),
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      if (n == null || n <= 0) return 'Ingresa una cantidad válida.';
                      if (n > material.stockBodega) {
                        return 'No puede ser mayor al stock disponible (${material.stockBodega}).';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: motivoCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Motivo / uso técnico *',
                      hintText: 'Describe para qué se usará en el ticket',
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'El motivo es obligatorio.' : null,
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() == true) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: Text(esHerramienta ? 'Registrar préstamo' : 'Descontar de bodega'),
          ),
        ],
      ),
    );

    if (ok != true) return;
    if (!mounted) return;
    final cantidad = int.parse(cantidadCtrl.text.trim());
    final error = await ref.read(warehouseProvider.notifier).registerMovement(
          idTicket: ticket.idTicket,
          folioTicket: ticket.folio,
          material: material,
          cantidad: cantidad,
          motivo: motivoCtrl.text,
        );
    if (!mounted) return;
    if (error != null) {
      showAppSnackBar(context, error, error: true);
      return;
    }
    showAppSnackBar(
      context,
      esHerramienta
          ? 'Herramienta registrada como "En préstamo" y descontada del disponible. Movimiento guardado en auditoría (Honduras UTC-6).'
          : 'Consumo registrado y stock descontado. Movimiento guardado en auditoría (Honduras UTC-6).',
    );
  }

  Future<void> _returnLoan(BuildContext context, WarehouseMovement m) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Marcar devolución'),
        content: Text(
            '¿Confirmas la devolución de ${m.codigo} - ${m.nombre} (${m.cantidad}) al stock de bodega?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Confirmar devolución')),
        ],
      ),
    );
    if (confirm != true) return;
    if (!mounted) return;
    await ref.read(warehouseProvider.notifier).returnLoan(movementId: m.id);
    if (!mounted) return;
    showAppSnackBar(context, 'Herramienta devuelta. Stock actualizado y registrado en auditoría.');
  }

  Future<void> _openPurchaseRequest(
      BuildContext context, WarehouseMaterial material) async {
    final ticket = widget.ticket;
    final cantidadCtrl = TextEditingController(text: '1');
    final motivoCtrl = TextEditingController();
    final notasCtrl = TextEditingController();
    String prioridad = 'Alta';
    final formKey = GlobalKey<FormState>();

    final created = await showDialog<PurchaseOrderRequest>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setLocal) {
        return AlertDialog(
          title: const Text('Solicitar orden de compra'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _StockAlertBanner(
                      message:
                          'Stock en 0 o insuficiente. Genera una solicitud de orden de compra vinculada a este ticket.',
                    ),
                    const SizedBox(height: 12),
                    _ReadOnlyField(label: 'Artículo / herramienta faltante', value: '${material.codigo} · ${material.nombre} (${material.tipo})'),
                    const SizedBox(height: 8),
                    _ReadOnlyField(label: 'Ticket vinculado', value: ticket.folio.isEmpty ? 'Ticket #${ticket.idTicket}' : ticket.folio),
                    const SizedBox(height: 8),
                    _ReadOnlyField(label: 'Stock actual', value: '${material.stockBodega} ${material.unidad}'),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: cantidadCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Cantidad solicitada * (número)',
                      ),
                      validator: (v) {
                        final n = int.tryParse((v ?? '').trim());
                        if (n == null || n <= 0) return 'Ingresa una cantidad numérica válida.';
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: prioridad,
                      decoration: const InputDecoration(labelText: 'Prioridad *'),
                      items: const [
                        DropdownMenuItem(value: 'Baja', child: Text('Baja')),
                        DropdownMenuItem(value: 'Media', child: Text('Media')),
                        DropdownMenuItem(value: 'Alta', child: Text('Alta')),
                        DropdownMenuItem(value: 'Crítica', child: Text('Crítica')),
                      ],
                      onChanged: (v) => setLocal(() => prioridad = v ?? 'Alta'),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: motivoCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Motivo técnico *',
                        hintText: 'Por qué se requiere la compra/reposición',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'El motivo técnico es obligatorio.'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: notasCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Notas (opcional)',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancelar')),
            FilledButton.icon(
              icon: const Icon(Icons.save_outlined),
              label: const Text('Guardar solicitud'),
              onPressed: () async {
                if (formKey.currentState?.validate() != true) return;
                final req = await ref.read(warehouseProvider.notifier).createPurchaseRequest(
                      idTicket: ticket.idTicket,
                      folioTicket: ticket.folio,
                      solicitante: ticket.solicitante,
                      departamento: ticket.nombreDepartamento,
                      equipoAfectado: '${ticket.codigoActivo} - ${ticket.nombreEquipo}',
                      material: material,
                      cantidadSolicitada: int.parse(cantidadCtrl.text.trim()),
                      motivoTecnico: motivoCtrl.text,
                      prioridad: prioridad,
                      notas: notasCtrl.text,
                    );
                if (ctx.mounted) Navigator.of(ctx).pop(req);
              },
            ),
          ],
        );
      }),
    );

    if (created == null) return;
    if (!mounted) return;
    showAppSnackBar(context, 'Solicitud ${created.folioSolicitud} creada y vinculada al ticket.');
    await _exportRequest(context, created);
  }

  Future<void> _exportRequest(BuildContext context, PurchaseOrderRequest r) async {
    await showExportDialog(
      context: context,
      buildDocument: (_) async => _buildPurchaseOrderDocument(r),
    );
  }

  ExportDocument _buildPurchaseOrderDocument(PurchaseOrderRequest r) {
    final now = formatAhoraHonduras(conSegundos: true);
    return ExportDocument(
      title: 'Solicitud de orden de compra / consumo',
      subtitle: 'Macsa Tickets · Bodega',
      folio: r.folioSolicitud,
      generatedAtIsoHonduras: now,
      generatedBy: r.solicitante.isEmpty ? 'Usuario del sistema' : r.solicitante,
      department: r.departamento.isEmpty ? '—' : r.departamento,
      fileBaseName: 'solicitud_compra_${_safe(r.folioSolicitud)}',
      meta: [
        ExportMeta(label: 'Ticket asociado', value: r.folioTicket.isEmpty ? '—' : r.folioTicket),
        ExportMeta(label: 'Estado', value: r.estado),
        ExportMeta(label: 'Solicitante', value: r.solicitante.isEmpty ? '—' : r.solicitante),
        ExportMeta(label: 'Equipo afectado', value: r.equipoAfectado.isEmpty ? '—' : r.equipoAfectado),
      ],
      sections: [
        ExportSection(
          title: 'Detalle de la solicitud',
          columns: const [ExportColumn('Campo', widthFlex: 1.2), ExportColumn('Valor', widthFlex: 2.8)],
          rows: [
            [ExportCell.text('Folio de solicitud'), ExportCell.text(r.folioSolicitud)],
            [ExportCell.text('Ticket asociado'), ExportCell.text(r.folioTicket)],
            [ExportCell.text('Fecha y hora (Honduras UTC-6)'), ExportCell.text(formatFecha(r.fechaCreacionIso))],
            [ExportCell.text('Solicitante'), ExportCell.text(r.solicitante)],
            [ExportCell.text('Departamento'), ExportCell.text(r.departamento)],
            [ExportCell.text('Equipo afectado'), ExportCell.text(r.equipoAfectado)],
            [ExportCell.text('Estado'), ExportCell.text(r.estado)],
            [ExportCell.text('Observaciones generales'), ExportCell.text(r.observacionesGenerales.trim().isEmpty ? '—' : r.observacionesGenerales.trim())],
          ],
        ),
        ExportSection(
          title: 'Artículos / materiales solicitados',
          columns: const [
            ExportColumn('Código', widthFlex: 1.0),
            ExportColumn('Artículo / herramienta', widthFlex: 2.2),
            ExportColumn('Tipo', widthFlex: 1.2),
            ExportColumn('Categoría', widthFlex: 1.1),
            ExportColumn('Unidad', widthFlex: 0.8),
            ExportColumn('Stock en bodega', widthFlex: 0.9, numeric: true),
            ExportColumn('Cantidad solicitada', widthFlex: 0.9, numeric: true),
            ExportColumn('Prioridad', widthFlex: 0.9),
            ExportColumn('Motivo técnico / observaciones', widthFlex: 2.0),
            ExportColumn('Estado', widthFlex: 1.0),
          ],
          rows: [
            for (final it in r.items)
              [
                ExportCell.text(it.codigo),
                ExportCell.text(it.material),
                ExportCell.text(it.tipo),
                ExportCell.text(it.categoria),
                ExportCell.text(it.unidad),
                ExportCell.intNum(it.stockBodega),
                ExportCell.intNum(it.cantidadSolicitada),
                ExportCell.text(it.prioridad),
                ExportCell.text(it.motivoObservaciones.trim().isEmpty ? '—' : it.motivoObservaciones.trim()),
                ExportCell.text(it.estado),
              ],
          ],
        ),
      ],
      signatureLines: const ['Solicitado por', 'Aprobado por', 'Recibido en Bodega'],
    );
  }

  static String _safe(String value) =>
      value.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_');
}

class _StockAlertBanner extends StatelessWidget {
  const _StockAlertBanner({this.message});
  final String? message;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.dangerSoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.dangerBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppTheme.danger, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message ?? 'Stock en 0. No se puede descontar: solicita una orden de compra.',
              style: const TextStyle(
                  color: AppTheme.danger, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _StockAlertBadge extends StatelessWidget {
  const _StockAlertBadge();
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.dangerSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.dangerBorder),
      ),
      child: const Text('Stock en 0',
          style: TextStyle(color: AppTheme.danger, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label, isDense: true),
      child: Text(value, style: const TextStyle(fontSize: 13)),
    );
  }
}
