import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/export/export_action.dart';
import '../../../../core/models/upload_file.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/services/image_upload_validator.dart';
import '../../../../core/services/photo_picker_service.dart';
import '../../../../core/services/web_camera_capture.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/domain/entities/usuario.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/presentation/widgets/notifications_bell.dart';
import '../../../survey/presentation/pages/survey_page.dart';
import '../../../external_support/presentation/widgets/ticket_external_support_section.dart';
import '../../../warehouse/presentation/widgets/ticket_warehouse_section.dart';
import '../../data/services/ticket_export_document.dart';
import '../../domain/entities/ticket.dart';
import '../providers/tickets_provider.dart';
import '../widgets/ticket_timeline.dart';

class TicketDetailPage extends ConsumerStatefulWidget {
  const TicketDetailPage({super.key, required this.idTicket, this.folio});

  final int idTicket;
  final String? folio;

  @override
  ConsumerState<TicketDetailPage> createState() => _TicketDetailPageState();
}

class _TicketDetailPageState extends ConsumerState<TicketDetailPage> {
  final _photoPicker = PhotoPickerService();
  bool _busy = false;

  void _notify(String message, {bool error = false}) {
    if (!mounted) return;
    showAppSnackBar(context, message, error: error);
  }

  Future<T> _run<T>(Future<T> Function() action) async {
    setState(() => _busy = true);
    try {
      return await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startAssign(Ticket ticket) async {
    try {
      final technicians = await ref.read(techniciansProvider.future);
      if (!mounted) return;
      if (technicians.isEmpty) {
        await _showNoTechnicians();
        return;
      }
      await _assign(ticket, technicians);
    } catch (error) {
      _notify('No se pudieron cargar los tecnicos: $error', error: true);
    }
  }

  Future<void> _showNoTechnicians() async {
    // La lista pudo quedar en cache antes de corregir el maestro de empleados.
    // Se invalida para que el siguiente intento consulte de nuevo al servidor.
    ref.invalidate(techniciansProvider);
    final usuario = ref.read(authProvider).user;
    final puedeGestionar = usuario?.puedeGestionarUsuarios ?? false;

    final destino = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sin tecnicos disponibles'),
        content: SizedBox(
          width: responsiveDialogWidth(dialogContext),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Para asignar un ticket debe existir al menos un tecnico que '
                  'cumpla estas condiciones:',
                ),
                SizedBox(height: 12),
                _RequirementItem(
                  icon: Icons.verified_user_outlined,
                  text: 'Cuenta activa con rol TECNICO_IT.',
                ),
                _RequirementItem(
                  icon: Icons.badge_outlined,
                  text: 'Vinculada a un empleado activo del maestro.',
                ),
                _RequirementItem(
                  icon: Icons.computer_outlined,
                  text: 'Empleado marcado como personal de IT.',
                ),
                SizedBox(height: 12),
                Text(
                  'Revise el maestro de empleados y la administracion de '
                  'usuarios para corregir el registro.',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cerrar'),
          ),
          if (puedeGestionar) ...[
            OutlinedButton.icon(
              onPressed: () => Navigator.of(dialogContext).pop('usuarios'),
              icon: const Icon(Icons.manage_accounts_outlined),
              label: const Text('Usuarios'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.of(dialogContext).pop('empleados'),
              icon: const Icon(Icons.groups_2_outlined),
              label: const Text('Empleados'),
            ),
          ],
        ],
      ),
    );

    if (!mounted || destino == null) return;
    if (destino == 'empleados') {
      context.go('/empleados');
    } else if (destino == 'usuarios') {
      context.go('/perfil');
    }
  }

  Future<void> _assign(Ticket ticket, List<Usuario> technicians) async {
    if (technicians.isEmpty) {
      await _showNoTechnicians();
      return;
    }

    // Si el ticket ya tiene tecnico, se preselecciona para reasignar.
    var selected =
        technicians
            .where((tecnico) => tecnico.idUsuario == ticket.idTecnicoAsignado)
            .firstOrNull
            ?.idUsuario ??
        technicians.first.idUsuario;
    final observacion = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Asignar tecnico'),
          content: SizedBox(
            width: responsiveDialogWidth(dialogContext),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: selected,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Tecnico',
                    prefixIcon: Icon(Icons.build_outlined),
                  ),
                  items: technicians
                      .map(
                        (tecnico) => DropdownMenuItem(
                          value: tecnico.idUsuario,
                          child: Text(tecnico.nombreCompleto),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setDialogState(() => selected = value ?? selected),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: observacion,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Observacion (opcional)',
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Asignar'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      try {
        await _run(
          () => ref
              .read(ticketActionsProvider)
              .assign(ticket.idTicket, selected, observacion: observacion.text),
        );
        _notify('Ticket asignado correctamente');
      } catch (error) {
        _notify(error.toString(), error: true);
      }
    }
    disposeDialogControllers([observacion]);
  }

  Future<void> _changeStatus(Ticket ticket, String estado, String label) async {
    final observacion = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(label),
        content: SizedBox(
          width: responsiveDialogWidth(dialogContext),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'El ticket ${ticket.folio} pasara al estado ${StatusBadge.labelFor(estado)}.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: observacion,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Observacion',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(label),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _run(
          () => ref
              .read(ticketActionsProvider)
              .changeStatus(
                ticket.idTicket,
                estado,
                observacion: observacion.text,
              ),
        );
        _notify('Estado actualizado a ${StatusBadge.labelFor(estado)}');
      } catch (error) {
        _notify(error.toString(), error: true);
      }
    }
    disposeDialogControllers([observacion]);
  }

  Future<void> _pause(Ticket ticket) async {
    final motivo = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pausar atencion'),
        content: SizedBox(
          width: responsiveDialogWidth(dialogContext),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'El tiempo en pausa no se contara como trabajo efectivo. '
                'Indica el motivo para reiniciar despues.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: motivo,
                autofocus: true,
                minLines: 2,
                maxLines: 4,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Motivo de la pausa *',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            icon: const Icon(Icons.pause_rounded),
            label: const Text('Pausar'),
          ),
        ],
      ),
    );

    final text = motivo.text.trim();
    disposeDialogControllers([motivo]);
    if (confirmed != true) return;
    if (text.length < 3) {
      _notify('Indica el motivo de la pausa', error: true);
      return;
    }

    try {
      await _run(
        () => ref.read(ticketActionsProvider).pause(ticket.idTicket, text),
      );
      _notify('Atencion pausada');
    } catch (error) {
      _notify(error.toString(), error: true);
    }
  }

  Future<void> _resume(Ticket ticket) async {
    final observacion = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reanudar atencion'),
        content: SizedBox(
          width: responsiveDialogWidth(dialogContext),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'El ticket ${ticket.folio} volvera a contar tiempo de trabajo.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: observacion,
                minLines: 2,
                maxLines: 4,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Observacion (opcional)',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Reanudar'),
          ),
        ],
      ),
    );

    final text = observacion.text.trim();
    disposeDialogControllers([observacion]);
    if (confirmed != true) return;

    try {
      await _run(
        () => ref
            .read(ticketActionsProvider)
            .resume(ticket.idTicket, observacion: text),
      );
      _notify('Atencion reanudada');
    } catch (error) {
      _notify(error.toString(), error: true);
    }
  }

  Future<void> _registerConformity(
    Ticket ticket, {
    required bool acepta,
  }) async {
    final motivo = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(acepta ? 'Confirmar soluciÃ³n' : 'El problema persiste'),
        content: SizedBox(
          width: responsiveDialogWidth(dialogContext),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                acepta
                    ? 'Confirmas que el problema del ticket ${ticket.folio} '
                          'fue solucionado? El ticket se cerrara.'
                    : 'El ticket ${ticket.folio} volvera a EN PROCESO para '
                          'que el tecnico continue trabajando.',
              ),
              if (!acepta) ...[
                const SizedBox(height: 16),
                TextField(
                  controller: motivo,
                  autofocus: true,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: 'Â¿Que sigue fallando? *',
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(acepta ? 'Si, confirmar' : 'Reabrir ticket'),
          ),
        ],
      ),
    );

    final text = motivo.text.trim();
    disposeDialogControllers([motivo]);
    if (confirmed != true) return;
    if (!acepta && text.length < 3) {
      _notify('Indica que sigue fallando', error: true);
      return;
    }

    try {
      await _run(
        () => ref
            .read(ticketActionsProvider)
            .registerConformity(
              ticket.idTicket,
              acepta ? 'ACEPTA' : 'RECHAZA',
              motivo: acepta ? null : text,
            ),
      );
      _notify(
        acepta
            ? 'Conformidad registrada. Ticket cerrado.'
            : 'Ticket reabierto para continuar la atencion.',
      );
      // Al confirmar que quedo bien se continua con la encuesta de cierre,
      // manteniendo el flujo de conformidad -> cierre -> satisfaccion. Solo se
      // abre cuando el ticket aun no tiene encuesta registrada.
      if (acepta && mounted && ticket.pendienteEncuesta) {
        await _openSurvey(ticket);
      }
    } catch (error) {
      _notify(error.toString(), error: true);
    }
  }

  Future<void> _addNote(Ticket ticket) async {
    final observacion = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Agregar nota'),
        content: SizedBox(
          width: responsiveDialogWidth(dialogContext),
          child: TextField(
            controller: observacion,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            maxLength: 1000,
            decoration: const InputDecoration(
              labelText: 'Nota para el kardex',
              alignLabelWithHint: true,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final text = observacion.text.trim();
      if (text.isEmpty) {
        _notify('La nota no puede estar vacia', error: true);
      } else {
        try {
          await _run(
            () =>
                ref.read(ticketActionsProvider).addNote(ticket.idTicket, text),
          );
          _notify('Nota registrada en el historial');
        } catch (error) {
          _notify(error.toString(), error: true);
        }
      }
    }
    disposeDialogControllers([observacion]);
  }

  Future<void> _addAttachment(Ticket ticket, PhotoSource source) async {
    if (source == PhotoSource.gallery) {
      await _attachFromGallery(ticket);
    } else {
      await _attachFromCamera(ticket);
    }
  }

  /// Camara: en Web se usa la vista previa del navegador (verifica que exista
  /// un dispositivo de video); en Android/iOS se consulta el hardware y luego
  /// se abre la camara nativa. Cualquier fallo ofrece la galeria como salida.
  Future<void> _attachFromCamera(Ticket ticket) async {
    if (!mounted) return;
    try {
      if (WebCameraCapture.isSupported) {
        final result = await WebCameraCapture.takePhoto(context);
        if (!mounted) return;
        if (result.file != null) {
          await _saveAttachment(ticket, result.file!);
        } else if (result.galleryRequested) {
          await _attachFromGallery(ticket);
        } else if (result.failure != null) {
          _offerGallery(ticket, result.failure!);
        } else {
          _notify('No se tomÃ³ ninguna foto. La evidencia no se adjuntÃ³.');
        }
        return;
      }

      if (!await _photoPicker.hasCamera()) {
        if (!mounted) return;
        _offerGallery(ticket, PhotoFailure.cameraUnavailable);
        return;
      }

      final imagen = await _photoPicker.pick(PhotoSource.camera);
      if (!mounted) return;
      if (imagen == null) {
        _notify('No se tomÃ³ ninguna foto. La evidencia no se adjuntÃ³.');
        return;
      }
      await _saveAttachment(ticket, imagen);
    } on PhotoPickerException catch (error) {
      if (!mounted) return;
      if (error.failure == PhotoFailure.busy) {
        _notify(error.message, error: true);
      } else {
        _offerGallery(ticket, error.failure);
      }
    } catch (_) {
      if (!mounted) return;
      _offerGallery(ticket, PhotoFailure.failed);
    }
  }

  Future<void> _attachFromGallery(Ticket ticket) async {
    if (!mounted) return;
    try {
      final imagen = await _photoPicker.pick(PhotoSource.gallery);
      if (!mounted) return;
      if (imagen == null) {
        _notify('No se seleccionÃ³ ninguna imagen.');
        return;
      }
      await _saveAttachment(ticket, imagen);
    } on PhotoPickerException catch (error) {
      if (!mounted) return;
      _notify(error.message, error: true);
    } catch (error) {
      if (!mounted) return;
      _notify(
        PhotoPickerService.errorMessage(error, PhotoSource.gallery),
        error: true,
      );
    }
  }

  /// Aviso claro con accion directa para continuar desde la galeria.
  void _offerGallery(Ticket ticket, PhotoFailure failure) {
    if (!mounted) return;
    showAppSnackBar(
      context,
      PhotoPickerException.messageFor(failure, PhotoSource.camera),
      error: failure != PhotoFailure.cameraUnavailable,
      duration: const Duration(seconds: 8),
      action: SnackBarAction(
        label: 'Usar galerÃ­a',
        onPressed: () => _attachFromGallery(ticket),
      ),
    );
  }

  Future<void> _saveAttachment(Ticket ticket, UploadFile imagen) async {
    final validationError = ImageUploadValidator.validate(imagen);
    if (validationError != null) {
      _notify(validationError, error: true);
      return;
    }
    try {
      await _run(
        () => ref
            .read(ticketActionsProvider)
            .addAttachment(
              ticket.idTicket,
              ImageUploadValidator.normalize(imagen),
            ),
      );
      _notify('Evidencia adjuntada correctamente');
    } catch (error) {
      if (!mounted) return;
      _notify(error.toString(), error: true);
    }
  }

  Future<void> _openSurvey(Ticket ticket) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            SurveyPage(idTicket: ticket.idTicket, folio: ticket.folio),
      ),
    );
    if (result == true) {
      ref.invalidate(ticketDetailProvider(ticket.idTicket));
      ref.invalidate(ticketSummaryProvider);
      ref.invalidate(ticketsProvider);
    }
  }

  void _viewImage(TicketAttachment attachment) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                child: AppNetworkImage(
                  url: attachment.url,
                  fit: BoxFit.contain,
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            Positioned(
              top: 4,
              right: 4,
              child: IconButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _goBack() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      context.go('/tickets');
    }
  }

  Future<void> _openExportPanel(TicketDetail data, Usuario? user) async {
    await showExportDialog(
      context: context,
      buildDocument: (_) async => buildTicketExportDocument(
        detail: data,
        generatedBy: user?.nombreCompleto,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final identifier = (widget.idTicket > 0)
        ? widget.idTicket
        : (widget.folio?.trim().isNotEmpty == true ? widget.folio!.trim() : 0);
    final detail = ref.watch(ticketDetailProvider(identifier));
    final user = ref.watch(authProvider).user;
    final ticket = detail.value?.ticket;
    final sinAcceso =
        ticket != null && user != null && !_puedeVerTicket(user, ticket);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Volver',
          onPressed: _goBack,
        ),
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(detail.value?.ticket.folio ?? widget.folio ?? 'Ticket'),
        ),
        actions: [
          if (detail.value != null && !sinAcceso)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ExportMenuButton(
                compact: MediaQuery.sizeOf(context).width < 720,
                onPressed: () => _openExportPanel(detail.value!, user),
              ),
            ),
          AppHeaderActionButton(
            tooltip: 'Actualizar',
            compact: MediaQuery.sizeOf(context).width < 720,
            onPressed: () {
              ref.invalidate(ticketDetailProvider(identifier));
              if (ticket != null && ticket.idTicket != identifier) {
                ref.invalidate(ticketDetailProvider(ticket.idTicket));
              }
            },
            icon: Icon(Icons.refresh_rounded,
                size: MediaQuery.sizeOf(context).width < 720 ? 20 : 21),
          ),
          NotificationsBell(compact: MediaQuery.sizeOf(context).width < 720),
        ],
      ),
      body: sinAcceso
          ? AppErrorView(
              message: 'No tiene acceso a este ticket',
              onBack: _goBack,
              onRetry: () => ref.invalidate(ticketDetailProvider(identifier)),
            )
          : detail.when(
              loading: () =>
                  const AppLoadingView(message: 'Cargando ticket...'),
              error: (error, _) => AppErrorView(
                message: error is ApiException
                    ? error.message
                    : error.toString().replaceFirst(
                        RegExp(r'^Exception:\s*'),
                        '',
                      ),
                onBack: _goBack,
                onRetry: () => ref.invalidate(ticketDetailProvider(identifier)),
              ),
              data: (data) => _buildContent(context, data, user),
            ),
      bottomNavigationBar: (detail.value == null || sinAcceso)
          ? null
          : _ActionBar(
              ticket: detail.value!.ticket,
              user: user,
              busy: _busy,
              onAssign: () => _startAssign(detail.value!.ticket),
              onStatus: (estado, label) =>
                  _changeStatus(detail.value!.ticket, estado, label),
              onNote: () => _addNote(detail.value!.ticket),
              onAttach: (source) =>
                  _addAttachment(detail.value!.ticket, source),
              onSurvey: () => _openSurvey(detail.value!.ticket),
              onPause: () => _pause(detail.value!.ticket),
              onResume: () => _resume(detail.value!.ticket),
              onConformity: (acepta) =>
                  _registerConformity(detail.value!.ticket, acepta: acepta),
            ),
    );
  }

  /// Aviso morado y destacado para el solicitante cuando el tecnico marca el
  /// ticket como resuelto. Mantiene la tarjeta base blanca y solo colorea el
  /// bloque de confirmacion, sin recargar el resto de la pantalla.
  Widget _buildResolvedNotice(Ticket ticket, ThemeData theme) {
    return Card(
      color: AppTheme.resolvedSoft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppTheme.resolvedBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.verified_outlined, color: AppTheme.resolved),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Â¡Ticket resuelto por el tÃ©cnico!',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.resolved,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'El tÃ©cnico ha solucionado el problema. Confirma si quedÃ³ bien '
              'para cerrar definitivamente o reportar si continÃºa la falla.',
              style: TextStyle(color: AppTheme.resolved, height: 1.4),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.resolved,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _busy
                      ? null
                      : () => _registerConformity(ticket, acepta: true),
                  icon: const Icon(Icons.verified_rounded),
                  label: const Text('Confirmar soluciÃ³n'),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppTheme.danger,
                    side: const BorderSide(color: AppTheme.resolvedBorder),
                  ),
                  onPressed: _busy
                      ? null
                      : () => _registerConformity(ticket, acepta: false),
                  icon: const Icon(Icons.report_problem_outlined),
                  label: const Text('Reportar falla'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, TicketDetail data, Usuario? user) {
    final ticket = data.ticket;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        // Banner superior: el solicitante ve de inmediato que el tecnico ya
        // resolvio y puede confirmar o reportar la falla sin bajar la pagina.
        if (ticket.pendienteConformidad && (user?.isSolicitante ?? false)) ...[
          _buildResolvedNotice(ticket, theme),
          const SizedBox(height: 16),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusBadge(ticket.estado),
                    PriorityBadge(ticket.prioridad),
                    Text(
                      formatFecha(ticket.fechaCreacion),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  ticket.asunto,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  ticket.descripcionProblema,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                ),
                if (ticket.comoOcurrio != null &&
                    ticket.comoOcurrio!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Â¿Como ocurrio?',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    ticket.comoOcurrio!,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (ticket.estaEnPausa) ...[
          const SizedBox(height: 16),
          Card(
            color: const Color(0xFFFFF8E1),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.pause_circle_outline_rounded),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Atencion en pausa',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ticket.motivoPausa?.trim().isNotEmpty == true
                              ? ticket.motivoPausa!.trim()
                              : 'Sin motivo registrado',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        SectionCard(
          title: 'Informacion del ticket',
          icon: Icons.info_outline_rounded,
          child: Column(
            children: [
              InfoRow(
                label: 'Equipo',
                value: '${ticket.codigoActivo} Â· ${ticket.nombreEquipo}',
                icon: Icons.devices_other_rounded,
              ),
              InfoRow(
                label: 'Categoria',
                value: ticket.nombreCategoria,
                icon: Icons.category_outlined,
              ),
              InfoRow(
                label: 'Departamento',
                value: ticket.nombreDepartamento,
                icon: Icons.apartment_rounded,
              ),
              InfoRow(
                label: 'Solicitante',
                value: ticket.solicitante,
                icon: Icons.person_outline_rounded,
              ),
              InfoRow(
                label: 'Empleado',
                value: ticket.empleadoLabel,
                icon: Icons.badge_outlined,
              ),
              InfoRow(
                label: 'Ãrea / Centro de costo',
                value: ticket.areaCentroCostoLabel,
                icon: Icons.account_tree_outlined,
              ),
              if (ticket.empleadoEquipo?.trim().isNotEmpty == true)
                InfoRow(
                  label: 'Responsable del equipo',
                  value:
                      '${ticket.empleadoEquipo} Â· ${ticket.areaCentroCostoEquipo ?? 'Sin centro de costo'}',
                  icon: Icons.inventory_2_outlined,
                ),
              InfoRow(
                label: 'Tecnico',
                value: ticket.tecnico ?? 'Sin asignar',
                icon: Icons.build_outlined,
              ),
              InfoRow(
                label: 'Asignado',
                value: formatFecha(ticket.fechaAsignacion),
                icon: Icons.event_available_outlined,
              ),
              InfoRow(
                label: 'Resuelto',
                value: formatFecha(ticket.fechaResolucion),
                icon: Icons.task_alt_rounded,
              ),
              if (ticket.fechaCierre != null)
                InfoRow(
                  label: 'Cerrado',
                  value: formatFecha(ticket.fechaCierre),
                  icon: Icons.lock_outline_rounded,
                ),
              if (ticket.minutosResolucion != null)
                InfoRow(
                  label: 'Tiempo atencion',
                  value: formatDuracion(ticket.minutosResolucion),
                  icon: Icons.timer_outlined,
                ),
              if (ticket.fechaInicioAtencion != null)
                InfoRow(
                  label: 'Inicio de atencion',
                  value: formatFecha(ticket.fechaInicioAtencion),
                  icon: Icons.play_circle_outline_rounded,
                ),
              if (ticket.minutosPausa > 0)
                InfoRow(
                  label: 'Tiempo en pausa',
                  value: formatDuracion(ticket.minutosPausa),
                  icon: Icons.pause_circle_outline_rounded,
                ),
              if (ticket.tiempoTrabajadoEfectivo != null)
                InfoRow(
                  label: 'Tiempo efectivo',
                  value: formatDuracion(ticket.tiempoTrabajadoEfectivo),
                  icon: Icons.av_timer_rounded,
                ),
              if (ticket.estaEnPausa)
                InfoRow(
                  label: 'Estado de atencion',
                  value: 'En pausa desde ${formatFecha(ticket.fechaPausa)}',
                  icon: Icons.pause_rounded,
                ),
              if (ticket.conformidad != null)
                InfoRow(
                  label: 'Conformidad',
                  value: ticket.conformidadAceptada
                      ? 'Aceptada por el solicitante'
                      : 'Rechazada Â· el problema persiste',
                  icon: Icons.verified_outlined,
                ),
              if (ticket.fechaConformidad != null)
                InfoRow(
                  label: 'Fecha de conformidad',
                  value:
                      '${formatFecha(ticket.fechaConformidad)} '
                      '(hora de Honduras)',
                  icon: Icons.schedule_rounded,
                ),
              if (ticket.motivoRechazo?.trim().isNotEmpty == true)
                InfoRow(
                  label: 'Motivo del rechazo',
                  value: ticket.motivoRechazo!.trim(),
                  icon: Icons.report_problem_outlined,
                ),
            ],
          ),
        ),
        if (ticket.pendienteEncuesta &&
            ticket.estado == 'CERRADO' &&
            (user?.isSolicitante ?? false)) ...[
          const SizedBox(height: 16),
          Card(
            color: const Color(0xFFFFF8E1),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Color(0xFFF9A825)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Encuesta de satisfaccion pendiente',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'El ticket fue cerrado. Responde la encuesta para calificar la atencion.',
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _busy ? null : () => _openSurvey(ticket),
                    icon: const Icon(Icons.rate_review_outlined),
                    label: const Text('Responder encuesta'),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (ticket.idEncuesta != null) ...[
          const SizedBox(height: 16),
          SectionCard(
            title: 'Encuesta de satisfaccion',
            icon: Icons.star_outline_rounded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ...List.generate(
                      5,
                      (index) => Icon(
                        index < (ticket.nivelSatisfaccion ?? 0)
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: const Color(0xFFF9A825),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${ticket.nivelSatisfaccion ?? 0}/5',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                if (ticket.categoriaEncuesta?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.category_outlined,
                        size: 18,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Categoria: ${ticket.categoriaEncuesta}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ],
                if (ticket.rutaFotoEncuesta?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AppNetworkImage(
                      url: ticket.rutaFotoEncuesta!,
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      memCacheWidth: 900,
                      backgroundColor: colorScheme.surfaceContainerHighest,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      ticket.solucionoProblema == true
                          ? Icons.check_circle_rounded
                          : Icons.cancel_rounded,
                      size: 18,
                      color: ticket.solucionoProblema == true
                          ? const Color(0xFF2E7D32)
                          : AppTheme.danger,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        ticket.solucionoProblema == true
                            ? 'El problema fue solucionado'
                            : 'El problema no fue solucionado',
                      ),
                    ),
                  ],
                ),
                if (ticket.comentariosEncuesta != null &&
                    ticket.comentariosEncuesta!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    ticket.comentariosEncuesta!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  'Respondida el ${formatFecha(ticket.fechaRespuesta)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        SectionCard(
          title: 'Detalle de consumo / Bodega',
          icon: Icons.inventory_2_outlined,
          child: TicketWarehouseSection(ticket: ticket),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'Soporte externo',
          icon: Icons.support_agent_outlined,
          child: TicketExternalSupportSection(ticket: ticket),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'Evidencias (${data.adjuntos.length})',
          icon: Icons.photo_library_outlined,
          child: data.adjuntos.isEmpty
              ? Text(
                  'Sin evidencias adjuntas.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                )
              : Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: data.adjuntos
                      .map(
                        (adjunto) => ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 108,
                            height: 108,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                AppNetworkImage(
                                  url: adjunto.url,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 324,
                                  compactError: true,
                                  backgroundColor:
                                      colorScheme.surfaceContainerHighest,
                                  onTap: () => _viewImage(adjunto),
                                ),
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 0,
                                  child: IgnorePointer(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 3,
                                      ),
                                      color: Colors.black54,
                                      child: Text(
                                        adjunto.nombreArchivoOriginal,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'Historial (kardex)',
          icon: Icons.history_rounded,
          child: TicketTimeline(entries: data.historial),
        ),
      ],
    );
  }
}

bool _puedeVerTicket(Usuario user, Ticket ticket) {
  if (user.isAdmin) return true;
  if (user.isAuditor) return true;
  if (user.isSolicitante) return ticket.idSolicitante == user.idUsuario;
  if (user.isTecnico) return ticket.idTecnicoAsignado == user.idUsuario;
  return false;
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.ticket,
    required this.user,
    required this.busy,
    required this.onAssign,
    required this.onStatus,
    required this.onNote,
    required this.onAttach,
    required this.onSurvey,
    required this.onPause,
    required this.onResume,
    required this.onConformity,
  });

  final Ticket ticket;
  final Usuario? user;
  final bool busy;
  final VoidCallback onAssign;
  final void Function(String estado, String label) onStatus;
  final VoidCallback onNote;
  final ValueChanged<PhotoSource> onAttach;
  final VoidCallback onSurvey;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final ValueChanged<bool> onConformity;

  @override
  Widget build(BuildContext context) {
    final actions = <Widget>[];

    if (user != null) {
      if (user!.puedeAsignarTicket && !ticket.estaCerrado) {
        actions.add(
          FilledButton.icon(
            onPressed: busy ? null : onAssign,
            icon: const Icon(Icons.assignment_ind_outlined),
            label: Text(ticket.tieneTecnico ? 'Reasignar' : 'Asignar'),
          ),
        );
      }

      if (user!.isAdmin) {
        if (ticket.estado == 'ABIERTO' || ticket.estado == 'ASIGNADO') {
          actions.add(
            OutlinedButton.icon(
              onPressed: busy
                  ? null
                  : () => onStatus('EN_PROCESO', 'Iniciar proceso'),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Iniciar'),
            ),
          );
        }
        if (ticket.estado == 'EN_PROCESO') {
          if (ticket.estaEnPausa) {
            actions.add(
              OutlinedButton.icon(
                onPressed: busy ? null : onResume,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Reanudar'),
              ),
            );
          } else {
            actions.add(
              OutlinedButton.icon(
                onPressed: busy ? null : onPause,
                icon: const Icon(Icons.pause_rounded),
                label: const Text('Pausar'),
              ),
            );
          }
          actions.add(
            OutlinedButton.icon(
              onPressed: busy
                  ? null
                  : () => onStatus('RESUELTO', 'Marcar resuelto'),
              icon: const Icon(Icons.task_alt_rounded),
              label: const Text('Resolver'),
            ),
          );
        }
        if (!ticket.estaCerrado) {
          actions.add(
            TextButton.icon(
              onPressed: busy
                  ? null
                  : () => onStatus('CANCELADO', 'Cancelar ticket'),
              icon: const Icon(Icons.block_rounded),
              label: const Text('Cancelar'),
            ),
          );
        }
      } else if (user!.isTecnico &&
          ticket.idTecnicoAsignado == user!.idUsuario) {
        if (ticket.estado == 'ASIGNADO') {
          actions.add(
            FilledButton.icon(
              onPressed: busy
                  ? null
                  : () => onStatus('EN_PROCESO', 'Iniciar proceso'),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Iniciar proceso'),
            ),
          );
        } else if (ticket.estado == 'EN_PROCESO') {
          if (ticket.estaEnPausa) {
            if (user!.puedeReanudarTicket) {
              actions.add(
                FilledButton.icon(
                  onPressed: busy ? null : onResume,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Reanudar'),
                ),
              );
            }
          } else if (user!.puedePausarTicket) {
            actions.add(
              OutlinedButton.icon(
                onPressed: busy ? null : onPause,
                icon: const Icon(Icons.pause_rounded),
                label: const Text('Pausar'),
              ),
            );
          }
          if (user!.puedeResolverTicket) {
            actions.add(
              FilledButton.icon(
                onPressed: busy
                    ? null
                    : () => onStatus('RESUELTO', 'Marcar resuelto'),
                icon: const Icon(Icons.task_alt_rounded),
                label: const Text('Marcar resuelto'),
              ),
            );
          }
        }
      } else if (user!.isSolicitante) {
        if (ticket.pendienteConformidad) {
          actions.add(
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.resolved,
                foregroundColor: Colors.white,
              ),
              onPressed: busy ? null : () => onConformity(true),
              icon: const Icon(Icons.verified_rounded),
              label: const Text('Confirmar soluciÃ³n'),
            ),
          );
          actions.add(
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppTheme.danger,
                side: const BorderSide(color: AppTheme.resolvedBorder),
              ),
              onPressed: busy ? null : () => onConformity(false),
              icon: const Icon(Icons.report_problem_outlined),
              label: const Text('Reportar falla'),
            ),
          );
        }
        if (ticket.pendienteEncuesta && ticket.estado == 'CERRADO') {
          actions.add(
            FilledButton.icon(
              onPressed: busy ? null : onSurvey,
              icon: const Icon(Icons.rate_review_outlined),
              label: const Text('Responder encuesta'),
            ),
          );
        }
        if (ticket.estado == 'ABIERTO' || ticket.estado == 'ASIGNADO') {
          actions.add(
            TextButton.icon(
              onPressed: busy
                  ? null
                  : () => onStatus('CANCELADO', 'Cancelar ticket'),
              icon: const Icon(Icons.block_rounded),
              label: const Text('Cancelar ticket'),
            ),
          );
        }
      }

      if (user!.isAdmin ||
          (user!.isTecnico && ticket.idTecnicoAsignado == user!.idUsuario)) {
        actions.add(
          OutlinedButton.icon(
            onPressed: busy ? null : onNote,
            icon: const Icon(Icons.sticky_note_2_outlined),
            label: const Text('Nota tÃ©cnica'),
          ),
        );
      }

      if (!ticket.estaCerrado) {
        actions.add(
          OutlinedButton.icon(
            onPressed: busy
                ? null
                : () => showModalBottomSheet<void>(
                    context: context,
                    builder: (sheetContext) => SafeArea(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ListTile(
                            leading: const Icon(Icons.photo_library_outlined),
                            title: const Text('Seleccionar de galerÃ­a'),
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              onAttach(PhotoSource.gallery);
                            },
                          ),
                          if (PhotoPickerService.supportsCamera)
                            ListTile(
                              leading: const Icon(Icons.photo_camera_outlined),
                              title: const Text('Tomar foto con cÃ¡mara'),
                              onTap: () {
                                Navigator.of(sheetContext).pop();
                                onAttach(PhotoSource.camera);
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
            icon: const Icon(Icons.attach_file_rounded),
            label: const Text('Evidencia'),
          ),
        );
      }
    }

    if (actions.isEmpty) return const SizedBox.shrink();

    return Material(
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  actions[i],
                ],
                if (busy) ...[
                  const SizedBox(width: 12),
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Renglon con icono para explicar los requisitos de un tecnico asignable.
class _RequirementItem extends StatelessWidget {
  const _RequirementItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
