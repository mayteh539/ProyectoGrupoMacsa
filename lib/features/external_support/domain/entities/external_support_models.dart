import 'dart:convert';

enum ExternalProviderStatus {
  activo('Activo'),
  inactivo('Inactivo');

  const ExternalProviderStatus(this.label);
  final String label;

  static ExternalProviderStatus fromName(String? value) {
    for (final item in values) {
      if (item.name == value || item.label == value) return item;
    }
    return ExternalProviderStatus.activo;
  }
}

enum ExternalEscalationStatus {
  escalado('Escalado'),
  enRevisionExterna('En revisión externa'),
  respondido('Respondido'),
  cerrado('Cerrado');

  const ExternalEscalationStatus(this.label);
  final String label;

  static ExternalEscalationStatus fromName(String? value) {
    for (final item in values) {
      if (item.name == value || item.label == value) return item;
    }
    return ExternalEscalationStatus.escalado;
  }
}

/// Formatea el horario de soporte para mostrarlo legible (Honduras UTC-6).
/// Acepta texto libre, horas 24h (17:00) o números legacy (5.00 / 5:00).
String formatHorarioSoporteExterno(String? raw) {
  final v = (raw ?? '').trim();
  if (v.isEmpty) return '—';
  final lower = v.toLowerCase();
  final hasUtc = lower.contains('utc');
  final hasMeridiem =
      lower.contains('a. m') || lower.contains('p. m') || lower.contains('am') || lower.contains('pm');

  String fmtHm(int h, int m) {
    final hour24 = h.clamp(0, 23);
    final min = m.clamp(0, 59);
    // Heurística de negocio: 1:00-6:59 se interpretan como p. m. (cierre típico)
    // cuando vienen como número aislado sin am/pm explícito.
    final adjusted =
        (hour24 >= 1 && hour24 <= 6 && !hasMeridiem) ? hour24 + 12 : hour24;
    final hour12 = adjusted % 12 == 0 ? 12 : adjusted % 12;
    final mer = adjusted < 12 ? 'a. m.' : 'p. m.';
    return '${hour12.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')} $mer';
  }

  final single = RegExp(r'^(\d{1,2})(?:[:\.](\d{2}))?$');
  final range = RegExp(
    r'^(\d{1,2})(?:[:\.](\d{2}))?\s*(?:a\.?\s*m\.?|p\.?\s*m\.?)?\s*[-–]\s*(\d{1,2})(?:[:\.](\d{2}))?\s*(?:a\.?\s*m\.?|p\.?\s*m\.?)?$',
    caseSensitive: false,
  );

  final r = range.firstMatch(v);
  if (r != null && !hasMeridiem) {
    final h1 = int.parse(r.group(1)!);
    final m1 = int.tryParse(r.group(2) ?? '0') ?? 0;
    final h2 = int.parse(r.group(3)!);
    final m2 = int.tryParse(r.group(4) ?? '0') ?? 0;
    final formatted = '${fmtHm(h1, m1)} - ${fmtHm(h2, m2)}';
    return hasUtc ? formatted : '$formatted (UTC-6)';
  }

  final s = single.firstMatch(v);
  if (s != null) {
    final h = int.parse(s.group(1)!);
    final m = int.tryParse(s.group(2) ?? '0') ?? 0;
    final formatted = fmtHm(h, m);
    return hasUtc ? formatted : '$formatted (UTC-6)';
  }

  // Texto libre (ya legible, p. ej. "Lun-Vie 8:00 a. m. - 5:00 p. m."): asegurar UTC-6.
  if (hasUtc) return v;
  return '$v (UTC-6)';
}

class ExternalProviderSystem {
  const ExternalProviderSystem({
    required this.id,
    required this.nombreSistema,
    required this.proveedor,
    this.contacto = '',
    this.telefono = '',
    this.correo = '',
    this.horarioUtc6 = '',
    required this.fechaRegistro,
    this.estado = ExternalProviderStatus.activo,
    this.fechaBajaIso,
    this.motivoBaja = '',
  });

  final String id;
  final String nombreSistema;
  final String proveedor;
  final String contacto;
  final String telefono;
  final String correo;
  final String horarioUtc6;
  final String fechaRegistro;
  final ExternalProviderStatus estado;
  final String? fechaBajaIso;
  final String motivoBaja;

  bool get activo => estado == ExternalProviderStatus.activo;

  ExternalProviderSystem copyWith({
    String? nombreSistema,
    String? proveedor,
    String? contacto,
    String? telefono,
    String? correo,
    String? horarioUtc6,
    ExternalProviderStatus? estado,
    String? fechaBajaIso,
    String? motivoBaja,
    bool clearFechaBaja = false,
  }) {
    return ExternalProviderSystem(
      id: id,
      nombreSistema: nombreSistema ?? this.nombreSistema,
      proveedor: proveedor ?? this.proveedor,
      contacto: contacto ?? this.contacto,
      telefono: telefono ?? this.telefono,
      correo: correo ?? this.correo,
      horarioUtc6: horarioUtc6 ?? this.horarioUtc6,
      fechaRegistro: fechaRegistro,
      estado: estado ?? this.estado,
      fechaBajaIso:
          clearFechaBaja ? null : (fechaBajaIso ?? this.fechaBajaIso),
      motivoBaja: motivoBaja ?? this.motivoBaja,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombreSistema': nombreSistema,
        'proveedor': proveedor,
        'contacto': contacto,
        'telefono': telefono,
        'correo': correo,
        'horarioUtc6': horarioUtc6,
        'fechaRegistro': fechaRegistro,
        'estado': estado.name,
        'fechaBajaIso': fechaBajaIso,
        'motivoBaja': motivoBaja,
      };

  factory ExternalProviderSystem.fromJson(Map<String, dynamic> json) {
    final estadoRemoto = json['estado']?.toString();
    final activoRemoto = json['activo'];
    return ExternalProviderSystem(
      id: json['id']?.toString() ?? '',
      nombreSistema: json['nombreSistema']?.toString() ?? '',
      proveedor: json['proveedor']?.toString() ?? '',
      contacto: json['contacto']?.toString() ?? '',
      telefono: json['telefono']?.toString() ?? '',
      correo: json['correo']?.toString() ?? '',
      horarioUtc6: json['horarioUtc6']?.toString() ?? '',
      fechaRegistro: json['fechaRegistro']?.toString() ?? '',
      estado: estadoRemoto != null
          ? ExternalProviderStatus.fromName(estadoRemoto)
          : (activoRemoto == false
              ? ExternalProviderStatus.inactivo
              : ExternalProviderStatus.activo),
      fechaBajaIso: json['fechaBajaIso']?.toString(),
      motivoBaja: json['motivoBaja']?.toString() ?? '',
    );
  }
}

class EscalationNote {
  const EscalationNote({
    required this.id,
    required this.texto,
    required this.fechaHoraIso,
    required this.autor,
  });

  final String id;
  final String texto;
  final String fechaHoraIso;
  final String autor;

  Map<String, dynamic> toJson() => {
        'id': id,
        'texto': texto,
        'fechaHoraIso': fechaHoraIso,
        'autor': autor,
      };

  factory EscalationNote.fromJson(Map<String, dynamic> json) {
    return EscalationNote(
      id: json['id']?.toString() ?? '',
      texto: json['texto']?.toString() ?? '',
      fechaHoraIso: json['fechaHoraIso']?.toString() ?? '',
      autor: json['autor']?.toString() ?? '',
    );
  }
}

class ExternalEscalation {
  const ExternalEscalation({
    required this.id,
    required this.idTicket,
    required this.folioTicket,
    required this.idProveedorSistema,
    required this.nombreSistema,
    required this.proveedor,
    required this.folioExterno,
    required this.estado,
    required this.fechaEscalacionIso,
    this.fechaRetornoIso,
    this.notas = const [],
    required this.fechaCreacionIso,
    required this.fechaActualizacionIso,
  });

  final String id;
  final int idTicket;
  final String folioTicket;
  final String idProveedorSistema;
  final String nombreSistema;
  final String proveedor;
  final String folioExterno;
  final ExternalEscalationStatus estado;
  final String fechaEscalacionIso;
  final String? fechaRetornoIso;
  final List<EscalationNote> notas;
  final String fechaCreacionIso;
  final String fechaActualizacionIso;

  bool get cerrada => estado == ExternalEscalationStatus.cerrado;

  double? get minutosExternos {
    final inicio = DateTime.tryParse(fechaEscalacionIso);
    final retorno = fechaRetornoIso;
    if (inicio == null || retorno == null) return null;
    final fin = DateTime.tryParse(retorno);
    if (fin == null) return null;
    final diff = fin.difference(inicio).inMinutes;
    return (diff < 0 ? 0 : diff).toDouble();
  }

  ExternalEscalation copyWith({
    String? folioExterno,
    ExternalEscalationStatus? estado,
    String? fechaEscalacionIso,
    String? fechaRetornoIso,
    bool clearFechaRetorno = false,
    List<EscalationNote>? notas,
    String? fechaActualizacionIso,
    String? nombreSistema,
    String? proveedor,
    String? idProveedorSistema,
    String? folioTicket,
    int? idTicket,
  }) {
    return ExternalEscalation(
      id: id,
      idTicket: idTicket ?? this.idTicket,
      folioTicket: folioTicket ?? this.folioTicket,
      idProveedorSistema: idProveedorSistema ?? this.idProveedorSistema,
      nombreSistema: nombreSistema ?? this.nombreSistema,
      proveedor: proveedor ?? this.proveedor,
      folioExterno: folioExterno ?? this.folioExterno,
      estado: estado ?? this.estado,
      fechaEscalacionIso: fechaEscalacionIso ?? this.fechaEscalacionIso,
      fechaRetornoIso:
          clearFechaRetorno ? null : (fechaRetornoIso ?? this.fechaRetornoIso),
      notas: notas ?? this.notas,
      fechaCreacionIso: fechaCreacionIso,
      fechaActualizacionIso: fechaActualizacionIso ?? this.fechaActualizacionIso,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'idTicket': idTicket,
        'folioTicket': folioTicket,
        'idProveedorSistema': idProveedorSistema,
        'nombreSistema': nombreSistema,
        'proveedor': proveedor,
        'folioExterno': folioExterno,
        'estado': estado.name,
        'fechaEscalacionIso': fechaEscalacionIso,
        'fechaRetornoIso': fechaRetornoIso,
        'notas': notas.map((n) => n.toJson()).toList(),
        'fechaCreacionIso': fechaCreacionIso,
        'fechaActualizacionIso': fechaActualizacionIso,
      };

  factory ExternalEscalation.fromJson(Map<String, dynamic> json) {
    final notasRaw = json['notas'];
    return ExternalEscalation(
      id: json['id']?.toString() ?? '',
      idTicket: (json['idTicket'] as num?)?.toInt() ?? 0,
      folioTicket: json['folioTicket']?.toString() ?? '',
      idProveedorSistema: json['idProveedorSistema']?.toString() ?? '',
      nombreSistema: json['nombreSistema']?.toString() ?? '',
      proveedor: json['proveedor']?.toString() ?? '',
      folioExterno: json['folioExterno']?.toString() ?? '',
      estado: ExternalEscalationStatus.fromName(json['estado']?.toString()),
      fechaEscalacionIso: json['fechaEscalacionIso']?.toString() ?? '',
      fechaRetornoIso: json['fechaRetornoIso']?.toString(),
      notas: notasRaw is List
          ? notasRaw
              .whereType<Map>()
              .map((n) => EscalationNote.fromJson(Map<String, dynamic>.from(n)))
              .toList()
          : const [],
      fechaCreacionIso: json['fechaCreacionIso']?.toString() ?? '',
      fechaActualizacionIso: json['fechaActualizacionIso']?.toString() ?? '',
    );
  }
}

class ExternalSupportStoreData {
  const ExternalSupportStoreData({
    this.providers = const [],
    this.escalations = const [],
  });

  final List<ExternalProviderSystem> providers;
  final List<ExternalEscalation> escalations;

  ExternalSupportStoreData copyWith({
    List<ExternalProviderSystem>? providers,
    List<ExternalEscalation>? escalations,
  }) {
    return ExternalSupportStoreData(
      providers: providers ?? this.providers,
      escalations: escalations ?? this.escalations,
    );
  }

  Map<String, dynamic> toJson() => {
        'providers': providers.map((p) => p.toJson()).toList(),
        'escalations': escalations.map((e) => e.toJson()).toList(),
      };

  factory ExternalSupportStoreData.fromJson(Map<String, dynamic> json) {
    return ExternalSupportStoreData(
      providers: _items(json['providers'])
          .map((p) => ExternalProviderSystem.fromJson(p))
          .toList(),
      escalations: _items(json['escalations'])
          .map((e) => ExternalEscalation.fromJson(e))
          .toList(),
    );
  }

  static List<Map<String, dynamic>> _items(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  static Map<String, dynamic> _map(dynamic raw) {
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is String && raw.trim().isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    }
    return <String, dynamic>{};
  }

  /// Decodifica la respuesta de la API/SQL Server. Acepta el sobre `data` y
  /// tanto claves canonicales (`providers`, `escalations`) como alias en
  /// español, para no acoplar la app a un nombre concreto del backend.
  static ExternalSupportStoreData fromApiPayload(dynamic raw) {
    final root = _map(raw);
    final payload = _map(
      root['data'] ??
          root['soporteExterno'] ??
          root['soporte_externo'] ??
          root,
    );
    final providers = payload['providers'] ??
        payload['proveedores'] ??
        payload['proveedoresSistemas'] ??
        payload['sistemas'] ??
        const [];
    final escalations = payload['escalations'] ?? payload['escalaciones'] ?? const [];
    return ExternalSupportStoreData(
      providers: _items(providers)
          .map((p) => ExternalProviderSystem.fromJson(p))
          .toList(),
      escalations: _items(escalations)
          .map((e) => ExternalEscalation.fromJson(e))
          .toList(),
    );
  }

  static ExternalSupportStoreData decode(String raw) {
    if (raw.trim().isEmpty) return const ExternalSupportStoreData();
    return ExternalSupportStoreData.fromJson(
      Map<String, dynamic>.from(jsonDecode(raw) as Map),
    );
  }

  String encode() => jsonEncode(toJson());
}

class ExternalSupportAuditEntry {
  const ExternalSupportAuditEntry({
    required this.id,
    required this.accion,
    required this.entidad,
    required this.detalle,
    required this.motivo,
    required this.actor,
    required this.fechaIso,
  });

  final String id;
  final String accion;
  final String entidad;
  final String detalle;
  final String motivo;
  final String actor;
  final String fechaIso;

  Map<String, dynamic> toJson() => {
        'id': id,
        'accion': accion,
        'entidad': entidad,
        'detalle': detalle,
        'motivo': motivo,
        'actor': actor,
        'fechaIso': fechaIso,
      };

  factory ExternalSupportAuditEntry.fromJson(Map<String, dynamic> json) {
    return ExternalSupportAuditEntry(
      id: json['id']?.toString() ?? '',
      accion: json['accion']?.toString() ?? '',
      entidad: json['entidad']?.toString() ?? '',
      detalle: json['detalle']?.toString() ?? '',
      motivo: json['motivo']?.toString() ?? '',
      actor: json['actor']?.toString() ?? '',
      fechaIso: json['fechaIso']?.toString() ??
          json['fecha']?.toString() ??
          json['fechaEvento']?.toString() ??
          '',
    );
  }

  /// Lista devuelta por la API/SQL Server o por el respaldo local.
  static List<ExternalSupportAuditEntry> decodeList(dynamic raw) {
    final decoded = raw is String && raw.trim().isNotEmpty
        ? jsonDecode(raw)
        : raw;
    Object? items = decoded;
    if (decoded is Map) {
      final root = Map<String, dynamic>.from(decoded);
      items = root['data'] ?? root['items'] ?? root['bitacora'] ?? root['bitácora'];
    }
    if (items is! List) return const [];
    final entries = items
        .whereType<Map>()
        .map(
          (item) => ExternalSupportAuditEntry.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
    entries.sort((a, b) => b.fechaIso.compareTo(a.fechaIso));
    return entries;
  }
}
