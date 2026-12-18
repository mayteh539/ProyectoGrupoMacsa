import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/utils/honduras_time.dart';
import 'package:macsa_tickets_app/core/widgets/honduras_clock.dart';

Widget _headerHarness({
  required GlobalKey contentKey,
  required double textScale,
}) {
  return MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: child ?? const SizedBox.shrink(),
    ),
    home: Column(
      children: [
        const HondurasClockHeader(),
        Expanded(child: SizedBox.expand(key: contentKey)),
      ],
    ),
  );
}

/// Recorre todos los tramos de texto de un [RichText] para inspeccionar estilos.
Iterable<TextSpan> _flatten(InlineSpan span) sync* {
  if (span is TextSpan) {
    yield span;
    for (final child in span.children ?? const <InlineSpan>[]) {
      yield* _flatten(child);
    }
  }
}

void main() {
  testWidgets('el reloj no desborda en 320 px con el texto ampliado', (
    tester,
  ) async {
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

  testWidgets('el reloj usa numeros tabulares', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: HondurasClock(compact: true))),
      ),
    );

    final hora = RegExp(r'^\d{2}:\d{2}:\d{2}$');
    var encontrado = false;
    for (final richText in tester.widgetList<RichText>(find.byType(RichText))) {
      for (final span in _flatten(richText.text)) {
        if (span.text != null && hora.hasMatch(span.text!)) {
          final features = span.style?.fontFeatures ?? const [];
          expect(
            features.any((feature) => feature.feature == 'tnum'),
            isTrue,
            reason: 'La hora debe usar FontFeature.tabularFigures().',
          );
          encontrado = true;
        }
      }
    }
    expect(encontrado, isTrue, reason: 'No se encontro el texto de la hora.');

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('el indicador se dibuja con codigo y no usa imagenes', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: HondurasClock())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CustomPaint), findsWidgets);
    expect(find.byType(Image), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('usa un icono distinto para sol y luna', () {
    expect(HondurasClock.iconForPhase(SkyPhase.sun), Icons.wb_sunny_rounded);
    expect(HondurasClock.iconForPhase(SkyPhase.moon), Icons.dark_mode_rounded);

    final icons = {
      for (final phase in SkyPhase.values) HondurasClock.iconForPhase(phase),
    };
    expect(icons, hasLength(SkyPhase.values.length));
  });

  for (final ancho in <double>[280, 320, 360, 600]) {
    testWidgets(
      'el encabezado compacto no desborda ni tapa contenido a $ancho px',
      (tester) async {
        tester.view.physicalSize = Size(ancho, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        final contentKey = GlobalKey();
        await tester.pumpWidget(
          _headerHarness(contentKey: contentKey, textScale: 1.8),
        );

        final headerRect = tester.getRect(find.byType(HondurasClockHeader));
        final contentRect = tester.getRect(find.byKey(contentKey));
        final clockRect = tester.getRect(find.byType(HondurasClock));

        // El encabezado esta arriba y el contenido empieza donde termina.
        expect(headerRect.top, 0);
        expect(headerRect.bottom, HondurasClockHeader.compactHeight);
        expect(contentRect.top, greaterThanOrEqualTo(headerRect.bottom));

        // El reloj queda dentro de la pantalla y con la etiqueta corta.
        expect(clockRect.left, greaterThanOrEqualTo(0));
        expect(clockRect.right, lessThanOrEqualTo(ancho));
        expect(find.text('Honduras · UTC-6'), findsOneWidget);

        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets('en Web el encabezado muestra la leyenda completa', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final contentKey = GlobalKey();
    await tester.pumpWidget(
      _headerHarness(contentKey: contentKey, textScale: 1.3),
    );

    final headerRect = tester.getRect(find.byType(HondurasClockHeader));
    final contentRect = tester.getRect(find.byKey(contentKey));

    expect(headerRect.bottom, HondurasClockHeader.wideHeight);
    expect(contentRect.top, greaterThanOrEqualTo(headerRect.bottom));
    expect(find.text('Hora oficial de Honduras · UTC-6'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('el encabezado respeta el safe area superior', (tester) async {
    tester.view.physicalSize = const Size(360, 700);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 24);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: HondurasClockHeader())),
    );

    final headerRect = tester.getRect(find.byType(HondurasClockHeader));
    final clockRect = tester.getRect(find.byType(HondurasClock));

    // La franja completa incluye el inset del sistema y el reloj queda debajo.
    expect(headerRect.top, 0);
    expect(headerRect.bottom, 24 + HondurasClockHeader.compactHeight);
    expect(clockRect.top, greaterThanOrEqualTo(24));

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('tocar el reloj abre la vista minimalista del ciclo solar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: HondurasClock())),
      ),
    );
    await tester.pump();

    await tester.tap(find.byType(HondurasClock));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Hora oficial de Honduras (UTC-6)'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);

    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
