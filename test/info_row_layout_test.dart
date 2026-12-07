import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/widgets/app_widgets.dart';

void main() {
  testWidgets(
    'InfoRow separa etiqueta y valor en una pantalla movil estrecha',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: InfoRow(
                label: 'Estado',
                value: 'Activo',
                icon: Icons.verified_user_outlined,
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);

      final etiqueta = tester.getRect(find.text('Estado'));
      final valor = tester.getRect(find.text('Activo'));
      expect(valor.left, greaterThan(etiqueta.right));
      expect(valor.right, lessThanOrEqualTo(320));
    },
  );
}
