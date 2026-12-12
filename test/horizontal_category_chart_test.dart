import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/theme/app_theme.dart';
import 'package:macsa_tickets_app/features/reports/domain/entities/report_models.dart';
import 'package:macsa_tickets_app/features/reports/presentation/widgets/failure_chart_widget.dart';

Widget _harness(List<CountByKey> data, {double width = 360}) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: width,
          child: CategoryBarChart(data: data, horizontal: true),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('ordena las categorias de mayor a menor y usa Azul Petroleo', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _harness(const [
        CountByKey(clave: 'Baja', total: 4),
        CountByKey(clave: 'Critica', total: 11),
        CountByKey(clave: 'Media', total: 7),
      ]),
    );

    expect(tester.takeException(), isNull);

    final yCritica = tester.getTopLeft(find.text('Critica')).dy;
    final yMedia = tester.getTopLeft(find.text('Media')).dy;
    final yBaja = tester.getTopLeft(find.text('Baja')).dy;
    expect(yCritica, lessThan(yMedia));
    expect(yMedia, lessThan(yBaja));

    final barras = tester.widgetList<Container>(
      find.descendant(
        of: find.byType(CategoryBarChart),
        matching: find.byType(Container),
      ),
    );
    final barrasAzules = barras
        .where(
          (container) =>
              container.decoration is BoxDecoration &&
              (container.decoration! as BoxDecoration).color ==
                  AppTheme.chartBar,
        )
        .toList();
    expect(barrasAzules, hasLength(3));

    final anchos = [
      for (final barra in barrasAzules)
        tester.getSize(find.byWidget(barra)).width,
    ];
    expect(anchos[0], greaterThan(anchos[1]));
    expect(anchos[1], greaterThan(anchos[2]));
  });

  testWidgets('no desborda con etiquetas largas en una tarjeta angosta', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(300, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _harness(const [
        CountByKey(clave: 'Mantenimiento preventivo de equipos', total: 18),
        CountByKey(clave: 'Redes y conectividad', total: 12),
        CountByKey(clave: 'Equipos de computo', total: 9),
        CountByKey(clave: 'Impresoras', total: 7),
        CountByKey(clave: 'Telefonia', total: 5),
        CountByKey(clave: 'Accesos y cuentas', total: 3),
        CountByKey(clave: 'Otros', total: 1),
      ], width: 260),
    );

    expect(tester.takeException(), isNull);
  });
}
