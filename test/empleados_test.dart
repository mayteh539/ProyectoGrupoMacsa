import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/features/employees/data/models/empleado_model.dart';
import 'package:macsa_tickets_app/features/employees/domain/entities/empleado.dart';
import 'package:macsa_tickets_app/features/tickets/data/models/ticket_models.dart';

Empleado _empleado({required bool esPersonalIt}) {
  return Empleado(
    idEmpleado: 7,
    nombre: 'Sofia Ramirez',
    puesto: 'Administradora de IT',
    areaCentroCosto: 'Administracion',
    esPersonalIt: esPersonalIt,
    activo: true,
  );
}

void main() {
  group('maestro de empleados', () {
    test('los tres campos solicitados estan presentes', () {
      final empleado = _empleado(esPersonalIt: true);
      expect(empleado.nombre, isNotEmpty);
      expect(empleado.puesto, isNotEmpty);
      expect(empleado.areaCentroCosto, isNotEmpty);
    });

    test('solo el equipo de IT puede recibir tickets', () {
      expect(_empleado(esPersonalIt: true).puedeRecibirTickets, isTrue);
      expect(_empleado(esPersonalIt: false).puedeRecibirTickets, isFalse);
      expect(
        _empleado(esPersonalIt: true).tipoLabel,
        'Equipo de IT',
      );
      expect(
        _empleado(esPersonalIt: false).tipoLabel,
        'Empleado',
      );
    });

    test('empleados no IT solo pueden tener rol de solicitante', () {
      for (final rol in ['ADMIN_IT', 'TECNICO_IT', 'SOLICITANTE']) {
        expect(
          rolPermitidoParaEmpleado(
            esPersonalIt: true,
            rol: rol,
          ),
          isTrue,
          reason: 'Personal de IT puede tener $rol',
        );
      }

      expect(
        rolPermitidoParaEmpleado(
          esPersonalIt: false,
          rol: 'SOLICITANTE',
        ),
        isTrue,
      );
      expect(
        rolPermitidoParaEmpleado(
          esPersonalIt: false,
          rol: 'TECNICO_IT',
        ),
        isFalse,
      );
      expect(
        rolPermitidoParaEmpleado(
          esPersonalIt: false,
          rol: 'ADMIN_IT',
        ),
        isFalse,
      );
    });

    test('modelo normaliza booleanos y trazabilidad del backend', () {
      final empleado = EmpleadoModel.fromJson({
        'id_empleado': '12',
        'nombre': 'Diego Morales',
        'puesto': 'Tecnico de Soporte',
        'area_centro_costo': 'Administracion',
        'es_personal_it': 1,
        'activo': 'true',
        'tiene_usuario': true,
        'id_usuario': 34,
        'correo': 'diego@macsa.com',
      });

      expect(empleado.idEmpleado, 12);
      expect(empleado.esPersonalIt, isTrue);
      expect(empleado.activo, isTrue);
      expect(empleado.tieneUsuario, isTrue);
      expect(empleado.idUsuario, 34);
    });

    test('ticket conserva la trazabilidad del empleado y del equipo', () {
      final ticket = TicketModel.fromJson({
        'id_ticket': 5,
        'asunto': 'Impresora sin tinta',
        'descripcion_problema': 'La impresora no imprime',
        'prioridad': 'MEDIA',
        'estado': 'ABIERTO',
        'fecha_creacion': '2026-11-20T09:00:00.000Z',
        'fecha_actualizacion': '2026-11-20T09:00:00.000Z',
        'id_solicitante': 10,
        'solicitante': 'Juan Perez',
        'usuario_solicitante': 'jperez',
        'id_equipo': 3,
        'codigo_activo': 'EQ-003',
        'nombre_equipo': 'Impresora',
        'categoria_equipo': 'Impresora',
        'id_categoria': 1,
        'nombre_categoria': 'Hardware',
        'id_departamento': 1,
        'nombre_departamento': 'Produccion',
        'total_adjuntos': 0,
        'id_empleado': 12,
        'empleado': 'Laura Hernandez',
        'empleado_puesto': 'Coordinadora de Produccion',
        'area_centro_costo': 'Produccion',
        'id_empleado_equipo': 12,
        'empleado_equipo': 'Laura Hernandez',
        'area_centro_costo_equipo': 'Produccion',
      });

      expect(ticket.idEmpleado, 12);
      expect(ticket.empleadoLabel, 'Laura Hernandez');
      expect(ticket.areaCentroCostoLabel, 'Produccion');
      expect(ticket.idEmpleadoEquipo, 12);
      expect(ticket.empleadoEquipo, 'Laura Hernandez');
      expect(ticket.areaCentroCostoEquipo, 'Produccion');
    });
  });
}
