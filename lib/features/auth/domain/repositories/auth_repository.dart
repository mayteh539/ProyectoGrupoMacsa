import '../entities/acceso_reciente.dart';
import '../entities/usuario.dart';

abstract class AuthRepository {
  Future<AuthSession> login(String usuario, String password);
  Future<Usuario> me();
  Future<List<AccesoReciente>> loginHistory({int limit = 10});
  Future<Usuario> updateProfile(String nombreCompleto);
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
  Future<void> logout();
  Future<String?> readToken();
}
