import '../../../../core/constants/roles.dart';

/// Persona del maestro de empleados.
///
/// Los tres campos solicitados son `nombre`, `puesto` y `areaCentroCosto`.
/// `esPersonalIt` es la distincion que habilita a la persona para ser
/// tecnico y, por lo tanto, para recibir tickets asignados.
class Empleado {
  const Empleado({
    required this.idEmpleado,
    required this.nombre,
    required this.puesto,
    required this.areaCentroCosto,
    required this.esPersonalIt,
    required this.activo,
    this.correo,
    this.telefono,
    this.fechaCreacion,
    this.tieneUsuario = false,
    this.idUsuario,
  });

  final int idEmpleado;
  final String nombre;
  final String puesto;
  final String areaCentroCosto;
  final bool esPersonalIt;
  final bool activo;
  final String? correo;
  final String? telefono;
  final String? fechaCreacion;
  final bool tieneUsuario;
  final int? idUsuario;

  String get tipoLabel => esPersonalIt ? 'Equipo de IT' : 'Empleado';

  String get estadoLabel => activo ? 'Activo' : 'Inactivo';

  /// Solo el personal de IT puede aparecer como tecnico asignable.
  bool get puedeRecibirTickets => esPersonalIt;
}

/// Regla de negocio compartida por la UI y las pruebas: los empleados que no
/// son de IT solo pueden tener el rol SOLICITANTE (quien reporta tickets).
bool rolPermitidoParaEmpleado({
  required bool esPersonalIt,
  required String rol,
}) {
  return esPersonalIt || rol == AppRoles.solicitante;
}
