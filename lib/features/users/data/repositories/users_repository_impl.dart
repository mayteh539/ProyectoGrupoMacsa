import '../../../auth/domain/entities/usuario.dart';
import '../../domain/entities/rol_usuario.dart';
import '../../domain/repositories/users_repository.dart';
import '../datasources/users_remote_datasource.dart';

class UsersRepositoryImpl implements UsersRepository {
  UsersRepositoryImpl(this._remote);

  final UsersRemoteDataSource _remote;

  @override
  Future<List<Usuario>> list({String? search}) => _remote.list(search: search);

  @override
  Future<List<RolUsuario>> roles() => _remote.roles();

  @override
  Future<Usuario> create(Map<String, dynamic> payload) =>
      _remote.create(payload);

  @override
  Future<Usuario> update(int id, Map<String, dynamic> payload) =>
      _remote.update(id, payload);
}
