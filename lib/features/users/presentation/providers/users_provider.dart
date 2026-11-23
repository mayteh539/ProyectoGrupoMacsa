import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../auth/domain/entities/usuario.dart';
import '../../data/datasources/users_remote_datasource.dart';
import '../../data/repositories/users_repository_impl.dart';
import '../../domain/entities/rol_usuario.dart';
import '../../domain/repositories/users_repository.dart';

final usersRepositoryProvider = Provider<UsersRepository>((ref) {
  return UsersRepositoryImpl(
    UsersRemoteDataSource(ref.watch(apiClientProvider)),
  );
});

final adminUsersProvider = FutureProvider<List<Usuario>>((ref) {
  return ref.watch(usersRepositoryProvider).list();
});

final userRolesProvider = FutureProvider<List<RolUsuario>>((ref) {
  return ref.watch(usersRepositoryProvider).roles();
});
