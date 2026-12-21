import 'dart:convert';

import '../../../../core/constants/roles.dart';

/// Evento del historial global de acciones y eliminaciones.
class AuditoriaEvento {
  const AuditoriaEvento({
    required this.idAuditoria,
    required this.entidad,
    required this.registroId,
    required this.accion,
    required this.nombreActor,
    required this.rolActor,
    required this.rolActorLabel,
    required this.resumenDatos,
    required this.fechaEvento,
    this.idUsuarioActor,
    this.referenciaLabel,
  });

  final int idAuditoria;
  final String entidad;
  final int registroId;
  final String accion;
  final int? idUsuarioActor;
  final String? nombreActor;
  final String? rolActor;
  final String rolActorLabel;
  final String resumenDatos;
  final String fechaEvento;

  /// Etiqueta legible para eventos que no apuntan a un registro numérico del
  /// backend (por ejemplo, altas y cierres de soporte externo en local).
  final String? referenciaLabel;

  bool get esEliminacion => accion == 'ELIMINAR';

  bool get esExportacion =>
      esExportacionEmpleados ||
      accion == 'EXPORTAR_REPORTES_PDF' ||
      accion == 'EXPORTAR_REPORTES_XLSX';

  bool get esExportacionEmpleados =>
      accion == 'EXPORTAR_EMPLEADOS_PDF' || accion == 'EXPORTAR_EMPLEADOS_XLSX';

  bool get esExportacionReportes =>
      accion == 'EXPORTAR_REPORTES_PDF' || accion == 'EXPORTAR_REPORTES_XLSX';

  /// Las exportaciones son de un listado, no de un registro concreto.
  String get referencia {
    final etiqueta = referenciaLabel?.trim() ?? '';
    if (etiqueta.isNotEmpty) return etiqueta;
    if (esExportacionEmpleados) return 'Listado de empleados';
    if (esExportacionReportes) return 'Informe de tickets';
    return 'Registro #$registroId';
  }

  String get actor =>
      nombreActor?.trim().isNotEmpty == true ? nombreActor! : 'Sin actor';

  String get rolMostrado {
    final label = rolActorLabel.trim();
    if (label.isNotEmpty) return label;
    return rolLabel(rolActor);
  }

  static String rolLabel(String? rol) {
    return switch (rol) {
      AppRoles.admin => 'Administrador',
      AppRoles.tecnico => 'Técnico',
      AppRoles.solicitante => 'Usuario',
      AppRoles.auditor => 'Auditor',
      _ => rol ?? 'Sin rol',
    };
  }

  static String accionLabel(String accion) {
    return switch (accion) {
      'ELIMINAR' => 'Eliminación',
      'BAJA' => 'Baja',
      'CREAR' => 'Alta',
      'ACTUALIZAR' => 'Edición',
      'CERRAR' => 'Cierre',
      'ASIGNAR' => 'Asignación',
      'CAMBIAR_ESTADO' => 'Cambio de estado',
      'CAMBIAR_ROL' => 'Cambio de rol',
      'AGREGAR_NOTA' => 'Nota',
      'AGREGAR_ADJUNTO' => 'Evidencia',
      'RESPONDER_ENCUESTA' => 'Encuesta',
      'INICIAR_SESION' => 'Inicio de sesión',
      'CERRAR_SESION' => 'Cierre de sesión',
      'CAMBIAR_CONTRASENA' => 'Cambio de contraseña',
      'ACTUALIZAR_PERFIL' => 'Actualización de perfil',
      'EXPORTAR_EMPLEADOS_PDF' => 'Exportación PDF',
      'EXPORTAR_EMPLEADOS_XLSX' => 'Exportación Excel',
      'EXPORTAR_REPORTES_PDF' => 'Informe PDF',
      'EXPORTAR_REPORTES_XLSX' => 'Informe Excel',
      _ => accion,
    };
  }

  static const Map<String, String> _etiquetas = {
    'id_ticket': 'Ticket',
    'folio': 'Folio',
    'codigo_ticket': 'Folio',
    'asunto': 'Asunto',
    'descripcion_problema': 'Descripción',
    'prioridad': 'Prioridad',
    'estado': 'Estado',
    'estado_anterior': 'Estado anterior',
    'estado_nuevo': 'Estado nuevo',
    'nombre': 'Nombre',
    'nombre_completo': 'Nombre',
    'nombre_equipo': 'Equipo',
    'codigo_activo': 'Código de activo',
    'puesto': 'Puesto',
    'area_centro_costo': 'Centro de costo',
    'correo': 'Correo',
    'telefono': 'Teléfono',
    'usuario': 'Usuario',
    'rol': 'Rol',
    'tecnico': 'Técnico',
    'solicitante': 'Solicitante',
    'motivo': 'Motivo',
    'observacion': 'Observación',
    'nombre_archivo': 'Archivo',
    'nivel_satisfaccion': 'Satisfacción',
    'detalle': 'Detalle',
    'formato': 'Formato',
    'registros_descargados': 'Registros descargados',
    'busqueda': 'Búsqueda',
    'tipo': 'Tipo',
    'total': 'Total',
  };

  /// Convierte el snapshot JSON en pares etiqueta/valor legibles para la tabla.
  List<MapEntry<String, String>> get datosPrincipales => _datos(limite: 8);

  /// Version extendida para el inspector de registro, que puede mostrar mas
  /// campos del snapshot sin perder la prioridad de los datos de negocio.
  List<MapEntry<String, String>> get datosCompletos => _datos(limite: 24);

  List<MapEntry<String, String>> _datos({required int limite}) {
    final texto = resumenDatos.trim();
    if (texto.isEmpty) return const [];
    Object? decoded;
    try {
      decoded = jsonDecode(texto);
    } catch (_) {
      return [MapEntry('Detalle', texto)];
    }

    final pares = <MapEntry<String, String>>[];
    _flatten(decoded, '', pares);

    // Prioriza los campos de negocio sobre metadatos tecnicos.
    pares.sort((a, b) {
      final ai = _etiquetas.containsKey(_claveDe(a.key)) ? 0 : 1;
      final bi = _etiquetas.containsKey(_claveDe(b.key)) ? 0 : 1;
      return ai.compareTo(bi);
    });

    final vistos = <String>{};
    final resultado = <MapEntry<String, String>>[];
    for (final par in pares) {
      final clave = _claveDe(par.key);
      if (clave == 'password_hash' ||
          clave == 'password' ||
          clave == 'contrasena') {
        continue;
      }
      final etiqueta = _etiquetas[clave] ?? _legible(clave);
      if (vistos.contains(etiqueta)) continue;
      vistos.add(etiqueta);
      resultado.add(MapEntry(etiqueta, par.value));
      if (resultado.length == limite) break;
    }
    return List.unmodifiable(resultado);
  }

  static String _claveDe(String ruta) => ruta.split('.').last;

  static String _legible(String clave) {
    final separado = clave.replaceAll('_', ' ').trim();
    if (separado.isEmpty) return 'Dato';
    return separado[0].toUpperCase() + separado.substring(1);
  }

  static void _flatten(
    Object? valor,
    String prefijo,
    List<MapEntry<String, String>> salida,
  ) {
    if (valor is Map) {
      valor.forEach((key, value) {
        final nombre = key.toString();
        if (value is Map || value is List) {
          _flatten(
            value,
            prefijo.isEmpty ? nombre : '$prefijo.$nombre',
            salida,
          );
        } else if (value != null) {
          final texto = value.toString().trim();
          if (texto.isNotEmpty) {
            salida.add(
              MapEntry(
                prefijo.isEmpty ? nombre : '$prefijo.$nombre',
                texto.length > 80 ? '${texto.substring(0, 80)}…' : texto,
              ),
            );
          }
        }
      });
      return;
    }
    if (valor is List) {
      for (var i = 0; i < valor.length && i < 8; i += 1) {
        _flatten(valor[i], prefijo.isEmpty ? '$i' : '$prefijo.$i', salida);
      }
    }
  }
}
