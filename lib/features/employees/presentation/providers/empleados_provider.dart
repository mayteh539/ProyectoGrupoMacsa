import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/empleados_remote_datasource.dart';
import '../../data/repositories/empleados_repository_impl.dart';
import '../../domain/entities/empleado.dart';
import '../../domain/repositories/empleados_repository.dart';

final empleadosRepositoryProvider = Provider<EmpleadosRepository>((ref) {
  return EmpleadosRepositoryImpl(
    EmpleadosRemoteDataSource(ref.watch(apiClientProvider)),
  );
});

final empleadosProvider =
    AsyncNotifierProvider<EmpleadosNotifier, List<Empleado>>(
      EmpleadosNotifier.new,
    );

class EmpleadosNotifier extends AsyncNotifier<List<Empleado>> {
  String _search = '';
  bool? _soloIt;
  bool? _activo;

  String get searchTerm => _search;
  bool? get soloIt => _soloIt;
  bool? get activo => _activo;

  @override
  Future<List<Empleado>> build() => _load();

  Future<List<Empleado>> _load() {
    return ref.read(empleadosRepositoryProvider).list(
          search: _search,
          soloIt: _soloIt,
          activo: _activo,
          limit: 100,
        );
  }

  Future<void> search(String value) async {
    _search = value;
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  Future<void> filter({bool? soloIt, bool? activo}) async {
    _soloIt = soloIt;
    _activo = activo;
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_load);
    ref.invalidate(empleadosTodosProvider);
  }

  Future<Empleado> create(Map<String, dynamic> payload) async {
    final empleado = await ref.read(empleadosRepositoryProvider).create(payload);
    state = await AsyncValue.guard(_load);
    ref.invalidate(empleadosTodosProvider);
    return empleado;
  }

  Future<Empleado> updateEmpleado(int id, Map<String, dynamic> payload) async {
    final empleado = await ref
        .read(empleadosRepositoryProvider)
        .update(id, payload);
    state = await AsyncValue.guard(_load);
    ref.invalidate(empleadosParaUsuarioProvider);
    ref.invalidate(empleadosTodosProvider);
    return empleado;
  }

  Future<void> deactivateEmpleado(int id) async {
    await ref.read(empleadosRepositoryProvider).deactivate(id);
    state = await AsyncValue.guard(_load);
    ref.invalidate(empleadosParaUsuarioProvider);
    ref.invalidate(empleadosTodosProvider);
  }
}

/// Empleados disponibles para el formulario de alta de usuarios.
final empleadosParaUsuarioProvider = FutureProvider<List<Empleado>>((ref) {
  return ref.watch(empleadosRepositoryProvider).listForUser();
});

/// Catalogo de empleados activos para asignar responsables de equipos.
final empleadosActivosProvider = FutureProvider<List<Empleado>>((ref) {
  return ref.watch(empleadosRepositoryProvider).list(activo: true, limit: 100);
});

/// Maestro completo (sin filtros) para las metricas y el subtitulo del encabezado.
final empleadosTodosProvider = FutureProvider<List<Empleado>>((ref) {
  return ref.watch(empleadosRepositoryProvider).list(limit: 100);
});
