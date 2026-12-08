import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/constants/roles.dart';
import 'package:macsa_tickets_app/core/router/navigation_items.dart';
import 'package:macsa_tickets_app/core/theme/app_theme.dart';
import 'package:macsa_tickets_app/features/auth/domain/entities/usuario.dart';

const _admin = Usuario(
  idUsuario: 1,
  nombreCompleto: 'Administrador',
  usuario: 'admin',
  rol: AppRoles.admin,
  idRol: 1,
  idDepartamento: 1,
  departamento: 'TI',
  activo: true,
);

void main() {
  group('bottomLabelBehaviorFor', () {
    test('oculta etiquetas cuando cada destino mide menos de 88 px', () {
      // Un auditor tiene 5 destinos: a 320 px cada uno recibe 64 px y la
      // etiqueta "Dashboard" se cortaria.
      expect(
        bottomLabelBehaviorFor(count: 5, width: 320),
        NavigationDestinationLabelBehavior.alwaysHide,
      );
      expect(
        bottomLabelBehaviorFor(count: 7, width: 480),
        NavigationDestinationLabelBehavior.alwaysHide,
      );
    });

    test('muestra solo la activa con muchos destinos y ancho suficiente', () {
      expect(
        bottomLabelBehaviorFor(count: 7, width: 700),
        NavigationDestinationLabelBehavior.onlyShowSelected,
      );
    });

    test('muestra todas cuando hay espacio y pocos destinos', () {
      expect(
        bottomLabelBehaviorFor(count: 3, width: 360),
        NavigationDestinationLabelBehavior.alwaysShow,
      );
    });
  });

  for (final ancho in <double>[320, 360, 480, 560, 640, 720, 880]) {
    testWidgets('la barra inferior no desborda a $ancho px', (tester) async {
      tester.view.physicalSize = Size(ancho, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final destinations = navItemsFor(_admin);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child ?? const SizedBox.shrink(),
          ),
          home: Scaffold(
            bottomNavigationBar: NavigationBar(
              selectedIndex: 1,
              labelBehavior: bottomLabelBehaviorFor(
                count: destinations.length,
                width: ancho,
              ),
              destinations: [
                for (final item in destinations)
                  NavigationDestination(
                    icon: Icon(item.icon),
                    selectedIcon: Icon(item.selected),
                    label: item.label,
                  ),
              ],
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  }
}
