import '../../../auth/domain/entities/usuario.dart';
import '../entities/rol_usuario.dart';

abstract class UsersRepository {
  Future<List<Usuario>> list({String? search});

  Future<List<RolUsuario>> roles();

  Future<Usuario> create(Map<String, dynamic> payload);

  Future<Usuario> update(int id, Map<String, dynamic> payload);
}
