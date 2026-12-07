/// Codigos de rol estables. El servidor sigue siendo la autoridad final:
/// aqui solo se centralizan los literales usados por la UI y las reglas locales.
abstract final class AppRoles {
  static const String admin = 'ADMIN_IT';
  static const String tecnico = 'TECNICO_IT';
  static const String solicitante = 'SOLICITANTE';

  static const List<String> values = [admin, tecnico, solicitante];

  static String label(String rol) {
    switch (rol) {
      case admin:
        return 'Administrador de IT';
      case tecnico:
        return 'Técnico de Soporte';
      case solicitante:
        return 'Usuario';
      default:
        return rol;
    }
  }
}
