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

  bool get esEliminacion => accion == 'ELIMINAR';

  String get actor => nombreActor?.trim().isNotEmpty == true ? nombreActor! : 'Sin actor';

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
      _ => rol ?? 'Sin rol',
    };
  }

  static String accionLabel(String accion) {
    return switch (accion) {
      'ELIMINAR' => 'Eliminación',
      'CREAR' => 'Alta',
      'ACTUALIZAR' => 'Edición',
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
  };

  /// Convierte el snapshot JSON en pares etiqueta/valor legibles para la tabla.
  List<MapEntry<String, String>> get datosPrincipales {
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
      if (clave == 'password_hash' || clave == 'password' || clave == 'contrasena') {
        continue;
      }
      final etiqueta = _etiquetas[clave] ?? _legible(clave);
      if (vistos.contains(etiqueta)) continue;
      vistos.add(etiqueta);
      resultado.add(MapEntry(etiqueta, par.value));
      if (resultado.length == 6) break;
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
          _flatten(value, prefijo.isEmpty ? nombre : '$prefijo.$nombre', salida);
        } else if (value != null) {
          final texto = value.toString().trim();
          if (texto.isNotEmpty) {
            salida.add(MapEntry(
              prefijo.isEmpty ? nombre : '$prefijo.$nombre',
              texto.length > 80 ? '${texto.substring(0, 80)}…' : texto,
            ));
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
