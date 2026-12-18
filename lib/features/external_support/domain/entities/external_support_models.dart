import 'dart:convert';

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
  });

  final String id;
  final String nombreSistema;
  final String proveedor;
  final String contacto;
  final String telefono;
  final String correo;
  final String horarioUtc6;
  final String fechaRegistro;

  ExternalProviderSystem copyWith({
    String? nombreSistema,
    String? proveedor,
    String? contacto,
    String? telefono,
    String? correo,
    String? horarioUtc6,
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
      };

  factory ExternalProviderSystem.fromJson(Map<String, dynamic> json) {
    return ExternalProviderSystem(
      id: json['id']?.toString() ?? '',
      nombreSistema: json['nombreSistema']?.toString() ?? '',
      proveedor: json['proveedor']?.toString() ?? '',
      contacto: json['contacto']?.toString() ?? '',
      telefono: json['telefono']?.toString() ?? '',
      correo: json['correo']?.toString() ?? '',
      horarioUtc6: json['horarioUtc6']?.toString() ?? '',
      fechaRegistro: json['fechaRegistro']?.toString() ?? '',
    );
  }
}

class EscalationNote {
  const EscalationNote({
    required this.id,
    required this.texto,
    required this.fechaHora,
    required this.autor,
  });

  final String id;
  final String texto;
  final String fechaHora; // ISO/Honduras display-ready stored as ISO UTC-ish local label? we'll store ISO
  final String autor;

  Map<String, dynamic> toJson() => {
        'id': id,
        'texto': texto,
        'fechaHora': fechaHora,
        'autor': autor,
      };

  factory EscalationNote.fromJson(Map<String, dynamic> json) {
    return EscalationNote(
      id: json['id']?.toString() ?? '',
      texto: json['texto']?.toString() ?? '',
      fechaHora: json['fechaHora']?.toString() ?? '',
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
    required this.fechaEscalacion,
    this.fechaRetorno,
    this.notas = const [],
    required this.fechaCreacion,
    required this.fechaActualizacion,
  });

  final String id;
  final int idTicket;
  final String folioTicket;
  final String idProveedorSistema;
  final String nombreSistema;
  final String proveedor;
  final String folioExterno;
  final ExternalEscalationStatus estado;
  final String fechaEscalacion;
  final String? fechaRetorno;
  final List<EscalationNote> notas;
  final String fechaCreacion;
  final String fechaActualizacion;

  bool get cerrada => estado == ExternalEscalationStatus.cerrado;

  ExternalEscalation copyWith({
    String? folioExterno,
    ExternalEscalationStatus? estado,
    String? fechaEscalacion,
    String? fechaRetorno,
    bool clearFechaRetorno = false,
    List<EscalationNote>? notas,
    String? fechaActualizacion,
    String? nombreSistema,
    String? proveedor,
    String? idProveedorSistema,
  }) {
    return ExternalEscalation(
      id: id,
      idTicket: idTicket,
      folioTicket: folioTicket,
      idProveedorSistema: idProveedorSistema ?? this.idProveedorSistema,
      nombreSistema: nombreSistema ?? this.nombreSistema,
      proveedor: proveedor ?? this.proveedor,
      folioExterno: folioExterno ?? this.folioExterno,
      estado: estado ?? this.estado,
      fechaEscalacion: fechaEscalacion ?? this.fechaEscalacion,
      fechaRetorno: clearFechaRetorno ? null : (fechaRetorno ?? this.fechaRetorno),
      notas: notas ?? this.notas,
      fechaCreacion: fechaCreacion,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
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
        'fechaEscalacion': fechaEscalacion,
        'fechaRetorno': fechaRetorno,
        'notas': notas.map((n) => n.toJson()).toList(),
        'fechaCreacion': fechaCreacion,
        'fechaActualizacion': fechaActualizacion,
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
      fechaEscalacion: json['fechaEscalacion']?.toString() ?? '',
      fechaRetorno: json['fechaRetorno']?.toString(),
      notas: notasRaw is List
          ? notasRaw
              .whereType<Map>()
              .map((n) => EscalationNote.fromJson(Map<String, dynamic>.from(n)))
              .toList()
          : const [],
      fechaCreacion: json['fechaCreacion']?.toString() ?? '',
      fechaActualizacion: json['fechaActualizacion']?.toString() ?? '',
    );
  }
}

class ExternalSupportStore {
  const ExternalSupportStore({
    this.providers = const [],
    this.escalations = const [],
  });

  final List<ExternalProviderSystem> providers;
  final List<ExternalEscalation> escalations;

  Map<String, dynamic> toJson() => {
        'providers': providers.map((p) => p.toJson()).toList(),
        'escalations': escalations.map((e) => e.toJson()).toList(),
      };

  factory ExternalSupportStore.fromJson(Map<String, dynamic> json) {
    final providersRaw = json['providers'];
    final escalationsRaw = json['escalations'];
    return ExternalSupportStore(
      providers: providersRaw is List
          ? providersRaw
              .whereType<Map>()
              .map((p) => ExternalProviderSystem.fromJson(Map<String, dynamic>.from(p)))
              .toList()
          : const [],
      escalations: escalationsRaw is List
          ? escalationsRaw
              .whereType<Map>()
              .map((e) => ExternalEscalation.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
    );
  }

  static ExternalSupportStore decode(String raw) {
    if (raw.trim().isEmpty) return const ExternalSupportStore();
    return ExternalSupportStore.fromJson(
      Map<String, dynamic>.from(jsonDecode(raw) as Map),
    );
  }

  String encode() => jsonEncode(toJson());
}
