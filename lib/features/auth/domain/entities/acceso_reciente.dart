/// Acceso registrado en la bitacora de auditoria (`INICIAR_SESION`).
class AccesoReciente {
  const AccesoReciente({
    required this.idAuditoria,
    required this.fechaEvento,
    this.rolActor,
  });

  final int idAuditoria;
  final String fechaEvento;
  final String? rolActor;
}
