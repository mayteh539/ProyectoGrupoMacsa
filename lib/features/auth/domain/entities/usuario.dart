import '../../../../core/constants/roles.dart';

class Usuario {
  const Usuario({
    required this.idUsuario,
    required this.nombreCompleto,
    required this.usuario,
    required this.rol,
    required this.idRol,
    required this.idDepartamento,
    required this.departamento,
    required this.activo,
    this.correo,
    this.telefono,
    this.fechaCreacion,
    this.ultimoAcceso,
    this.idEmpleado,
    this.empleadoNombre,
    this.puesto,
    this.areaCentroCosto,
    this.esPersonalIt,
    this.puedePausar = true,
    this.puedeReanudar = true,
    this.puedeReasignar = false,
    this.puedeResolver = true,
  });

  final int idUsuario;
  final String nombreCompleto;
  final String usuario;
  final String rol;
  final int idRol;
  final int idDepartamento;
  final String departamento;
  final bool activo;
  final String? correo;
  final String? telefono;
  final String? fechaCreacion;
  final String? ultimoAcceso;

  /// Datos heredados del maestro de empleados (pueden faltar en cuentas legacy).
  final int? idEmpleado;
  final String? empleadoNombre;
  final String? puesto;
  final String? areaCentroCosto;
  final bool? esPersonalIt;

  /// Permisos operativos configurables por ADMIN_IT para los tecnicos.
  /// Los valores por defecto replican la regla historica del backend.
  final bool puedePausar;
  final bool puedeReanudar;
  final bool puedeReasignar;
  final bool puedeResolver;

  bool get isAdmin => rol == AppRoles.admin;
  bool get isTecnico => rol == AppRoles.tecnico;
  bool get isSolicitante => rol == AppRoles.solicitante;
  bool get isAuditor => rol == AppRoles.auditor;

  /// El auditor puede consultar y exportar, pero nunca modificar registros.
  bool get isSoloLectura => isAuditor;

  /// Dashboard y reportes: administrador y auditor (consulta).
  bool get puedeVerReportes => isAdmin || isAuditor;

  /// El inventario de equipos se muestra a tecnico y administrador.
  bool get puedeVerEquipos => isAdmin || isTecnico;

  /// Crear tickets: empleado y administrador (control total).
  bool get puedeCrearTicket => isAdmin || isSolicitante;

  bool get puedeAsignarTicket => isAdmin;
  bool get puedeGestionarEquipos => isAdmin;
  bool get puedeGestionarUsuarios => isAdmin;
  bool get puedeGestionarEmpleados => isAdmin;

  /// Operaciones de atencion: el administrador siempre puede; el tecnico
  /// depende de los permisos que le configure ADMIN_IT.
  bool get puedePausarTicket => isAdmin || puedePausar;
  bool get puedeReanudarTicket => isAdmin || puedeReanudar;
  bool get puedeReasignarTicket => isAdmin || puedeReasignar;
  bool get puedeResolverTicket => isAdmin || puedeResolver;

  /// Exportar reportes: administrador y auditor.
  bool get puedeExportarReportes => isAdmin || isAuditor;

  /// La auditoria global es de consulta para administrador y auditor.
  bool get puedeVerAuditoria => isAdmin || isAuditor;

  /// True solo cuando el backend confirmo que la cuenta viene de un empleado
  /// marcado como Equipo de IT. `null` significa "dato no disponible".
  bool? get esEquipoIT => esPersonalIt;

  String get rolLabel => AppRoles.label(rol);

  /// Estado legible para el perfil y otras pantallas del usuario.
  String get estadoLabel => activo ? 'Activo' : 'Inactivo';

  /// Área o centro de costo del maestro de empleados, cuando está disponible.
  String? get areaLabel {
    final area = areaCentroCosto?.trim();
    return area == null || area.isEmpty ? null : area;
  }

  /// Puesto del maestro de empleados, cuando está disponible.
  String? get puestoLabel {
    final valor = puesto?.trim();
    return valor == null || valor.isEmpty ? null : valor;
  }
}

class AuthSession {
  const AuthSession({required this.token, required this.user});

  final String token;
  final Usuario user;
}
