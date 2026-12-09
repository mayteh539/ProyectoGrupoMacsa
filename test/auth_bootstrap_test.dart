import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:macsa_tickets_app/app.dart';
import 'package:macsa_tickets_app/features/auth/domain/entities/acceso_reciente.dart';
import 'package:macsa_tickets_app/features/auth/domain/entities/usuario.dart';
import 'package:macsa_tickets_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:macsa_tickets_app/features/auth/presentation/providers/auth_provider.dart';

class _BrokenAuthRepository implements AuthRepository {
  @override
  Future<AuthSession> login(String usuario, String password) =>
      throw UnimplementedError();

  @override
  Future<Usuario> me() => throw UnimplementedError();

  @override
  Future<List<AccesoReciente>> loginHistory({int limit = 10}) =>
      throw UnimplementedError();

  @override
  Future<Usuario> updateProfile(String nombreCompleto) =>
      throw UnimplementedError();

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => throw UnimplementedError();

  @override
  Future<void> logout() async {}

  @override
  Future<String?> readToken() async {
    throw StateError(
      'Falta API_URL. Ejecute con --dart-define=API_URL=http://localhost:3000',
    );
  }
}

void main() {
  test('bootstrap reporta el error en lugar de quedarse en checking', () async {
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWith((ref) => _BrokenAuthRepository()),
      ],
    );
    addTearDown(container.dispose);

    await container.read(authProvider.notifier).bootstrap();

    final state = container.read(authProvider);
    expect(state.status, AuthStatus.failed);
    expect(state.error, contains('API_URL'));
  });

  testWidgets('un error de arranque muestra la pantalla de error', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWith((ref) => _BrokenAuthRepository()),
        ],
        child: const MacsaTicketsApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('No fue posible iniciar la aplicacion'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
