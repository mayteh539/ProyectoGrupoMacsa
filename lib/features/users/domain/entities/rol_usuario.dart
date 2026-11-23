import '../../../../core/constants/roles.dart';

class RolUsuario {
  const RolUsuario({
    required this.idRol,
    required this.nombre,
    this.descripcion,
  });

  final int idRol;
  final String nombre;
  final String? descripcion;

  /// Etiqueta local de respaldo. Cuando el catalogo remoto esta disponible,
  /// la UI debe preferir `TicketCatalog.roles`.
  String get label => AppRoles.label(nombre);
}
