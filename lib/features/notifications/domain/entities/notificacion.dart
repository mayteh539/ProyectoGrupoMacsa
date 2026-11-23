class Notificacion {
  const Notificacion({
    required this.idNotificacion,
    required this.idUsuario,
    required this.idTicket,
    this.codigoTicket,
    required this.tipo,
    required this.titulo,
    required this.mensaje,
    required this.leida,
    required this.fechaCreacion,
    this.fechaLectura,
  });

  final int idNotificacion;
  final int idUsuario;
  final int? idTicket;
  final String? codigoTicket;
  final String tipo;
  final String titulo;
  final String mensaje;
  final bool leida;
  final String fechaCreacion;
  final String? fechaLectura;

  bool get esTicketCreado => tipo == 'TICKET_CREADO';

  bool get esCambioDeEstado => tipo == 'ESTADO_ACTUALIZADO';

  String get tipoLabel {
    if (esTicketCreado) return 'Nuevo reporte';
    if (esCambioDeEstado) return 'Cambio de estado';
    return 'Aviso';
  }
}
