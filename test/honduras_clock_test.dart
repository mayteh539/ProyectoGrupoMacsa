import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/widgets/honduras_clock.dart';

void main() {
  testWidgets('no desborda en 320 px con el texto ampliado', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.8)),
          child: child ?? const SizedBox.shrink(),
        ),
        home: const Scaffold(body: Center(child: HondurasClock())),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel(RegExp('Hora de Honduras')), findsOneWidget);

    semantics.dispose();

    // Desmonta el reloj para cancelar su Timer antes de cerrar la prueba.
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('el reloj flotante no bloquea los toques de debajo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            fit: StackFit.expand,
            alignment: Alignment.topLeft,
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => tapped = true,
                ),
              ),
              const FloatingHondurasClock(),
            ],
          ),
        ),
      ),
    );

    final clock = find.byType(HondurasClock);
    expect(clock, findsOneWidget);

    // Un toque sobre el reloj debe atravesarlo y llegar al fondo.
    await tester.tapAt(tester.getRect(clock).center);
    await tester.pump();

    expect(tapped, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'en Android el reloj queda sobre la barra inferior y a la derecha',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: [FloatingHondurasClock()],
            ),
          ),
        ),
      );

      final rect = tester.getRect(find.byType(HondurasClock));
      // Reserva de la barra de navegación inferior (80 px + margen).
      expect(rect.bottom, lessThanOrEqualTo(640 - 80));
      // Compacto: no se sale por la derecha y no invade el menú lateral.
      expect(rect.right, lessThanOrEqualTo(360 - 12));
      expect(rect.left, greaterThan(0));

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'en Android el reloj ocupa una franja reservada y no tapa contenido',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final contentKey = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: Column(
            children: [
              Expanded(child: SizedBox.expand(key: contentKey)),
              const HondurasClockFooter(),
            ],
          ),
        ),
      );

      final contentRect = tester.getRect(find.byKey(contentKey));
      final clockRect = tester.getRect(find.byType(HondurasClock));

      // El reloj empieza donde termina el contenido: no se superpone.
      expect(clockRect.top, greaterThanOrEqualTo(contentRect.bottom));
      expect(clockRect.bottom, lessThanOrEqualTo(640));
      expect(clockRect.right, lessThanOrEqualTo(360 - 12));

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('en Web el reloj deja libre el menú lateral izquierdo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [FloatingHondurasClock()],
          ),
        ),
      ),
    );

    final rect = tester.getRect(find.byType(HondurasClock));
    // El sidebar colapsado mide 84 px: el reloj debe empezar a su derecha.
    expect(rect.left, greaterThanOrEqualTo(84));
    expect(rect.bottom, lessThanOrEqualTo(700 - 16));

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
