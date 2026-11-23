import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/features/auth/domain/entities/usuario.dart';

Usuario _usuario(String rol) {
  return Usuario(
    idUsuario: 1,
    nombreCompleto: 'Prueba',
    usuario: 'prueba',
    rol: rol,
    idRol: 1,
    idDepartamento: 1,
    departamento: 'Administracion',
    activo: true,
  );
}

void main() {
  group('permisos por rol', () {
    test('empleado solo ve tickets y perfil, y puede crear tickets', () {
      final user = _usuario('SOLICITANTE');
      expect(user.isSolicitante, isTrue);
      expect(user.puedeCrearTicket, isTrue);
      expect(user.puedeVerEquipos, isFalse);
      expect(user.puedeVerReportes, isFalse);
      expect(user.puedeAsignarTicket, isFalse);
      expect(user.puedeGestionarEquipos, isFalse);
      expect(user.puedeGestionarUsuarios, isFalse);
      expect(user.puedeGestionarEmpleados, isFalse);
    });

    test('tecnico ve equipos en solo lectura y no crea tickets ni reportes', () {
      final user = _usuario('TECNICO_IT');
      expect(user.isTecnico, isTrue);
      expect(user.puedeCrearTicket, isFalse);
      expect(user.puedeVerEquipos, isTrue);
      expect(user.puedeGestionarEquipos, isFalse);
      expect(user.puedeVerReportes, isFalse);
      expect(user.puedeAsignarTicket, isFalse);
      expect(user.puedeGestionarUsuarios, isFalse);
      expect(user.puedeGestionarEmpleados, isFalse);
    });

    test('administrador tiene control total', () {
      final user = _usuario('ADMIN_IT');
      expect(user.isAdmin, isTrue);
      expect(user.puedeCrearTicket, isTrue);
      expect(user.puedeVerEquipos, isTrue);
      expect(user.puedeGestionarEquipos, isTrue);
      expect(user.puedeVerReportes, isTrue);
      expect(user.puedeAsignarTicket, isTrue);
      expect(user.puedeGestionarUsuarios, isTrue);
      expect(user.puedeGestionarEmpleados, isTrue);
    });
  });
}
