import '../../domain/entities/notificacion.dart';

int _toInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

int? _toNullableInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

bool _toBool(Object? value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  return value?.toString().toLowerCase() == 'true';
}

class NotificacionModel extends Notificacion {
  const NotificacionModel._({
    required super.idNotificacion,
    required super.idUsuario,
    required super.idTicket,
    required super.codigoTicket,
    required super.tipo,
    required super.titulo,
    required super.mensaje,
    required super.leida,
    required super.fechaCreacion,
    required super.fechaLectura,
  });

  factory NotificacionModel.fromJson(Map<String, dynamic> json) {
    return NotificacionModel._(
      idNotificacion: _toInt(json['id_notificacion']),
      idUsuario: _toInt(json['id_usuario']),
      idTicket: _toNullableInt(json['id_ticket']),
      codigoTicket: json['codigo_ticket']?.toString(),
      tipo: (json['tipo'] ?? '').toString(),
      titulo: (json['titulo'] ?? '').toString(),
      mensaje: (json['mensaje'] ?? '').toString(),
      leida: _toBool(json['leida']),
      fechaCreacion: (json['fecha_creacion'] ?? '').toString(),
      fechaLectura: json['fecha_lectura']?.toString(),
    );
  }
}
