import '../../domain/entities/empleado.dart';

class EmpleadoModel extends Empleado {
  const EmpleadoModel({
    required super.idEmpleado,
    required super.nombre,
    required super.puesto,
    required super.areaCentroCosto,
    required super.esPersonalIt,
    required super.activo,
    super.correo,
    super.telefono,
    super.fechaCreacion,
    super.tieneUsuario,
    super.idUsuario,
  });

  factory EmpleadoModel.fromJson(Map<String, dynamic> json) {
    return EmpleadoModel(
      idEmpleado: _toInt(json['id_empleado']),
      nombre: json['nombre'] as String? ?? '',
      puesto: json['puesto'] as String? ?? '',
      areaCentroCosto: json['area_centro_costo'] as String? ?? '',
      esPersonalIt: _toBool(json['es_personal_it']),
      activo: _toBool(json['activo'], porDefecto: true),
      correo: json['correo'] as String?,
      telefono: json['telefono'] as String?,
      fechaCreacion: json['fecha_creacion'] as String?,
      tieneUsuario: _toBool(json['tiene_usuario']),
      idUsuario: json['id_usuario'] == null
          ? null
          : _toInt(json['id_usuario']),
    );
  }

  static int _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static bool _toBool(Object? value, {bool porDefecto = false}) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      if (value.toLowerCase() == 'true' || value == '1') return true;
      if (value.toLowerCase() == 'false' || value == '0') return false;
    }
    return porDefecto;
  }
}
