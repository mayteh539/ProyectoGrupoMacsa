import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/honduras_time.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/warehouse_audit_store.dart';
import '../../data/warehouse_local_store.dart';
import '../../domain/entities/purchase_order_models.dart';

final warehouseLocalStoreProvider = Provider<WarehouseLocalStore>((ref) {
  return WarehouseLocalStore();
});

final warehouseAuditStoreProvider = Provider<WarehouseAuditStore>((ref) {
  return WarehouseAuditStore();
});

final warehouseProvider =
    AsyncNotifierProvider<WarehouseNotifier, WarehouseStoreData>(
  WarehouseNotifier.new,
);

final warehouseAuditProvider = FutureProvider<List<WarehouseAuditEntry>>((
  ref,
) async {
  return ref.read(warehouseAuditStoreProvider).load();
});

class WarehouseNotifier extends AsyncNotifier<WarehouseStoreData> {
  @override
  Future<WarehouseStoreData> build() async {
    return ref.read(warehouseLocalStoreProvider).load();
  }

  String get _actor {
    final user = ref.read(authProvider).user;
    if (user == null) return 'Sistema';
    final name = user.nombreCompleto.trim().isEmpty
        ? user.usuario
        : user.nombreCompleto.trim();
    return name;
  }

  String _id(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}';

  static String _isoHonduras(DateTime value) => DateTime(
        value.year,
        value.month,
        value.day,
        value.hour,
        value.minute,
        value.second,
        value.millisecond,
      ).toIso8601String();

  String _nowIso() => _isoHonduras(HondurasTime.now());

  Future<void> _persist(WarehouseStoreData next) async {
    state = AsyncData(next);
    await ref.read(warehouseLocalStoreProvider).save(next);
  }

  Future<void> _audit({
    required String accion,
    required String entidad,
    required String detalle,
    required String motivo,
  }) async {
    final entry = WarehouseAuditEntry(
      id: _id('waud'),
      accion: accion,
      entidad: entidad,
      detalle: detalle,
      motivo: motivo.trim(),
      actor: _actor,
      fechaIso: _nowIso(),
    );
    await ref.read(warehouseAuditStoreProvider).append(entry);
    ref.invalidate(warehouseAuditProvider);
  }

  /// Registra consumo/descuento o préstamo de una herramienta.
  /// Para herramientas: siempre se registra como "Préstamo" (En préstamo)
  /// y se descuenta del stock disponible mientras esté prestada.
  /// Para repuestos/consumibles: se descuenta definitivamente (Consumo).
  Future<String?> registerMovement({
    required int idTicket,
    required String folioTicket,
    required WarehouseMaterial material,
    required int cantidad,
    required String motivo,
  }) async {
    final current = state.value ?? const WarehouseStoreData();
    if (cantidad <= 0) return 'La cantidad debe ser mayor a cero.';
    final fresh =
        current.materials.where((m) => m.id == material.id).firstOrNull;
    if (fresh == null) return 'El artículo no existe en bodega.';
    if (fresh.stockBodega <= 0) {
      return 'No hay stock disponible para este artículo.';
    }
    if (cantidad > fresh.stockBodega) {
      return 'Stock insuficiente. Disponible: ${fresh.stockBodega} ${fresh.unidad}.';
    }

    final esHerramienta = fresh.esHerramienta;
    final modo = esHerramienta ? 'Préstamo' : 'Consumo';
    final estado = esHerramienta ? 'En préstamo' : 'Descontado';
    final now = _nowIso();
    final movement = WarehouseMovement(
      id: _id('mov'),
      idTicket: idTicket,
      folioTicket: folioTicket,
      materialId: fresh.id,
      codigo: fresh.codigo,
      nombre: fresh.nombre,
      tipo: fresh.tipo,
      cantidad: cantidad,
      modo: modo,
      estado: estado,
      fechaIso: now,
      usuario: _actor,
      motivo: motivo.trim(),
    );

    final materials = current.materials.map((m) {
      if (m.id != fresh.id) return m;
      return m.copyWith(stockBodega: m.stockBodega - cantidad);
    }).toList();

    await _persist(current.copyWith(
      materials: materials,
      movements: [movement, ...current.movements],
    ));

    final h = DateTime.tryParse(now) ?? HondurasTime.now();
    final hora = '${HondurasTime.formatTime(h)} ${HondurasTime.meridian(h)}';
    await _audit(
      accion: esHerramienta ? 'PRESTAMO' : 'CONSUMO',
      entidad: 'BODEGA',
      detalle:
          '$modo registrado en ticket $folioTicket: ${fresh.codigo} - ${fresh.nombre} (${fresh.tipo}), '
          'cantidad: $cantidad ${fresh.unidad}, stock resultante: ${fresh.stockBodega - cantidad}, '
          'estado: $estado, ubicación: ${fresh.ubicacion}. Hora Honduras: $hora (UTC-6).',
      motivo: motivo,
    );
    return null;
  }

  Future<void> returnLoan({
    required String movementId,
    String motivo = '',
  }) async {
    final current = state.value ?? const WarehouseStoreData();
    final mov = current.movements.where((m) => m.id == movementId).firstOrNull;
    if (mov == null || !mov.activoPrestamo) return;
    final now = _nowIso();
    final movements = current.movements.map((m) {
      if (m.id != movementId) return m;
      return WarehouseMovement(
        id: m.id,
        idTicket: m.idTicket,
        folioTicket: m.folioTicket,
        materialId: m.materialId,
        codigo: m.codigo,
        nombre: m.nombre,
        tipo: m.tipo,
        cantidad: m.cantidad,
        modo: m.modo,
        estado: 'Devuelto',
        fechaIso: m.fechaIso,
        usuario: m.usuario,
        motivo: m.motivo,
        idSolicitudCompra: m.idSolicitudCompra,
      );
    }).toList();
    final materials = current.materials.map((m) {
      if (m.id != mov.materialId) return m;
      return m.copyWith(stockBodega: m.stockBodega + mov.cantidad);
    }).toList();
    await _persist(
      current.copyWith(materials: materials, movements: movements),
    );
    final h = DateTime.tryParse(now) ?? HondurasTime.now();
    await _audit(
      accion: 'DEVOLUCION',
      entidad: 'BODEGA',
      detalle:
          'Devolución de herramienta en ticket ${mov.folioTicket}: ${mov.codigo} - ${mov.nombre}, '
          'cantidad: ${mov.cantidad}. Hora Honduras: ${HondurasTime.formatTime(h)} ${HondurasTime.meridian(h)} (UTC-6).',
      motivo: motivo.isEmpty ? 'Devolución de herramienta prestada' : motivo,
    );
  }

  /// Crea una solicitud de orden de compra vinculada al ticket.
  Future<PurchaseOrderRequest> createPurchaseRequest({
    required int idTicket,
    required String folioTicket,
    required String solicitante,
    required String departamento,
    required String equipoAfectado,
    required WarehouseMaterial material,
    required int cantidadSolicitada,
    required String motivoTecnico,
    required String prioridad,
    String notas = '',
  }) async {
    final current = state.value ?? const WarehouseStoreData();
    final now = _nowIso();
    final h = DateTime.tryParse(now) ?? HondurasTime.now();
    final stamp =
        '${h.year}${h.month.toString().padLeft(2, '0')}${h.day.toString().padLeft(2, '0')}';
    final folio =
        'OC-$stamp-${(current.requests.length + 1).toString().padLeft(3, '0')}';
    final request = PurchaseOrderRequest(
      id: _id('oc'),
      folioSolicitud: folio,
      idTicket: idTicket,
      folioTicket: folioTicket,
      solicitante: solicitante,
      departamento: departamento,
      equipoAfectado: equipoAfectado,
      fechaCreacionIso: now,
      fechaActualizacionIso: now,
      estado: 'Pendiente',
      observacionesGenerales: notas.trim(),
      items: [
        PurchaseOrderItem(
          id: _id('oci'),
          codigo: material.codigo,
          material: material.nombre,
          categoria: material.categoria,
          unidad: material.unidad,
          stockBodega: material.stockBodega,
          cantidadSolicitada: cantidadSolicitada,
          prioridad: prioridad,
          motivoObservaciones: motivoTecnico.trim(),
          estado: 'Compra requerida',
        ),
      ],
    );
    await _persist(
      current.copyWith(requests: [request, ...current.requests]),
    );
    await _audit(
      accion: 'SOLICITUD_COMPRA',
      entidad: 'BODEGA',
      detalle:
          'Solicitud de orden de compra $folio para ticket $folioTicket: ${material.codigo} - ${material.nombre} '
          '(${material.tipo}), cantidad solicitada: $cantidadSolicitada ${material.unidad}, stock actual: ${material.stockBodega}, '
          'prioridad: $prioridad. Hora Honduras: ${HondurasTime.formatTime(h)} ${HondurasTime.meridian(h)} (UTC-6).',
      motivo: motivoTecnico,
    );
    return request;
  }
}
