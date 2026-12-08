import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/theme/app_theme.dart';
import 'package:macsa_tickets_app/features/assets/domain/entities/equipo.dart';
import 'package:macsa_tickets_app/features/assets/presentation/providers/assets_provider.dart';
import 'package:macsa_tickets_app/features/notifications/domain/entities/notificacion.dart';
import 'package:macsa_tickets_app/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:macsa_tickets_app/features/notifications/presentation/providers/notifications_provider.dart';
import 'package:macsa_tickets_app/features/reports/presentation/pages/dashboard_page.dart';
import 'package:macsa_tickets_app/features/reports/presentation/providers/reports_provider.dart';
import 'package:macsa_tickets_app/features/tickets/domain/entities/ticket.dart';

class _FakeNotificationsRepository implements NotificationsRepository {
  @override
  Future<NotificacionesPage> list({int limit = 30}) async {
    return const NotificacionesPage(items: [], noLeidas: 0, total: 0);
  }

  @override
  Future<Notificacion> markAsRead(int idNotificacion) {
    throw UnimplementedError();
  }

  @override
  Future<int> markAllAsRead() async => 0;
}

void main() {
  for (final ancho in <double>[320, 360, 480, 600, 900]) {
    testWidgets('Dashboard no desborda a $ancho px', (tester) async {
      tester.view.physicalSize = Size(ancho, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardTicketsProvider.overrideWith((ref) async => <Ticket>[]),
            departamentosProvider.overrideWith((ref) async => <Departamento>[]),
            notificationsRepositoryProvider.overrideWithValue(
              _FakeNotificationsRepository(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.4)),
              child: child ?? const SizedBox.shrink(),
            ),
            home: const DashboardPage(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  }
}
