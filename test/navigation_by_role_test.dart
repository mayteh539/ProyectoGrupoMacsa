import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/router/navigation_items.dart';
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
  group('navegacion principal por rol', () {
    test('la barra inferior muestra siempre todas las etiquetas', () {
      expect(
        bottomLabelBehavior,
        NavigationDestinationLabelBehavior.alwaysShow,
      );
    });

    test('administrador usa menu vertical y ve todas las secciones', () {
      final user = _usuario('ADMIN_IT');
      final items = navItemsFor(user);

      expect(usesVerticalNavigation(user), isTrue);
      expect(items.map((item) => item.label).toList(), [
        'Tickets',
        'Dashboard',
        'Reportes',
        'Equipos',
        'Empleados',
        'Auditoría',
        'Soporte externo',
        'Perfil',
      ]);
      expect(items.map((item) => item.branch).toList(), [
        0,
        1,
        2,
        3,
        4,
        5,
        7,
        6,
      ]);
    });

    test('tecnico ve tickets, equipos, soporte externo y perfil', () {
      final user = _usuario('TECNICO_IT');
      final items = navItemsFor(user);

      expect(usesVerticalNavigation(user), isFalse);
      expect(items.map((item) => item.label).toList(), [
        'Tickets',
        'Equipos',
        'Soporte externo',
        'Perfil',
      ]);
      expect(items.map((item) => item.branch).toList(), [0, 3, 7, 6]);
    });

    test('usuario usa barra inferior y solo ve tickets y perfil', () {
      final user = _usuario('SOLICITANTE');
      final items = navItemsFor(user);

      expect(usesVerticalNavigation(user), isFalse);
      expect(items.map((item) => item.label).toList(), ['Tickets', 'Perfil']);
      expect(items.map((item) => item.branch).toList(), [0, 6]);
    });
  });
}
