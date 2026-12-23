import '../../../../core/export/export_models.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/honduras_time.dart';
import '../../domain/entities/external_support_models.dart';

ExportDocument buildExternalSupportExportDocument({
  required List<ExternalProviderSystem> providers,
  required List<ExternalEscalation> escalations,
  List<ExternalSupportAuditEntry> audit = const [],
  String? generatedBy,
}) {
  final now = formatAhoraHonduras(conSegundos: true);
  final providersById = {for (final p in providers) p.id: p};

  return ExportDocument(
    title: 'Reporte de soporte externo',
    subtitle: 'Macsa Tickets',
    folio: 'SE-${_fileStamp()}',
    generatedAtIsoHonduras: now,
    generatedBy: (generatedBy ?? '').trim().isNotEmpty ? generatedBy!.trim() : 'Usuario del sistema',
    fileBaseName: 'soporte_externo_macsa_${_fileStamp()}',
    meta: [
      ExportMeta(label: 'Proveedores / sistemas', value: '${providers.length}'),
      ExportMeta(label: 'Escalaciones registradas', value: '${escalations.length}'),
      ExportMeta(label: 'Movimientos en bitácora', value: '${audit.length}'),
      ExportMeta(label: 'Zona horaria', value: 'Honduras (UTC-6)'),
    ],
    sections: [
      ExportSection(
        title: 'Proveedores / sistemas externos',
        columns: const [
          ExportColumn('ID', widthFlex: 1.0),
          ExportColumn('Nombre del sistema', widthFlex: 1.4),
          ExportColumn('Proveedor', widthFlex: 1.4),
          ExportColumn('Contacto', widthFlex: 1.2),
          ExportColumn('Teléfono', widthFlex: 1.0),
          ExportColumn('Correo', widthFlex: 1.4),
          ExportColumn('Horario (UTC-6)', widthFlex: 1.2),
          ExportColumn('Estado', widthFlex: 0.9),
          ExportColumn('Fecha de registro', widthFlex: 1.3),
          ExportColumn('Fecha de baja', widthFlex: 1.3),
          ExportColumn('Motivo de baja', widthFlex: 2.0),
        ],
        rows: [
          for (final p in providers)
            [
              ExportCell.text(_v(p.id)),
              ExportCell.text(_v(p.nombreSistema)),
              ExportCell.text(_v(p.proveedor)),
              ExportCell.text(_v(p.contacto)),
              ExportCell.text(_v(p.telefono)),
              ExportCell.text(_v(p.correo)),
              ExportCell.text(_v(formatHorarioSoporteExterno(p.horarioUtc6))),
              ExportCell.text(p.estado.label),
              ExportCell.text(formatFecha(p.fechaRegistro)),
              ExportCell.text(p.fechaBajaIso == null ? '—' : formatFecha(p.fechaBajaIso)),
              ExportCell.text(_v(p.motivoBaja)),
            ],
        ],
        caption: 'Total de proveedores/sistemas: ${providers.length}',
      ),
      ExportSection(
        title: 'Escalaciones a proveedores',
        columns: const [
          ExportColumn('ID', widthFlex: 1.0),
          ExportColumn('Ticket interno', widthFlex: 1.1, numeric: true),
          ExportColumn('Folio ticket', widthFlex: 1.2),
          ExportColumn('Sistema', widthFlex: 1.3),
          ExportColumn('Proveedor', widthFlex: 1.3),
          ExportColumn('Folio externo', widthFlex: 1.3),
          ExportColumn('Estado', widthFlex: 1.1),
          ExportColumn('Fecha escalación (UTC-6)', widthFlex: 1.5),
          ExportColumn('Fecha retorno (UTC-6)', widthFlex: 1.5),
          ExportColumn('Tiempo externo', widthFlex: 1.0),
          ExportColumn('Notas de seguimiento', widthFlex: 2.2),
        ],
        rows: [
          for (final e in escalations)
            [
              ExportCell.text(_v(e.id)),
              ExportCell.intNum(e.idTicket),
              ExportCell.text(_v(e.folioTicket)),
              ExportCell.text(_v(e.nombreSistema.isEmpty ? providersById[e.idProveedorSistema]?.nombreSistema : e.nombreSistema)),
              ExportCell.text(_v(e.proveedor.isEmpty ? providersById[e.idProveedorSistema]?.proveedor : e.proveedor)),
              ExportCell.text(_v(e.folioExterno)),
              ExportCell.text(e.estado.label),
              ExportCell.text(formatFecha(e.fechaEscalacionIso)),
              ExportCell.text(e.fechaRetornoIso == null ? 'Sin datos' : formatFecha(e.fechaRetornoIso)),
              ExportCell.text(e.minutosExternos == null ? 'Sin datos' : formatDuracion(e.minutosExternos)),
              ExportCell.text(e.notas.isEmpty ? '—' : e.notas.map((n) => '[${formatFecha(n.fechaHoraIso)} ${n.autor}] ${n.texto}').join(' | ')),
            ],
        ],
        caption: 'Total de escalaciones: ${escalations.length}',
      ),
      ExportSection(
        title: 'Bitácora local de soporte externo',
        columns: const [
          ExportColumn('ID', widthFlex: 1.6),
          ExportColumn('Fecha y hora (UTC-6)', widthFlex: 1.6),
          ExportColumn('Acción', widthFlex: 1.0),
          ExportColumn('Entidad', widthFlex: 1.2),
          ExportColumn('Actor', widthFlex: 1.3),
          ExportColumn('Detalle', widthFlex: 2.2),
          ExportColumn('Motivo', widthFlex: 1.8),
        ],
        rows: [
          for (final a in audit)
            [
              ExportCell.text(_v(a.id)),
              ExportCell.text(formatFecha(a.fechaIso)),
              ExportCell.text(_v(a.accion)),
              ExportCell.text(_v(a.entidad)),
              ExportCell.text(_v(a.actor)),
              ExportCell.text(_v(a.detalle)),
              ExportCell.text(_v(a.motivo)),
            ],
        ],
        caption: 'Total de movimientos: ${audit.length}',
      ),
    ],
  );
}

String _v(String? value) => (value == null || value.trim().isEmpty) ? '—' : value.trim();

String _fileStamp() {
  final n = HondurasTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${n.year}${two(n.month)}${two(n.day)}_${two(n.hour)}${two(n.minute)}${two(n.second)}';
}
