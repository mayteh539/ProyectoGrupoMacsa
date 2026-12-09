import '../../../../core/constants/roles.dart';
import '../../domain/entities/usuario.dart';

class UsuarioModel extends Usuario {
  const UsuarioModel({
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

  factory UsuarioModel.fromJson(Map<String, dynamic> json) {
    final permisos = json['permisos'] is Map
        ? Map<String, dynamic>.from(json['permisos'] as Map)
        : const <String, dynamic>{};
    return UsuarioModel(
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
      idEmpleado: _nullableInt(json['id_empleado']),
      empleadoNombre: json['empleado_nombre'] as String?,
      puesto: json['puesto'] as String?,
      areaCentroCosto: json['area_centro_costo'] as String?,
      esPersonalIt: _nullableBool(json['es_personal_it']),
      puedePausar: _nullableBool(permisos['puede_pausar']) ?? true,
      puedeReanudar: _nullableBool(permisos['puede_reanudar']) ?? true,
      puedeReasignar: _nullableBool(permisos['puede_reasignar']) ?? false,
      puedeResolver: _nullableBool(permisos['puede_resolver']) ?? true,
    );
  }

  static int _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static int? _nullableInt(Object? value) =>
      value == null ? null : _toInt(value);

  static bool? _nullableBool(Object? value) {
    if (value == null) return null;
    if (value is bool) return value;
    if (value is num) return value != 0;
    return null;
  }
}
