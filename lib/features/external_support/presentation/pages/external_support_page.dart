import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/honduras_time.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../notifications/presentation/widgets/notifications_bell.dart';
import '../../../tickets/domain/entities/ticket.dart';
import '../../../tickets/presentation/providers/tickets_provider.dart';
import '../../domain/entities/external_support_models.dart';
import '../providers/external_support_provider.dart';

/// Fecha "de pared" en Honduras (UTC-6) sin bandera UTC, lista para elegirse
/// en un DatePicker y guardarse como ISO naive.
DateTime _hondurasWallNow() {
  final now = HondurasTime.now();
  return DateTime(
    now.year,
    now.month,
    now.day,
    now.hour,
    now.minute,
    now.second,
    now.millisecond,
  );
}

class ExternalSupportPage extends ConsumerStatefulWidget {
  const ExternalSupportPage({super.key});

  @override
  ConsumerState<ExternalSupportPage> createState() => _ExternalSupportPageState();
}

class _ExternalSupportPageState extends ConsumerState<ExternalSupportPage> {
  int _tab = 0; // 0 providers, 1 escalations, 2 bitacora

  @override
  Widget build(BuildContext context) {
    final dataAsync = ref.watch(externalSupportProvider);
    final compact = MediaQuery.sizeOf(context).width < 700;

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
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text('Soporte externo'),
        ),
        actions: [
          AppHeaderActionButton(
            tooltip: 'Actualizar',
            compact: compact,
            onPressed: () => ref.invalidate(externalSupportProvider),
            icon: Icon(Icons.refresh_rounded, size: compact ? 20 : 21),
          ),
          NotificationsBell(compact: compact),
        ],
      ),
      body: dataAsync.when(
        loading: () => const AppLoadingView(message: 'Cargando soporte externo...'),
        error: (e, _) => AppErrorView(
          message: e.toString(),
          onRetry: () => ref.invalidate(externalSupportProvider),
        ),
        data: (data) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              _buildHero(context),
              const SizedBox(height: 12),
              _Tabs(
                value: _tab,
                onChanged: (v) => setState(() => _tab = v),
              ),
              const SizedBox(height: 12),
              if (_tab == 0)
                _ProvidersSection(
                  providers: data.providers,
                  onAdd: () => _openProviderForm(context),
                  onEdit: (p) => _openProviderForm(context, existing: p),
                )
              else if (_tab == 1)
                _EscalationsSection(
                  escalations: data.escalations,
                  providers: data.providers,
                  onAdd: () => _openEscalationForm(context, data.providers),
                  onEdit: (e) => _openEscalationForm(context, data.providers, existing: e),
                )
              else
                const _AuditSection(),
            ],
          );
        },
      ),
      floatingActionButton: _tab == 2
          ? null
          : FloatingActionButton.extended(
              onPressed: () async {
                final data = ref.read(externalSupportProvider).value;
                if (_tab == 0) {
                  await _openProviderForm(context);
                } else {
                  await _openEscalationForm(context, data?.providers ?? const []);
                }
              },
              icon: const Icon(Icons.add_rounded),
              label: Text(_tab == 0 ? 'Nuevo proveedor' : 'Nueva escalación'),
            ),
    );
  }

  Widget _buildHero(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.support_agent_rounded, color: AppTheme.primary),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Escalaciones a proveedores externos',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Registra sistemas/proveedores, vincula tickets internos con casos externos y controla tiempos de respuesta externa (hora Honduras, UTC-6).',
                  style: TextStyle(fontSize: 12.5, color: AppTheme.inkMuted, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openProviderForm(BuildContext context, {ExternalProviderSystem? existing}) async {
    final nombreCtrl = TextEditingController(text: existing?.nombreSistema ?? '');
    final proveedorCtrl = TextEditingController(text: existing?.proveedor ?? '');
    final contactoCtrl = TextEditingController(text: existing?.contacto ?? '');
    final telefonoCtrl = TextEditingController(text: existing?.telefono ?? '');
    final correoCtrl = TextEditingController(text: existing?.correo ?? '');
    final horarioCtrl = TextEditingController(text: existing?.horarioUtc6 ?? '');
    final motivoCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Registrar proveedor/sistema' : 'Editar proveedor/sistema'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nombreCtrl,
                    decoration: const InputDecoration(labelText: 'Nombre del sistema *'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: proveedorCtrl,
                    decoration: const InputDecoration(labelText: 'Proveedor *'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: contactoCtrl,
                    decoration: const InputDecoration(labelText: 'Contacto'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: telefonoCtrl,
                    decoration: const InputDecoration(labelText: 'Teléfono'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: correoCtrl,
                    decoration: const InputDecoration(labelText: 'Correo'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: horarioCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Horario de referencia (UTC-6)',
                      hintText: 'Ej. Lun-Vie 8:00 a. m. - 5:00 p. m. (UTC-6)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: motivoCtrl,
                    decoration: const InputDecoration(labelText: 'Motivo del cambio *'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Indica el motivo (auditoría)' : null,
                    maxLines: 2,
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () {
            if (formKey.currentState?.validate() != true) return;
            Navigator.pop(ctx, true);
          }, child: const Text('Guardar')),
        ],
      ),
    );

    if (ok != true || !mounted) return;
    final notifier = ref.read(externalSupportProvider.notifier);
    try {
      if (existing == null) {
        await notifier.addProvider(
          nombreSistema: nombreCtrl.text,
          proveedor: proveedorCtrl.text,
          contacto: contactoCtrl.text,
          telefono: telefonoCtrl.text,
          correo: correoCtrl.text,
          horarioUtc6: horarioCtrl.text,
          motivo: motivoCtrl.text,
        );
      } else {
        await notifier.updateProvider(
          id: existing.id,
          nombreSistema: nombreCtrl.text,
          proveedor: proveedorCtrl.text,
          contacto: contactoCtrl.text,
          telefono: telefonoCtrl.text,
          correo: correoCtrl.text,
          horarioUtc6: horarioCtrl.text,
          motivo: motivoCtrl.text,
        );
      }
      if (!mounted || !context.mounted) return;
      showAppSnackBar(
        context,
        existing == null ? 'Proveedor registrado.' : 'Proveedor actualizado.',
      );
    } catch (e) {
      if (!mounted || !context.mounted) return;
      showAppSnackBar(context, e.toString(), error: true);
    }
  }

  Future<void> _openEscalationForm(
    BuildContext context,
    List<ExternalProviderSystem> providers, {
    ExternalEscalation? existing,
  }) async {
    if (providers.isEmpty) {
      showAppSnackBar(context, 'Primero registra un proveedor/sistema externo.', error: true);
      return;
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => _EscalationFormDialog(
        providers: providers,
        existing: existing,
      ),
    );
    if (result == true && mounted && context.mounted) {
      showAppSnackBar(
        context,
        existing == null ? 'Escalación registrada.' : 'Escalación actualizada.',
      );
    }
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, int i, IconData icon) {
      final selected = value == i;
      return ChoiceChip(
        selected: selected,
        showCheckmark: false,
        avatar: Icon(icon, size: 18, color: selected ? Colors.white : AppTheme.primary),
        label: Text(label),
        labelStyle: TextStyle(
          color: selected ? Colors.white : AppTheme.ink,
          fontWeight: FontWeight.w600,
        ),
        selectedColor: AppTheme.primary,
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppTheme.border),
        onSelected: (_) => onChanged(i),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        chip('Proveedores / sistemas', 0, Icons.dns_outlined),
        chip('Escalaciones de tickets', 1, Icons.link_outlined),
        chip('Bitácora local', 2, Icons.history_rounded),
      ],
    );
  }
}

class _ProvidersSection extends StatelessWidget {
  const _ProvidersSection({required this.providers, required this.onAdd, required this.onEdit});
  final List<ExternalProviderSystem> providers;
  final VoidCallback onAdd;
  final ValueChanged<ExternalProviderSystem> onEdit;

  @override
  Widget build(BuildContext context) {
    if (providers.isEmpty) {
      return _EmptyCard(
        icon: Icons.dns_outlined,
        title: 'Sin proveedores registrados',
        message: 'Agrega sistemas/proveedores externos para vincular escalaciones de tickets.',
        actionLabel: 'Nuevo proveedor',
        onAction: onAdd,
      );
    }
    return Column(
      children: [
        for (final p in providers) ...[
          _PanelCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.dns_outlined, color: AppTheme.primary, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.nombreSistema,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.ink)),
                          const SizedBox(height: 2),
                          Text(p.proveedor,
                              style: const TextStyle(fontSize: 12.5, color: AppTheme.inkMuted, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Editar',
                      onPressed: () => onEdit(p),
                      icon: const Icon(Icons.edit_outlined, color: AppTheme.primary),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _InfoChip(icon: Icons.person_outline, label: p.contacto.isEmpty ? 'Contacto: —' : p.contacto),
                    _InfoChip(icon: Icons.phone_outlined, label: p.telefono.isEmpty ? 'Tel.: —' : p.telefono),
                    _InfoChip(icon: Icons.email_outlined, label: p.correo.isEmpty ? 'Correo: —' : p.correo),
                    _InfoChip(
                      icon: Icons.schedule_outlined,
                      label: p.horarioUtc6.isEmpty ? 'Horario: — (UTC-6)' : '${p.horarioUtc6} (UTC-6)',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _EscalationsSection extends StatelessWidget {
  const _EscalationsSection({
    required this.escalations,
    required this.providers,
    required this.onAdd,
    required this.onEdit,
  });
  final List<ExternalEscalation> escalations;
  final List<ExternalProviderSystem> providers;
  final VoidCallback onAdd;
  final ValueChanged<ExternalEscalation> onEdit;

  @override
  Widget build(BuildContext context) {
    if (escalations.isEmpty) {
      return _EmptyCard(
        icon: Icons.link_outlined,
        title: 'Sin escalaciones registradas',
        message: 'Vincula un ticket interno con un folio/caso externo del proveedor.',
        actionLabel: 'Nueva escalación',
        onAction: onAdd,
      );
    }
    return Column(
      children: [
        for (final e in escalations) ...[
          _PanelCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      fit: FlexFit.loose,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: _StatusPill(status: e.estado),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${e.folioTicket}  ·  Caso externo: ${e.folioExterno}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.ink),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${e.nombreSistema} — ${e.proveedor}',
                            style: const TextStyle(fontSize: 12.5, color: AppTheme.inkMuted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Editar / seguimiento',
                      onPressed: () => onEdit(e),
                      icon: const Icon(Icons.edit_note_outlined, color: AppTheme.primary),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _InfoChip(icon: Icons.outbound_outlined, label: 'Escalado: ${formatFecha(e.fechaEscalacionIso)}'),
                    _InfoChip(
                      icon: Icons.call_received_outlined,
                      label: 'Retorno: ${e.fechaRetornoIso == null ? 'Pendiente' : formatFecha(e.fechaRetornoIso)}',
                    ),
                    _InfoChip(
                      icon: Icons.timelapse_outlined,
                      label: 'Tiempo externo: ${formatDuracion(e.minutosExternos)}',
                    ),
                  ],
                ),
                if (e.notas.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Divider(height: 1),
                  const SizedBox(height: 8),
                  const Text('Notas de seguimiento',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.ink)),
                  const SizedBox(height: 6),
                  for (final n in e.notas.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.sticky_note_2_outlined, size: 16, color: AppTheme.inkMuted),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${formatFecha(n.fechaHoraIso)} · ${n.autor}: ${n.texto}',
                              style: const TextStyle(fontSize: 12, color: AppTheme.inkMuted, height: 1.3),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (e.notas.length > 3)
                    Text('(+${e.notas.length - 3} nota(s) más)',
                        style: const TextStyle(fontSize: 11, color: AppTheme.inkMuted)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});
  final ExternalEscalationStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      ExternalEscalationStatus.escalado => (const Color(0xFFFFF7ED), const Color(0xFFC2410C)),
      ExternalEscalationStatus.enRevisionExterna => (const Color(0xFFEFF6FF), const Color(0xFF1D4ED8)),
      ExternalEscalationStatus.respondido => (const Color(0xFFECFEFF), AppTheme.accentTeal),
      ExternalEscalationStatus.cerrado => (const Color(0xFFF0FDF4), const Color(0xFF15803D)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Text(status.label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}

class _AuditSection extends ConsumerWidget {
  const _AuditSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auditAsync = ref.watch(externalSupportAuditProvider);
    return auditAsync.when(
      loading: () => const AppLoadingView(message: 'Cargando bitácora...'),
      error: (e, _) => AppErrorView(message: e.toString(), onRetry: () => ref.invalidate(externalSupportAuditProvider)),
      data: (items) {
        if (items.isEmpty) {
          return const _EmptyCard(
            icon: Icons.history_rounded,
            title: 'Sin movimientos en bitácora',
            message: 'Las creaciones, ediciones y cierres de soporte externo aparecerán aquí.',
          );
        }
        return _PanelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Bitácora local de soporte externo',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.ink)),
              const SizedBox(height: 4),
              const Text('Registro local de creaciones, ediciones y cierres (con motivo).',
                  style: TextStyle(fontSize: 12, color: AppTheme.inkMuted)),
              const SizedBox(height: 12),
              for (final a in items.take(100)) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _AuditBadge(accion: a.accion),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.detalle,
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.ink)),
                          const SizedBox(height: 2),
                          Text('Motivo: ${a.motivo.isEmpty ? '—' : a.motivo}',
                              style: const TextStyle(fontSize: 11.5, color: AppTheme.inkMuted)),
                          const SizedBox(height: 2),
                          Text('${a.actor} · ${formatFecha(a.fechaIso)}',
                              style: const TextStyle(fontSize: 11, color: AppTheme.inkMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 16),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _AuditBadge extends StatelessWidget {
  const _AuditBadge({required this.accion});
  final String accion;
  @override
  Widget build(BuildContext context) {
    final color = switch (accion) {
      'CREAR' => const Color(0xFF15803D),
      'CERRAR' => const Color(0xFFB45309),
      _ => AppTheme.primary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(accion, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color)),
    );
  }
}

class _PanelCard extends StatelessWidget {
  const _PanelCard({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: child,
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 420),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.surfaceSubtle,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppTheme.inkMuted),
          const SizedBox(width: 6),
          Flexible(child: Text(label, style: const TextStyle(fontSize: 11.5, color: AppTheme.inkMuted), overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.icon, required this.title, required this.message, this.actionLabel, this.onAction});
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    return _PanelCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
        child: Column(
          children: [
            Icon(icon, size: 40, color: AppTheme.inkMuted),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.ink)),
            const SizedBox(height: 4),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppTheme.inkMuted)),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 12),
              FilledButton.icon(onPressed: onAction, icon: const Icon(Icons.add_rounded), label: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

class _EscalationFormDialog extends ConsumerStatefulWidget {
  const _EscalationFormDialog({required this.providers, this.existing});
  final List<ExternalProviderSystem> providers;
  final ExternalEscalation? existing;

  @override
  ConsumerState<_EscalationFormDialog> createState() => _EscalationFormDialogState();
}

class _EscalationFormDialogState extends ConsumerState<_EscalationFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _folioExternoCtrl = TextEditingController();
  final _motivoCtrl = TextEditingController();
  final _notaCtrl = TextEditingController();

  String? _providerId;
  ExternalEscalationStatus _estado = ExternalEscalationStatus.escalado;
  DateTime? _fechaEscalacion;
  DateTime? _fechaRetorno;

  Ticket? _selectedTicket;
  List<Ticket> _tickets = const [];
  bool _loadingTickets = true;
  String? _ticketsError;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _providerId = e?.idProveedorSistema ?? (widget.providers.isNotEmpty ? widget.providers.first.id : null);
    _estado = e?.estado ?? ExternalEscalationStatus.escalado;
    _folioExternoCtrl.text = e?.folioExterno ?? '';
    _fechaEscalacion = e != null
        ? DateTime.tryParse(e.fechaEscalacionIso)
        : _hondurasWallNow();
    _fechaRetorno = e?.fechaRetornoIso != null ? DateTime.tryParse(e!.fechaRetornoIso!) : null;
    _loadTickets();
  }

  Future<void> _loadTickets() async {
    try {
      final result = await ref.read(ticketsRepositoryProvider).list(limit: 100);
      final items = result.data;
      Ticket? selected;
      final existing = widget.existing;
      if (existing != null) {
        for (final t in items) {
          if (t.idTicket == existing.idTicket) {
            selected = t;
            break;
          }
        }
        selected ??= items.isNotEmpty ? items.first : null;
      }
      setState(() {
        _tickets = items;
        _selectedTicket = selected;
        _loadingTickets = false;
      });
    } catch (err) {
      setState(() {
        _ticketsError = err.toString();
        _loadingTickets = false;
      });
    }
  }

  @override
  void dispose() {
    _folioExternoCtrl.dispose();
    _motivoCtrl.dispose();
    _notaCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime({required bool escalacion}) async {
    final initial =
        (escalacion ? _fechaEscalacion : _fechaRetorno) ?? _hondurasWallNow();
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: escalacion ? 'Fecha de escalación' : 'Fecha de retorno',
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute),
      helpText: escalacion ? 'Hora de escalación (Honduras)' : 'Hora de retorno (Honduras)',
    );
    if (time == null || !mounted) return;
    final dt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    setState(() {
      if (escalacion) {
        _fechaEscalacion = dt;
      } else {
        _fechaRetorno = dt;
      }
    });
  }

  Future<void> _save() async {
    if (_formKey.currentState?.validate() != true) return;
    final provider = widget.providers.where((p) => p.id == _providerId).firstOrNull;
    if (provider == null) return;
    final existing = widget.existing;
    final ticket = _selectedTicket;
    if (existing == null && ticket == null) {
      showAppSnackBar(context, 'Selecciona un ticket interno.', error: true);
      return;
    }
    if (_fechaEscalacion == null) {
      showAppSnackBar(context, 'Selecciona la fecha de escalación.', error: true);
      return;
    }
    final notifier = ref.read(externalSupportProvider.notifier);
    try {
      if (existing == null) {
        await notifier.addEscalation(
          idTicket: ticket!.idTicket,
          folioTicket: ticket.folio,
          provider: provider,
          folioExterno: _folioExternoCtrl.text,
          estado: _estado,
          fechaEscalacion: _fechaEscalacion!,
          fechaRetorno: _fechaRetorno,
          notaInicial: _notaCtrl.text,
          motivo: _motivoCtrl.text,
        );
      } else {
        await notifier.updateEscalation(
          id: existing.id,
          provider: provider,
          folioExterno: _folioExternoCtrl.text,
          estado: _estado,
          fechaEscalacion: _fechaEscalacion!,
          fechaRetorno: _fechaRetorno,
          notaNueva: _notaCtrl.text,
          motivo: _motivoCtrl.text,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showAppSnackBar(context, e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    final isEdit = existing != null;
    return AlertDialog(
      title: Text(isEdit ? 'Editar escalación' : 'Nueva escalación a proveedor'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isEdit)
                  InputDecorator(
                    decoration: const InputDecoration(labelText: 'Ticket interno'),
                    child: Text('${existing.folioTicket} (ID ${existing.idTicket})',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  )
                else ...[
                  if (_loadingTickets)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: LinearProgressIndicator(),
                    )
                  else if (_ticketsError != null)
                    Text('No se pudieron cargar tickets: $_ticketsError',
                        style: const TextStyle(color: AppTheme.danger, fontSize: 12))
                  else
                    DropdownButtonFormField<int>(
                      initialValue: _selectedTicket?.idTicket,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Ticket interno *'),
                      items: [
                        for (final t in _tickets)
                          DropdownMenuItem<int>(
                            value: t.idTicket,
                            child: Text(
                              '${t.folio} · ${t.asunto}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (id) {
                        setState(() {
                          _selectedTicket = _tickets.where((t) => t.idTicket == id).firstOrNull;
                        });
                      },
                      validator: (v) => v == null ? 'Selecciona un ticket' : null,
                    ),
                ],
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _providerId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Proveedor / sistema *'),
                  items: [
                    for (final p in widget.providers)
                      DropdownMenuItem<String>(
                        value: p.id,
                        child: Text('${p.nombreSistema} — ${p.proveedor}', overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => setState(() => _providerId = v),
                  validator: (v) => v == null ? 'Selecciona un proveedor' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _folioExternoCtrl,
                  decoration: const InputDecoration(labelText: 'Folio / caso externo *'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<ExternalEscalationStatus>(
                  initialValue: _estado,
                  decoration: const InputDecoration(labelText: 'Estado de escalación *'),
                  items: [
                    for (final s in ExternalEscalationStatus.values)
                      DropdownMenuItem(value: s, child: Text(s.label)),
                  ],
                  onChanged: (v) => setState(() => _estado = v ?? _estado),
                ),
                const SizedBox(height: 10),
                _DateTimeField(
                  label: 'Fecha de escalación (UTC-6) *',
                  value: _fechaEscalacion,
                  onPick: () => _pickDateTime(escalacion: true),
                  onClear: null,
                ),
                const SizedBox(height: 10),
                _DateTimeField(
                  label: 'Fecha de retorno (UTC-6)',
                  value: _fechaRetorno,
                  onPick: () => _pickDateTime(escalacion: false),
                  onClear: () => setState(() => _fechaRetorno = null),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _notaCtrl,
                  decoration: InputDecoration(
                    labelText: isEdit ? 'Nueva nota de seguimiento (opcional)' : 'Nota de seguimiento (opcional)',
                    hintText: 'Ej. Proveedor solicitó logs adicionales...',
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _motivoCtrl,
                  decoration: const InputDecoration(labelText: 'Motivo del cambio (auditoría) *'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Indica el motivo' : null,
                  maxLines: 2,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Las fechas se registran en hora Honduras (UTC-6) y se muestran en formato a. m. / p. m.',
                  style: TextStyle(fontSize: 11, color: AppTheme.inkMuted),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        FilledButton(onPressed: _save, child: const Text('Guardar')),
      ],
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
    final text = value == null ? 'Sin definir' : formatFecha(value!.toIso8601String());
    return InkWell(
      onTap: onPick,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (value != null && onClear != null)
                IconButton(
                  tooltip: 'Quitar',
                  onPressed: onClear,
                  icon: const Icon(Icons.clear_rounded, size: 18),
                ),
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Icon(Icons.event_outlined, size: 20),
              ),
            ],
          ),
        ),
        child: Text(
          text,
          style: TextStyle(color: value == null ? AppTheme.inkMuted : AppTheme.ink),
        ),
      ),
    );
  }
}
