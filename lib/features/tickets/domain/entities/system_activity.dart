class SystemActivityTicket {
  const SystemActivityTicket({
    required this.idTicket,
    this.codigoTicket,
    required this.asunto,
    required this.estado,
    required this.departamento,
    required this.fechaCreacion,
    required this.fechaActualizacion,
  });

  final int idTicket;
  final String? codigoTicket;
  final String asunto;
  final String estado;
  final String departamento;
  final String fechaCreacion;
  final String fechaActualizacion;

  String get folio => codigoTicket ?? '#$idTicket';
}

class SystemActivityAdmin {
  const SystemActivityAdmin({
    required this.ultimaActualizacion,
    required this.ultimoTicket,
    required this.total,
  });

  final String? ultimaActualizacion;
  final SystemActivityTicket? ultimoTicket;
  final int total;
}

class SystemActivity {
  const SystemActivity({
    required this.servidor,
    required this.ultimaActualizacion,
    required this.ultimoTicket,
    required this.administracion,
  });

  final String servidor;
  final String? ultimaActualizacion;
  final SystemActivityTicket? ultimoTicket;
  final SystemActivityAdmin administracion;
}
