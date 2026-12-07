import '../../domain/entities/acceso_reciente.dart';

class AccesoRecienteModel extends AccesoReciente {
  const AccesoRecienteModel({
    required super.idAuditoria,
    required super.fechaEvento,
    super.rolActor,
  });

  factory AccesoRecienteModel.fromJson(Map<String, dynamic> json) {
    return AccesoRecienteModel(
      idAuditoria: _toInt(json['id_auditoria']),
      fechaEvento: json['fecha_evento'] as String? ?? '',
      rolActor: json['rol_actor'] as String?,
    );
  }

  static int _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
