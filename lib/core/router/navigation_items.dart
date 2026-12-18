import 'package:flutter/material.dart';

import '../../features/auth/domain/entities/usuario.dart';

/// Destino de navegacion principal. [branch] coincide con el orden de las
/// ramas declaradas en `app_router.dart`.
typedef NavItem = ({
  int branch,
  IconData icon,
  IconData selected,
  String label,
});

/// Los destinos se derivan de permisos, nunca de una lista fija por rol.
/// Así, Auditoria y Empleados quedan fuera del alcance de tecnico y usuario.
List<NavItem> navItemsFor(Usuario? user) {
  final puedeVerReportes = user?.puedeVerReportes ?? false;
  final puedeVerEquipos = user?.puedeVerEquipos ?? false;
  final puedeGestionarEmpleados = user?.puedeGestionarEmpleados ?? false;
  final puedeVerAuditoria = user?.puedeVerAuditoria ?? false;
  final puedeGestionarSoporteExterno =
      (user?.isAdmin ?? false) || (user?.isTecnico ?? false);

  return <NavItem>[
    (
      branch: 0,
      icon: Icons.confirmation_number_outlined,
      selected: Icons.confirmation_number_rounded,
      label: 'Tickets',
    ),
    if (puedeVerReportes)
      (
        branch: 1,
        icon: Icons.dashboard_outlined,
        selected: Icons.dashboard_rounded,
        label: 'Dashboard',
      ),
    if (puedeVerReportes)
      (
        branch: 2,
        icon: Icons.bar_chart_outlined,
        selected: Icons.bar_chart_rounded,
        label: 'Reportes',
      ),
    if (puedeVerEquipos)
      (
        branch: 3,
        icon: Icons.devices_other_outlined,
        selected: Icons.devices_other_rounded,
        label: 'Equipos',
      ),
    if (puedeGestionarEmpleados)
      (
        branch: 4,
        icon: Icons.badge_outlined,
        selected: Icons.badge_rounded,
        label: 'Empleados',
      ),
    if (puedeVerAuditoria)
      (
        branch: 5,
        icon: Icons.history_toggle_off_outlined,
        selected: Icons.history_toggle_off_rounded,
        label: 'Auditoría',
      ),
    if (puedeGestionarSoporteExterno)
      (
        branch: 7,
        icon: Icons.support_agent_outlined,
        selected: Icons.support_agent_rounded,
        label: 'Soporte externo',
      ),
    (
      branch: 6,
      icon: Icons.person_outline_rounded,
      selected: Icons.person_rounded,
      label: 'Perfil',
    ),
  ];
}

/// Solo el administrador usa navegacion vertical; los demas conservan la
/// barra inferior horizontal.
bool usesVerticalNavigation(Usuario? user) => user?.isAdmin ?? false;

/// En la barra inferior de tecnico y usuario todas las pestañas muestran su
/// nombre, no solo la seleccionada.
NavigationDestinationLabelBehavior get bottomLabelBehavior =>
    NavigationDestinationLabelBehavior.alwaysShow;

/// Ancho minimo que necesita cada destino para mostrar su etiqueta sin
/// recortes (p. ej. "Dashboard", "Auditoria").
const double minBottomLabelWidth = 88;

/// Decide como mostrar las etiquetas de la barra inferior segun el espacio
/// real disponible. Con muchos destinos y poco ancho se ocultan por completo
/// para evitar textos cortados o "OVERFLOWED BY ... PIXELS".
NavigationDestinationLabelBehavior bottomLabelBehaviorFor({
  required int count,
  required double width,
}) {
  if (count <= 0 || width / count < minBottomLabelWidth) {
    return NavigationDestinationLabelBehavior.alwaysHide;
  }
  if (count > 5) {
    return NavigationDestinationLabelBehavior.onlyShowSelected;
  }
  return bottomLabelBehavior;
}
