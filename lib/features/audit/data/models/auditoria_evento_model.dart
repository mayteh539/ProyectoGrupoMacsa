import '../../domain/entities/auditoria_evento.dart';

class AuditoriaEventoModel extends AuditoriaEvento {
  const AuditoriaEventoModel({
    required super.idAuditoria,
    required super.entidad,
    required super.registroId,
    required super.accion,
    required super.nombreActor,
    required super.rolActor,
    required super.rolActorLabel,
    required super.resumenDatos,
    required super.fechaEvento,
    super.idUsuarioActor,
  });

  factory AuditoriaEventoModel.fromJson(Map<String, dynamic> json) {
    return AuditoriaEventoModel(
      idAuditoria: _toInt(json['id_auditoria']),
      entidad: json['entidad'] as String? ?? '',
      registroId: _toInt(json['registro_id']),
      accion: json['accion'] as String? ?? '',
      idUsuarioActor: json['id_usuario_actor'] == null
          ? null
          : _toInt(json['id_usuario_actor']),
      nombreActor: json['nombre_actor'] as String?,
      rolActor: json['rol_actor'] as String?,
      rolActorLabel: json['rol_actor_label'] as String? ?? '',
      resumenDatos: json['resumen_datos'] as String? ?? '',
      fechaEvento: json['fecha_evento'] as String? ?? '',
    );
  }

  static int _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
