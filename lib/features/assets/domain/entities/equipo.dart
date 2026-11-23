class Equipo {
  const Equipo({
    required this.idEquipo,
    required this.codigoActivo,
    required this.nombreEquipo,
    required this.categoria,
    required this.idDepartamento,
    required this.departamento,
    required this.estadoOperativo,
    required this.activo,
    this.marca,
    this.modelo,
    this.serie,
    this.fechaIngreso,
    this.idEmpleadoResponsable,
    this.empleadoResponsable,
    this.areaCentroCostoResponsable,
  });

  final int idEquipo;
  final String codigoActivo;
  final String nombreEquipo;
  final String categoria;
  final String? marca;
  final String? modelo;
  final String? serie;
  final int idDepartamento;
  final String departamento;
  final String estadoOperativo;
  final bool activo;
  final String? fechaIngreso;
  final int? idEmpleadoResponsable;
  final String? empleadoResponsable;
  final String? areaCentroCostoResponsable;

  String get descripcionTecnica {
    final partes = [
      marca,
      modelo,
    ].whereType<String>().where((p) => p.isNotEmpty);
    return partes.isEmpty ? categoria : partes.join(' ');
  }
}

class EquipoHistorial {
  const EquipoHistorial({
    required this.idTicket,
    required this.codigoTicket,
    required this.asunto,
    required this.estado,
    required this.fechaCreacion,
  });

  final int idTicket;
  final String codigoTicket;
  final String asunto;
  final String estado;
  final String fechaCreacion;
}

class Departamento {
  const Departamento({
    required this.idDepartamento,
    required this.nombreDepartamento,
    required this.activo,
    this.ubicacionPlanta,
    this.esAdministracion = false,
  });

  final int idDepartamento;
  final String nombreDepartamento;
  final String? ubicacionPlanta;
  final bool activo;
  final bool esAdministracion;
}
