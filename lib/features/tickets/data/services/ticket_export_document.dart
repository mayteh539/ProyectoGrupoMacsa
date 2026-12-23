import '../../../../core/export/export_models.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/ticket.dart';

ExportDocument buildTicketExportDocument({
  required TicketDetail detail,
  String? generatedBy,
}) {
  final t = detail.ticket;
  final now = formatAhoraHonduras(conSegundos: true);
  final solicitante = t.solicitante.isNotEmpty ? t.solicitante : t.usuarioSolicitante;
  final depto = t.nombreDepartamento.isNotEmpty ? t.nombreDepartamento : '—';

  return ExportDocument(
    title: 'Detalle de ticket / Solicitud de consumo',
    subtitle: 'Macsa Tickets',
    folio: t.folio.isNotEmpty ? t.folio : 'TICKET-${t.idTicket}',
    generatedAtIsoHonduras: now,
    generatedBy: (generatedBy ?? '').trim().isNotEmpty ? generatedBy!.trim() : 'Usuario del sistema',
    department: depto,
    fileBaseName: 'ticket_${_safe(t.folio.isNotEmpty ? t.folio : t.idTicket.toString())}',
    meta: [
      ExportMeta(label: 'Estado', value: t.estado),
      ExportMeta(label: 'Prioridad', value: t.prioridad),
      ExportMeta(label: 'Solicitante', value: solicitante.isEmpty ? '—' : solicitante),
      ExportMeta(label: 'Empleado', value: t.empleadoLabel),
      ExportMeta(label: 'Área / Centro de costo', value: t.areaCentroCostoLabel),
      ExportMeta(label: 'Técnico asignado', value: (t.tecnico ?? '').trim().isNotEmpty ? t.tecnico!.trim() : 'Sin asignar'),
    ],
    sections: [
      ExportSection(
        title: 'Información del ticket',
        columns: const [ExportColumn('Campo', widthFlex: 1.2), ExportColumn('Valor', widthFlex: 2.8)],
        rows: [
          _row('ID de ticket', t.idTicket.toString()),
          _row('Folio', t.folio.isEmpty ? '—' : t.folio),
          _row('Asunto', t.asunto),
          _row('Descripción del problema', t.descripcionProblema),
          _row('¿Cómo ocurrió?', (t.comoOcurrio ?? '').trim().isEmpty ? '—' : t.comoOcurrio!.trim()),
          _row('Categoría', t.nombreCategoria),
          _row('Departamento', t.nombreDepartamento),
          _row('Solicitante', solicitante),
          _row('Usuario solicitante', t.usuarioSolicitante),
          _row('Correo solicitante', (t.correoSolicitante ?? '').trim().isEmpty ? '—' : t.correoSolicitante!.trim()),
          _row('Empleado', t.empleadoLabel),
          _row('Área / Centro de costo', t.areaCentroCostoLabel),
          _row('Equipo', '${t.codigoActivo} - ${t.nombreEquipo}'.trim()),
          _row('Categoría de equipo', t.categoriaEquipo),
          _row('Marca / Modelo / Serie', _join([t.marca, t.modelo, t.serie])),
          _row('Responsable del equipo', (t.empleadoEquipo ?? '').trim().isEmpty ? '—' : t.empleadoEquipo!.trim()),
          _row('Centro de costo equipo', (t.areaCentroCostoEquipo ?? '').trim().isEmpty ? '—' : t.areaCentroCostoEquipo!.trim()),
          _row('Técnico asignado', (t.tecnico ?? '').trim().isNotEmpty ? t.tecnico!.trim() : 'Sin asignar'),
          _row('Estado', t.estado),
          _row('Prioridad', t.prioridad),
          _row('Fecha de creación', formatFecha(t.fechaCreacion)),
          _row('Fecha de actualización', formatFecha(t.fechaActualizacion)),
          _row('Fecha de asignación', formatFecha(t.fechaAsignacion)),
          _row('Fecha inicio atención', formatFecha(t.fechaInicioAtencion)),
          _row('Fecha de resolución', formatFecha(t.fechaResolucion)),
          _row('Fecha de cierre', formatFecha(t.fechaCierre)),
          _row('Fecha de conformidad', formatFecha(t.fechaConformidad)),
          _row('Minutos de resolución', t.minutosResolucion?.toString() ?? 'Sin datos'),
          _row('Minutos en pausa', t.minutosPausa.toString()),
          _row('Tiempo trabajado efectivo', t.tiempoTrabajadoEfectivo == null ? 'Sin datos' : formatDuracion(t.tiempoTrabajadoEfectivo)),
          _row('En pausa', t.estaEnPausa ? 'Sí' : 'No'),
          _row('Motivo de pausa', (t.motivoPausa ?? '').trim().isEmpty ? '—' : t.motivoPausa!.trim()),
          _row('Conformidad', t.conformidad == null ? 'Sin datos' : (t.conformidadAceptada ? 'Aceptada' : 'Rechazada')),
          _row('Motivo de rechazo', (t.motivoRechazo ?? '').trim().isEmpty ? '—' : t.motivoRechazo!.trim()),
          _row('Encuesta - Nivel de satisfacción', t.nivelSatisfaccion?.toString() ?? 'Sin datos'),
          _row('Encuesta - ¿Solucionó el problema?', t.solucionoProblema == null ? 'Sin datos' : (t.solucionoProblema! ? 'Sí' : 'No')),
          _row('Encuesta - Categoría', (t.categoriaEncuesta ?? '').trim().isEmpty ? '—' : t.categoriaEncuesta!.trim()),
          _row('Encuesta - Comentarios', (t.comentariosEncuesta ?? '').trim().isEmpty ? '—' : t.comentariosEncuesta!.trim()),
          _row('Encuesta - Fecha de respuesta', formatFecha(t.fechaRespuesta)),
          _row('Total de adjuntos', t.totalAdjuntos.toString()),
        ],
      ),
      ExportSection(
        title: 'Historial / kardex del ticket',
        columns: const [
          ExportColumn('ID', widthFlex: 0.6, numeric: true),
          ExportColumn('Fecha y hora', widthFlex: 1.4),
          ExportColumn('Acción', widthFlex: 1.2),
          ExportColumn('Usuario', widthFlex: 1.4),
          ExportColumn('Estado anterior', widthFlex: 1.1),
          ExportColumn('Estado nuevo', widthFlex: 1.1),
          ExportColumn('Observación / detalle', widthFlex: 2.6),
        ],
        rows: [
          for (final h in detail.historial)
            [
              ExportCell.intNum(h.idHistorial),
              ExportCell.text(formatFecha(h.fechaRegistro)),
              ExportCell.text(h.accionLabel.isEmpty ? '—' : h.accionLabel),
              ExportCell.text(h.usuarioAccion.isEmpty ? '—' : h.usuarioAccion),
              ExportCell.text((h.estadoAnterior ?? '').trim().isEmpty ? '—' : h.estadoAnterior!),
              ExportCell.text((h.estadoNuevo ?? '').trim().isEmpty ? '—' : h.estadoNuevo!),
              ExportCell.text((h.observacion ?? '').trim().isEmpty ? '—' : h.observacion!.trim()),
            ],
        ],
      ),
      ExportSection(
        title: 'Evidencias / adjuntos',
        columns: const [
          ExportColumn('ID', widthFlex: 0.7, numeric: true),
          ExportColumn('Nombre de archivo', widthFlex: 2.2),
          ExportColumn('Tipo MIME', widthFlex: 1.2),
          ExportColumn('Tamaño (bytes)', widthFlex: 1.0, numeric: true),
          ExportColumn('Fecha de carga', widthFlex: 1.4),
          ExportColumn('Ruta', widthFlex: 1.6),
        ],
        rows: [
          for (final a in detail.adjuntos)
            [
              ExportCell.intNum(a.idAdjunto),
              ExportCell.text(a.nombreArchivoOriginal.isEmpty ? '—' : a.nombreArchivoOriginal),
              ExportCell.text((a.mimeType ?? '').trim().isEmpty ? '—' : a.mimeType!.trim()),
              ExportCell.number(a.tamanioBytes, a.tamanioBytes?.toString() ?? '—'),
              ExportCell.text(formatFecha(a.fechaSubida)),
              ExportCell.text(a.rutaAlmacenamiento.isEmpty ? '—' : a.rutaAlmacenamiento),
            ],
        ],
      ),
    ],
    // Signature lines required for solicitud de compra/consumo (ticket document context)
    signatureLines: const [
      'Solicitado por',
      'Aprobado por',
      'Recibido en Bodega',
    ],
  );
}

List<ExportCell> _row(String label, String value) => [ExportCell.text(label), ExportCell.text(value.trim().isEmpty ? '—' : value.trim())];

String _join(List<String?> parts) {
  final v = parts.whereType<String>().map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  return v.isEmpty ? '—' : v.join(' / ');
}

String _safe(String value) => value.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_');
