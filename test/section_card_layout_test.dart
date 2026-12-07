import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/widgets/app_widgets.dart';

void main() {
  for (final ancho in <double>[320, 400]) {
    testWidgets(
      'SectionCard mantiene titulo y accion dentro del ancho $ancho',
      (tester) async {
        tester.view.physicalSize = Size(ancho, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.8)),
              child: child!,
            ),
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: SectionCard(
                  title: 'Administracion de usuarios',
                  icon: Icons.manage_accounts_outlined,
                  trailing: TextButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.person_add_outlined),
                    label: const Text('Crear usuario'),
                  ),
                  child: const Text('Contenido'),
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(
          tester.getRect(find.text('Crear usuario')).right,
          lessThanOrEqualTo(ancho),
        );
      },
    );
  }
}
