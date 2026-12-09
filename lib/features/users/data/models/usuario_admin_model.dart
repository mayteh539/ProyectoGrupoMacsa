import '../../../../core/constants/roles.dart';
import '../../../auth/domain/entities/usuario.dart';

class UsuarioAdminModel extends Usuario {
  const UsuarioAdminModel({
    required super.idUsuario,
    required super.nombreCompleto,
    required super.usuario,
    required super.rol,
    required super.idRol,
    required super.idDepartamento,
    required super.departamento,
    required super.activo,
    super.correo,
    super.telefono,
    super.fechaCreacion,
    super.ultimoAcceso,
    super.idEmpleado,
    super.empleadoNombre,
    super.puesto,
    super.areaCentroCosto,
    super.esPersonalIt,
    super.puedePausar,
    super.puedeReanudar,
    super.puedeReasignar,
    super.puedeResolver,
  });

  factory UsuarioAdminModel.fromJson(Map<String, dynamic> json) {
    final permisos = json['permisos'] is Map
        ? Map<String, dynamic>.from(json['permisos'] as Map)
        : const <String, dynamic>{};
    return UsuarioAdminModel(
      idUsuario: _toInt(json['id_usuario']),
      nombreCompleto: json['nombre_completo'] as String? ?? '',
      usuario: json['usuario'] as String? ?? '',
      rol: json['rol'] as String? ?? AppRoles.solicitante,
      idRol: _toInt(json['id_rol']),
      idDepartamento: _toInt(json['id_departamento']),
      departamento: json['departamento'] as String? ?? '',
      activo: json['activo'] as bool? ?? true,
      correo: json['correo'] as String?,
      telefono: json['telefono'] as String?,
      fechaCreacion: json['fecha_creacion'] as String?,
      ultimoAcceso: json['ultimo_acceso'] as String?,
      idEmpleado: json['id_empleado'] == null
          ? null
          : _toInt(json['id_empleado']),
      empleadoNombre: json['empleado_nombre'] as String?,
      puesto: json['puesto'] as String?,
      areaCentroCosto: json['area_centro_costo'] as String?,
      esPersonalIt: json['es_personal_it'] == null
          ? null
          : _toBool(json['es_personal_it']),
      puedePausar: permisos['puede_pausar'] == null
          ? true
          : _toBool(permisos['puede_pausar']),
      puedeReanudar: permisos['puede_reanudar'] == null
          ? true
          : _toBool(permisos['puede_reanudar']),
      puedeReasignar: permisos['puede_reasignar'] == null
          ? false
          : _toBool(permisos['puede_reasignar']),
      puedeResolver: permisos['puede_resolver'] == null
          ? true
          : _toBool(permisos['puede_resolver']),
    );
  }

  static int _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static bool _toBool(Object? value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      if (value.toLowerCase() == 'true' || value == '1') return true;
      if (value.toLowerCase() == 'false' || value == '0') return false;
    }
    return false;
  }
}
