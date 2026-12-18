import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/core/theme/app_theme.dart';
import 'package:macsa_tickets_app/core/widgets/honduras_clock.dart';
import 'package:macsa_tickets_app/features/auth/presentation/pages/login_page.dart';
import 'package:macsa_tickets_app/features/auth/presentation/providers/auth_provider.dart';

class _UnauthenticatedAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => const AuthState(status: AuthStatus.unauthenticated);
}

Future<void> _mountLogin(
  WidgetTester tester,
  Size size, {
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [authProvider.overrideWith(_UnauthenticatedAuthNotifier.new)],
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: Column(
            children: [
              const HondurasClockHeader(),
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
        home: const LoginPage(),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('login muestra solo la tarjeta centrada en Web sin bloque lateral', (
    tester,
  ) async {
    await _mountLogin(tester, const Size(1280, 800));

    expect(tester.takeException(), isNull);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Acceda con su cuenta corporativa.'), findsOneWidget);
    expect(find.text('Usuario'), findsOneWidget);
    expect(find.text('Contraseña'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.byType(HondurasClockHeader), findsOneWidget);

    // El bloque lateral izquierdo fue eliminado por completo.
    expect(find.textContaining('Soporte tecnico'), findsNothing);
    expect(find.text('Folios TCK'), findsNothing);
    expect(find.text('Kardex auditable'), findsNothing);
    expect(find.text('Encuesta de calidad'), findsNothing);

    // La tarjeta queda centrada horizontalmente y dentro del ancho elegante.
    final cardRect = tester.getRect(find.byType(Card));
    expect(cardRect.width, lessThanOrEqualTo(430));
    expect(cardRect.center.dx, closeTo(640, 1));

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('login no desborda en pantalla movil estrecha (320 px)', (
    tester,
  ) async {
    await _mountLogin(tester, const Size(320, 640), textScale: 1.5);

    expect(tester.takeException(), isNull);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Contraseña'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
