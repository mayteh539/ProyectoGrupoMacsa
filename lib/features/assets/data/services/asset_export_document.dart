import '../../../../core/export/export_models.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/honduras_time.dart';
import '../../domain/entities/equipo.dart';

ExportDocument buildAssetsExportDocument({
  required List<Equipo> equipos,
  String? generatedBy,
  String? department,
  String? filtroResumen,
}) {
  final now = formatAhoraHonduras(conSegundos: true);
  return ExportDocument(
    title: 'Inventario de equipos',
    subtitle: 'Macsa Tickets',
    folio: 'EQ-${_fileStamp()}',
    generatedAtIsoHonduras: now,
    generatedBy: (generatedBy ?? '').trim().isNotEmpty ? generatedBy!.trim() : 'Usuario del sistema',
    department: (department ?? '').trim(),
    fileBaseName: 'equipos_macsa_${_fileStamp()}',
    meta: [
      ExportMeta(label: 'Total de equipos', value: '${equipos.length}'),
      if ((filtroResumen ?? '').trim().isNotEmpty)
        ExportMeta(label: 'Filtros aplicados', value: filtroResumen!.trim()),
    ],
    sections: [
      ExportSection(
        title: 'Listado de equipos',
        columns: const [
          ExportColumn('ID', widthFlex: 0.7, numeric: true),
          ExportColumn('Código de activo', widthFlex: 1.2),
          ExportColumn('Nombre del equipo', widthFlex: 1.6),
          ExportColumn('Categoría', widthFlex: 1.2),
          ExportColumn('Marca', widthFlex: 1.0),
          ExportColumn('Modelo', widthFlex: 1.0),
          ExportColumn('Serie', widthFlex: 1.2),
          ExportColumn('Departamento', widthFlex: 1.4),
          ExportColumn('Empleado responsable', widthFlex: 1.5),
          ExportColumn('Área / Centro de costo', widthFlex: 1.5),
          ExportColumn('Estado operativo', widthFlex: 1.1),
          ExportColumn('Activo', widthFlex: 0.8),
          ExportColumn('Fecha de ingreso', widthFlex: 1.2),
        ],
        rows: [
          for (final e in equipos)
            [
              ExportCell.intNum(e.idEquipo),
              ExportCell.text(_v(e.codigoActivo)),
              ExportCell.text(_v(e.nombreEquipo)),
              ExportCell.text(_v(e.categoria)),
              ExportCell.text(_v(e.marca)),
              ExportCell.text(_v(e.modelo)),
              ExportCell.text(_v(e.serie)),
              ExportCell.text(_v(e.departamento)),
              ExportCell.text(_v(e.empleadoResponsable)),
              ExportCell.text(_v(e.areaCentroCostoResponsable)),
              ExportCell.text(_v(e.estadoOperativo)),
              ExportCell.text(e.activo ? 'Sí' : 'No'),
              ExportCell.text(e.fechaIngreso == null ? '—' : formatFecha(e.fechaIngreso)),
            ],
        ],
        caption: 'Total de registros: ${equipos.length}',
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
