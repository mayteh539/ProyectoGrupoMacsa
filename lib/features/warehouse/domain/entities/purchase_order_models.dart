import 'dart:convert';

class WarehouseMaterial {
  const WarehouseMaterial({
    required this.id,
    required this.codigo,
    required this.nombre,
    required this.categoria,
    required this.unidad,
    required this.stockBodega,
  });

  final String id;
  final String codigo;
  final String nombre;
  final String categoria;
  final String unidad;
  final int stockBodega;

  WarehouseMaterial copyWith({
    String? codigo,
    String? nombre,
    String? categoria,
    String? unidad,
    int? stockBodega,
  }) {
    return WarehouseMaterial(
      id: id,
      codigo: codigo ?? this.codigo,
      nombre: nombre ?? this.nombre,
      categoria: categoria ?? this.categoria,
      unidad: unidad ?? this.unidad,
      stockBodega: stockBodega ?? this.stockBodega,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'codigo': codigo,
        'nombre': nombre,
        'categoria': categoria,
        'unidad': unidad,
        'stockBodega': stockBodega,
      };

  factory WarehouseMaterial.fromJson(Map<String, dynamic> json) {
    return WarehouseMaterial(
      id: json['id']?.toString() ?? '',
      codigo: json['codigo']?.toString() ?? '',
      nombre: json['nombre']?.toString() ?? '',
      categoria: json['categoria']?.toString() ?? '',
      unidad: json['unidad']?.toString() ?? 'Unidad',
      stockBodega: _asInt(json['stockBodega']),
    );
  }
}

class PurchaseOrderItem {
  const PurchaseOrderItem({
    required this.id,
    required this.codigo,
    required this.material,
    required this.categoria,
    required this.unidad,
    required this.stockBodega,
    required this.cantidadSolicitada,
    required this.prioridad,
    required this.motivoObservaciones,
    required this.estado,
  });

  final String id;
  final String codigo;
  final String material;
  final String categoria;
  final String unidad;
  final int stockBodega;
  final int cantidadSolicitada;
  final String prioridad;
  final String motivoObservaciones;
  final String estado;

  PurchaseOrderItem copyWith({
    String? codigo,
    String? material,
    String? categoria,
    String? unidad,
    int? stockBodega,
    int? cantidadSolicitada,
    String? prioridad,
    String? motivoObservaciones,
    String? estado,
  }) {
    return PurchaseOrderItem(
      id: id,
      codigo: codigo ?? this.codigo,
      material: material ?? this.material,
      categoria: categoria ?? this.categoria,
      unidad: unidad ?? this.unidad,
      stockBodega: stockBodega ?? this.stockBodega,
      cantidadSolicitada: cantidadSolicitada ?? this.cantidadSolicitada,
      prioridad: prioridad ?? this.prioridad,
      motivoObservaciones: motivoObservaciones ?? this.motivoObservaciones,
      estado: estado ?? this.estado,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'codigo': codigo,
        'material': material,
        'categoria': categoria,
        'unidad': unidad,
        'stockBodega': stockBodega,
        'cantidadSolicitada': cantidadSolicitada,
        'prioridad': prioridad,
        'motivoObservaciones': motivoObservaciones,
        'estado': estado,
      };

  factory PurchaseOrderItem.fromJson(Map<String, dynamic> json) {
    return PurchaseOrderItem(
      id: json['id']?.toString() ?? '',
      codigo: json['codigo']?.toString() ?? '',
      material: json['material']?.toString() ?? '',
      categoria: json['categoria']?.toString() ?? '',
      unidad: json['unidad']?.toString() ?? 'Unidad',
      stockBodega: _asInt(json['stockBodega']),
      cantidadSolicitada: _asInt(json['cantidadSolicitada']),
      prioridad: json['prioridad']?.toString() ?? 'Media',
      motivoObservaciones: json['motivoObservaciones']?.toString() ?? '',
      estado: json['estado']?.toString() ?? 'Pendiente',
    );
  }
}

class PurchaseOrderRequest {
  const PurchaseOrderRequest({
    required this.id,
    required this.folioSolicitud,
    required this.idTicket,
    required this.folioTicket,
    required this.solicitante,
    required this.departamento,
    required this.equipoAfectado,
    required this.fechaCreacionIso,
    required this.fechaActualizacionIso,
    required this.estado,
    this.observacionesGenerales = '',
    this.items = const [],
  });

  final String id;
  final String folioSolicitud;
  final int idTicket;
  final String folioTicket;
  final String solicitante;
  final String departamento;
  final String equipoAfectado;
  final String fechaCreacionIso;
  final String fechaActualizacionIso;
  final String estado;
  final String observacionesGenerales;
  final List<PurchaseOrderItem> items;

  int get totalArticulos => items.length;

  int get totalStockBodega =>
      items.fold<int>(0, (sum, item) => sum + item.stockBodega);

  int get totalCantidadSolicitada =>
      items.fold<int>(0, (sum, item) => sum + item.cantidadSolicitada);

  PurchaseOrderRequest copyWith({
    String? folioSolicitud,
    int? idTicket,
    String? folioTicket,
    String? solicitante,
    String? departamento,
    String? equipoAfectado,
    String? fechaCreacionIso,
    String? fechaActualizacionIso,
    String? estado,
    String? observacionesGenerales,
    List<PurchaseOrderItem>? items,
  }) {
    return PurchaseOrderRequest(
      id: id,
      folioSolicitud: folioSolicitud ?? this.folioSolicitud,
      idTicket: idTicket ?? this.idTicket,
      folioTicket: folioTicket ?? this.folioTicket,
      solicitante: solicitante ?? this.solicitante,
      departamento: departamento ?? this.departamento,
      equipoAfectado: equipoAfectado ?? this.equipoAfectado,
      fechaCreacionIso: fechaCreacionIso ?? this.fechaCreacionIso,
      fechaActualizacionIso:
          fechaActualizacionIso ?? this.fechaActualizacionIso,
      estado: estado ?? this.estado,
      observacionesGenerales:
          observacionesGenerales ?? this.observacionesGenerales,
      items: items ?? this.items,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'folioSolicitud': folioSolicitud,
        'idTicket': idTicket,
        'folioTicket': folioTicket,
        'solicitante': solicitante,
        'departamento': departamento,
        'equipoAfectado': equipoAfectado,
        'fechaCreacionIso': fechaCreacionIso,
        'fechaActualizacionIso': fechaActualizacionIso,
        'estado': estado,
        'observacionesGenerales': observacionesGenerales,
        'items': items.map((item) => item.toJson()).toList(),
      };

  factory PurchaseOrderRequest.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List? ?? const [];
    return PurchaseOrderRequest(
      id: json['id']?.toString() ?? '',
      folioSolicitud: json['folioSolicitud']?.toString() ?? '',
      idTicket: _asInt(json['idTicket']),
      folioTicket: json['folioTicket']?.toString() ?? '',
      solicitante: json['solicitante']?.toString() ?? '',
      departamento: json['departamento']?.toString() ?? '',
      equipoAfectado: json['equipoAfectado']?.toString() ?? '',
      fechaCreacionIso: json['fechaCreacionIso']?.toString() ?? '',
      fechaActualizacionIso: json['fechaActualizacionIso']?.toString() ?? '',
      estado: json['estado']?.toString() ?? 'Pendiente',
      observacionesGenerales: json['observacionesGenerales']?.toString() ?? '',
      items: rawItems
          .whereType<Map>()
          .map(
            (item) => PurchaseOrderItem.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
    );
  }
}

class WarehouseConsumptionRow {
  const WarehouseConsumptionRow({
    required this.folioSolicitud,
    required this.folioTicket,
    required this.fechaIso,
    required this.solicitante,
    required this.departamento,
    required this.equipoAfectado,
    required this.item,
  });

  final String folioSolicitud;
  final String folioTicket;
  final String fechaIso;
  final String solicitante;
  final String departamento;
  final String equipoAfectado;
  final PurchaseOrderItem item;
}

class WarehouseStoreData {
  const WarehouseStoreData({
    this.materials = const [],
    this.requests = const [],
  });

  final List<WarehouseMaterial> materials;
  final List<PurchaseOrderRequest> requests;

  WarehouseStoreData copyWith({
    List<WarehouseMaterial>? materials,
    List<PurchaseOrderRequest>? requests,
  }) {
    return WarehouseStoreData(
      materials: materials ?? this.materials,
      requests: requests ?? this.requests,
    );
  }

  String encode() => jsonEncode({
        'materials': materials.map((m) => m.toJson()).toList(),
        'requests': requests.map((r) => r.toJson()).toList(),
      });

  static WarehouseStoreData decode(String raw) {
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final rawMaterials = decoded['materials'] as List? ?? const [];
    final rawRequests = decoded['requests'] as List? ?? const [];
    return WarehouseStoreData(
      materials: rawMaterials
          .whereType<Map>()
          .map(
            (m) => WarehouseMaterial.fromJson(Map<String, dynamic>.from(m)),
          )
          .toList(),
      requests: rawRequests
          .whereType<Map>()
          .map(
            (r) =>
                PurchaseOrderRequest.fromJson(Map<String, dynamic>.from(r)),
          )
          .toList(),
    );
  }
}

const List<String> materialPrioridades = <String>[
  'Baja',
  'Media',
  'Alta',
  'Crítica',
];

const List<String> materialEstados = <String>[
  'Pendiente',
  'Aprobado',
  'Entregado',
  'Compra requerida',
  'Rechazado',
];

const List<String> solicitudEstados = <String>[
  'Pendiente',
  'Aprobada',
  'En bodega',
  'Completada',
];

const List<String> materialUnidades = <String>[
  'Pieza',
  'Unidad',
  'Caja',
  'Metro',
  'Kit',
  'Rollo',
];

int _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
