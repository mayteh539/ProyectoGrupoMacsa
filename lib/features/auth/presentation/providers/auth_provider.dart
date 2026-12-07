import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/acceso_reciente.dart';
import '../../domain/entities/usuario.dart';
import '../../domain/repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    AuthRemoteDataSource(ref.watch(apiClientProvider)),
    ref.watch(tokenStorageProvider),
  );
});

/// Historial de inicios de sesion del usuario autenticado.
final loginHistoryProvider = FutureProvider.autoDispose<List<AccesoReciente>>((
  ref,
) {
  return ref.watch(authRepositoryProvider).loginHistory();
});

enum AuthStatus {
  initial,
  checking,
  authenticated,
  unauthenticated,
  failed,
}

class AuthState {
  const AuthState({
    required this.status,
    this.user,
    this.token,
    this.error,
    this.isSubmitting = false,
  });

  final AuthStatus status;
  final Usuario? user;
  final String? token;
  final String? error;
  final bool isSubmitting;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && user != null;

  AuthState copyWith({
    AuthStatus? status,
    Usuario? user,
    String? token,
    String? error,
    bool? isSubmitting,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      token: token ?? this.token,
      error: clearError ? null : (error ?? this.error),
      isSubmitting: isSubmitting ?? this.isSubmitting,
    );
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    return const AuthState(status: AuthStatus.initial);
  }

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  Future<void> bootstrap() async {
    state = state.copyWith(status: AuthStatus.checking, clearError: true);

    try {
      final token = await _repository.readToken();
      if (token == null || token.isEmpty) {
        state = const AuthState(status: AuthStatus.unauthenticated);
        return;
      }

      try {
        final user = await _repository.me();
        state = AuthState(
          status: AuthStatus.authenticated,
          user: user,
          token: token,
        );
      } catch (_) {
        await _repository.logout();
        state = AuthState(
          status: AuthStatus.unauthenticated,
          error: 'No fue posible validar la sesion. Inicie sesion de nuevo.',
        );
      }
    } catch (error) {
      // AppConfig ya tiene respaldo automatico, por lo que la falta de
      // --dart-define=API_URL no llega hasta aqui. Este catch evita que
      // cualquier otro fallo deje la app en `checking` (splash infinito).
      state = AuthState(status: AuthStatus.failed, error: error.toString());
    }
  }

  Future<bool> login(String usuario, String password) async {
    state = const AuthState(
      status: AuthStatus.unauthenticated,
      isSubmitting: true,
    );

    try {
      final session = await _repository.login(usuario, password);
      state = AuthState(
        status: AuthStatus.authenticated,
        user: session.user,
        token: session.token,
      );
      return true;
    } on ApiException catch (error) {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        error: error.message,
      );
      return false;
    } catch (_) {
      state = const AuthState(
        status: AuthStatus.unauthenticated,
        error: 'No fue posible iniciar sesion. Intente de nuevo.',
      );
      return false;
    }
  }

  /// Actualiza el nombre completo en la sesion activa tras guardarlo en la API.
  Future<void> updateProfile(String nombreCompleto) async {
    final user = await _repository.updateProfile(nombreCompleto);
    state = state.copyWith(user: user, clearError: true);
  }

  Future<void> logout() async {
    await _repository.logout();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}
