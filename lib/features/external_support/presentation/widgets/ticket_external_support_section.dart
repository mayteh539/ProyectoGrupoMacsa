import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../tickets/domain/entities/ticket.dart';
import '../../domain/entities/external_support_models.dart';
import '../providers/external_support_provider.dart';

/// Enlace de un ticket con Soporte externo: permite escalar cuando no se
/// resuelve con bodega y muestra el tiempo externo separado del tiempo de TI.
class TicketExternalSupportSection extends ConsumerWidget {
  const TicketExternalSupportSection({super.key, required this.ticket});

  final Ticket ticket;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(externalSupportProvider);
    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(8),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Text('No se pudo cargar soporte externo: $e'),
      data: (store) {
        final escalations = store.escalations
            .where((e) => e.idTicket == ticket.idTicket)
            .toList();
        return _Body(ticket: ticket, store: store, escalations: escalations);
      },
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.ticket,
    required this.store,
    required this.escalations,
  });

  final Ticket ticket;
  final ExternalSupportStoreData store;
  final List<ExternalEscalation> escalations;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tiMinutos = ticket.tiempoTrabajadoEfectivo ?? ticket.minutosResolucion;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                  'Escala este ticket a un proveedor externo cuando no se resuelva con repuestos/herramientas de bodega. '
                  'El tiempo externo se registra por separado del tiempo de TI.',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: AppTheme.inkMuted),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: () => _openEscalationDialog(context, ref),
              icon: const Icon(Icons.support_agent_outlined, size: 18),
              label: const Text('Escalar a soporte externo'),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => context.go('/soporte-externo'),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('Ver módulo Soporte externo'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            _MetricChip(
              label: 'Tiempo de TI (efectivo)',
              value: tiMinutos == null ? 'Sin datos' : formatDuracion(tiMinutos),
              icon: Icons.build_outlined,
              color: AppTheme.primary,
            ),
            _MetricChip(
              label: 'Tiempo externo acumulado',
              value: _externalTotalLabel(escalations),
              icon: Icons.schedule_rounded,
              color: const Color(0xFF7C3AED),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (escalations.isEmpty)
          const Text(
            'No hay escalaciones externas vinculadas a este ticket.',
            style: TextStyle(color: AppTheme.inkMuted),
          )
        else ...[
          Text('Escalaciones vinculadas',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final e in escalations) _EscalationTile(escalation: e),
        ],
      ],
    );
  }

  static String _externalTotalLabel(List<ExternalEscalation> items) {
    final mins = items
        .map((e) => e.minutosExternos)
        .whereType<double>()
        .fold<double>(0, (a, b) => a + b);
    if (mins <= 0 && items.any((e) => e.fechaRetornoIso == null)) {
      return items.isEmpty ? 'Sin datos' : 'En curso (sin retorno)';
    }
    if (mins <= 0) return 'Sin datos';
    return formatDuracion(mins.round());
  }

  Future<void> _openEscalationDialog(BuildContext context, WidgetRef ref) async {
    final providers = store.providers.where((p) => p.activo).toList();
    if (providers.isEmpty) {
      showAppSnackBar(
        context,
        'No hay proveedores externos activos. Registra uno en el módulo Soporte externo.',
        error: true,
      );
      return;
    }

    final folioCtrl = TextEditingController();
    final notaCtrl = TextEditingController();
    final motivoCtrl = TextEditingController();
    String? providerId = providers.first.id;
    ExternalEscalationStatus estado = ExternalEscalationStatus.escalado;
    DateTime fechaEscalacion = _hondurasWallNow();
    DateTime? fechaRetorno;
    final formKey = GlobalKey<FormState>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setLocal) {
        final selected = providers.where((p) => p.id == providerId).firstOrNull ?? providers.first;
        return AlertDialog(
          title: const Text('Escalar ticket a soporte externo'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ReadOnly(label: 'Ticket interno', value: ticket.folio.isEmpty ? 'Ticket #${ticket.idTicket}' : '${ticket.folio} · ${ticket.asunto}'),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: providerId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Proveedor / sistema externo *'),
                      items: [
                        for (final p in providers)
                          DropdownMenuItem(
                            value: p.id,
                            child: Text('${p.nombreSistema} — ${p.proveedor}', overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: (v) => setLocal(() => providerId = v),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: folioCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Folio / caso externo *',
                        hintText: 'Ej. INC-88991',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'El folio externo es obligatorio.' : null,
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<ExternalEscalationStatus>(
                      initialValue: estado,
                      decoration: const InputDecoration(labelText: 'Estado *'),
                      items: [
                        for (final s in ExternalEscalationStatus.values)
                          DropdownMenuItem(value: s, child: Text(s.label)),
                      ],
                      onChanged: (v) => setLocal(() => estado = v ?? estado),
                    ),
                    const SizedBox(height: 10),
                    _DateTimeField(
                      label: 'Fecha/hora de escalación (Honduras UTC-6) *',
                      value: fechaEscalacion,
                      onPick: () async {
                        final picked = await _pickDateTime(ctx, fechaEscalacion);
                        if (picked != null) setLocal(() => fechaEscalacion = picked);
                      },
                    ),
                    const SizedBox(height: 10),
                    _DateTimeField(
                      label: 'Fecha/hora de retorno (opcional)',
                      value: fechaRetorno,
                      onPick: () async {
                        final picked = await _pickDateTime(ctx, fechaRetorno ?? _hondurasWallNow());
                        if (picked != null) setLocal(() => fechaRetorno = picked);
                      },
                      onClear: fechaRetorno == null ? null : () => setLocal(() => fechaRetorno = null),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: notaCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Nota de seguimiento (opcional)'),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: motivoCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Motivo / contexto para auditoría *',
                        hintText: 'Ej. No se resolvió con repuestos/herramientas de bodega',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'El motivo es obligatorio.' : null,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Proveedor seleccionado: ${selected.proveedor} · ${selected.nombreSistema}',
                      style: const TextStyle(fontSize: 12, color: AppTheme.inkMuted),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
            FilledButton.icon(
              icon: const Icon(Icons.save_outlined),
              label: const Text('Guardar escalación'),
              onPressed: () {
                if (formKey.currentState?.validate() == true) Navigator.of(ctx).pop(true);
              },
            ),
          ],
        );
      }),
    );

    if (ok != true) return;
    final provider = providers.where((p) => p.id == providerId).firstOrNull ?? providers.first;
    await ref.read(externalSupportProvider.notifier).addEscalation(
          idTicket: ticket.idTicket,
          folioTicket: ticket.folio.isEmpty ? 'TCK-${ticket.idTicket}' : ticket.folio,
          provider: provider,
          folioExterno: folioCtrl.text,
          estado: estado,
          fechaEscalacion: fechaEscalacion,
          fechaRetorno: fechaRetorno,
          notaInicial: notaCtrl.text,
          motivo: motivoCtrl.text,
        );
    if (context.mounted) {
      showAppSnackBar(context, 'Ticket escalado a soporte externo. Registro guardado en bitácora/auditoría.');
    }
  }
}

class _EscalationTile extends StatelessWidget {
  const _EscalationTile({required this.escalation});
  final ExternalEscalation escalation;

  @override
  Widget build(BuildContext context) {
    final e = escalation;
    final externo = e.minutosExternos;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.support_agent_outlined, color: AppTheme.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text('${e.proveedor} · ${e.nombreSistema}', style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              _StatusPill(label: e.estado.label),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              _kv('Folio externo', e.folioExterno),
              _kv('Escalado', formatFecha(e.fechaEscalacionIso)),
              _kv('Retorno', e.fechaRetornoIso == null ? 'Pendiente' : formatFecha(e.fechaRetornoIso)),
              _kv('Tiempo externo', externo == null ? 'En curso / sin retorno' : formatDuracion(externo.round())),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Nota: este tiempo externo se contabiliza separado del tiempo de atención de TI.',
            style: TextStyle(fontSize: 11, color: AppTheme.inkMuted),
          ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) => RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 12, color: AppTheme.inkMuted),
          children: [
            TextSpan(text: '$k: ', style: const TextStyle(fontWeight: FontWeight.w600)),
            TextSpan(text: v, style: const TextStyle(color: AppTheme.ink)),
          ],
        ),
      );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F6FB),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.border),
      ),
      child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.primary)),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({required this.label, required this.value, required this.icon, required this.color});
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.inkMuted)),
              Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReadOnly extends StatelessWidget {
  const _ReadOnly({required this.label, required this.value});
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

class _DateTimeField extends StatelessWidget {
  const _DateTimeField({required this.label, required this.value, required this.onPick, this.onClear});
  final String label;
  final DateTime? value;
  final VoidCallback onPick;
  final VoidCallback? onClear;
  @override
  Widget build(BuildContext context) {
    final text = value == null ? 'Sin definir' : formatFecha(_toIsoWall(value!));
    return InkWell(
      onTap: onPick,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onClear != null)
                IconButton(onPressed: onClear, icon: const Icon(Icons.clear_rounded, size: 18)),
              const Padding(padding: EdgeInsets.only(right: 8), child: Icon(Icons.calendar_month_outlined, size: 18)),
            ],
          ),
        ),
        child: Text(text, style: const TextStyle(fontSize: 13)),
      ),
    );
  }
}

DateTime _hondurasWallNow() {
  final h = DateTime.now().toUtc().subtract(const Duration(hours: 6));
  return DateTime(h.year, h.month, h.day, h.hour, h.minute);
}

String _toIsoWall(DateTime d) => DateTime(d.year, d.month, d.day, d.hour, d.minute, d.second).toIso8601String();

Future<DateTime?> _pickDateTime(BuildContext context, DateTime initial) async {
  final date = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(2020),
    lastDate: DateTime(2100),
    helpText: 'Fecha (Honduras)',
  );
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute),
    helpText: 'Hora (Honduras UTC-6)',
  );
  if (time == null) return null;
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}
