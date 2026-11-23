import '../../domain/entities/system_activity.dart';

int _toInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

SystemActivityTicket? _ticketFromJson(Object? value) {
  if (value == null) return null;
  final json = Map<String, dynamic>.from(value as Map);
  return SystemActivityTicket(
    idTicket: _toInt(json['id_ticket']),
    codigoTicket: json['codigo_ticket']?.toString(),
    asunto: (json['asunto'] ?? '').toString(),
    estado: (json['estado'] ?? '').toString(),
    departamento: (json['nombre_departamento'] ?? '').toString(),
    fechaCreacion: (json['fecha_creacion'] ?? '').toString(),
    fechaActualizacion: (json['fecha_actualizacion'] ?? '').toString(),
  );
}

class SystemActivityModel extends SystemActivity {
  const SystemActivityModel._({
    required super.servidor,
    required super.ultimaActualizacion,
    required super.ultimoTicket,
    required super.administracion,
  });

  factory SystemActivityModel.fromJson(Map<String, dynamic> json) {
    final admin = Map<String, dynamic>.from(
      json['administracion'] as Map? ?? const {},
    );
    return SystemActivityModel._(
      servidor: (json['servidor'] ?? '').toString(),
      ultimaActualizacion: json['ultima_actualizacion']?.toString(),
      ultimoTicket: _ticketFromJson(json['ultimo_ticket']),
      administracion: SystemActivityAdmin(
        ultimaActualizacion: admin['ultima_actualizacion']?.toString(),
        ultimoTicket: _ticketFromJson(admin['ultimo_ticket']),
        total: _toInt(admin['total']),
      ),
    );
  }
}
