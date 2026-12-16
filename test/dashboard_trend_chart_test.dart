import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/features/reports/domain/entities/dashboard_snapshot.dart';
import 'package:macsa_tickets_app/features/reports/presentation/widgets/dashboard_charts.dart';

void main() {
  const meses = [
    'Ene',
    'Feb',
    'Mar',
    'Abr',
    'May',
    'Jun',
    'Jul',
    'Ago',
    'Sep',
    'Oct',
    'Nov',
    'Dic',
  ];

  final points = [
    for (var i = 0; i < meses.length; i++)
      DashboardTrendPoint(label: meses[i], creados: i % 4, resueltos: i % 3),
  ];

  testWidgets('muestra los 12 meses sin overflow en pantalla angosta', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            height: 250,
            child: DashboardTrendChart(points: points),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    for (final mes in meses) {
      expect(find.text(mes), findsOneWidget);
    }
  });
}
