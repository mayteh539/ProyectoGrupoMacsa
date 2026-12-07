import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/features/audit/domain/entities/auditoria_evento.dart';
import 'package:macsa_tickets_app/features/employees/domain/entities/empleado.dart';

void main() {
  group('exportación de empleados', () {
    test('los formatos exponen extensión, MIME y etiqueta correctos', () {
      expect(EmpleadoExportFormat.pdf.extension, 'pdf');
      expect(EmpleadoExportFormat.pdf.mimeType, 'application/pdf');
      expect(EmpleadoExportFormat.pdf.label, 'Exportar en PDF');

      expect(EmpleadoExportFormat.xlsx.extension, 'xlsx');
      expect(
        EmpleadoExportFormat.xlsx.mimeType,
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
      expect(EmpleadoExportFormat.xlsx.label, 'Exportar en Excel (.xlsx)');
    });

    test('auditoría muestra la acción exacta y el detalle de la descarga', () {
      const evento = AuditoriaEvento(
        idAuditoria: 1,
        entidad: 'Empleado',
        registroId: 0,
        accion: 'EXPORTAR_EMPLEADOS_PDF',
        nombreActor: 'Administrador',
        rolActor: 'ADMIN_IT',
        rolActorLabel: 'Administrador',
        resumenDatos: '{"formato":"PDF","detalle":"Filtros: Estado: Activos. Registros descargados: 3.","registros_descargados":3,"nombre_archivo":"empleados_2026-11-27.pdf","filtros":{"busqueda":"Ninguno","tipo":"Todos","estado":"Activos"}}',
        fechaEvento: '2026-11-27T14:35:02',
      );

      expect(AuditoriaEvento.accionLabel(evento.accion), 'Exportación PDF');
      expect(
        AuditoriaEvento.accionLabel('EXPORTAR_EMPLEADOS_XLSX'),
        'Exportación Excel',
      );
      expect(evento.esExportacionEmpleados, isTrue);
      expect(evento.referencia, 'Listado de empleados');

      final etiquetas = evento.datosPrincipales
          .map((dato) => dato.key)
          .toList();
      expect(etiquetas, contains('Detalle'));
      expect(etiquetas, contains('Registros descargados'));
      expect(etiquetas, contains('Estado'));

      final detalle = evento.datosPrincipales.firstWhere(
        (dato) => dato.key == 'Detalle',
      );
      expect(detalle.value, contains('Registros descargados: 3'));
    });
  });
}
