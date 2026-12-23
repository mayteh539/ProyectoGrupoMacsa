import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:universal_html/html.dart' as html;

import '../domain/entities/purchase_order_models.dart';

class WarehouseLocalStore {
  static const _fileName = 'warehouse_purchase_orders_v1.json';
  static const _webKey = 'macsa_warehouse_purchase_orders_v1';

  Future<WarehouseStoreData> load() async {
    try {
      final raw = await _readRaw();
      if (raw == null || raw.trim().isEmpty) {
        return defaultSeed();
      }
      final parsed = WarehouseStoreData.decode(raw);
      if (parsed.materials.isEmpty) {
        return parsed.copyWith(materials: defaultSeed().materials);
      }
      return parsed;
    } catch (_) {
      return defaultSeed();
    }
  }

  Future<void> save(WarehouseStoreData store) async {
    try {
      final raw = store.encode();
      if (kIsWeb) {
        html.window.localStorage[_webKey] = raw;
        return;
      }
      final file = await _file();
      await file.writeAsString(raw, flush: true);
    } catch (_) {
      // En entornos de prueba sin plugin de path_provider se mantiene en memoria.
    }
  }

  Future<String?> _readRaw() async {
    if (kIsWeb) return html.window.localStorage[_webKey];
    final file = await _file();
    if (!await file.exists()) return null;
    return file.readAsString();
  }

  Future<File> _file() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}${Platform.pathSeparator}$_fileName');
  }

  static WarehouseStoreData defaultSeed() {
    return const WarehouseStoreData(
      materials: [
        WarehouseMaterial(id: 'mat-1', codigo: 'MAT-001', nombre: 'Tóner HP 85A Negro', categoria: 'Impresión', unidad: 'Pieza', stockBodega: 6, tipo: 'Repuesto / Consumible', ubicacion: 'Bodega principal - Estante A1'),
        WarehouseMaterial(id: 'mat-2', codigo: 'MAT-002', nombre: 'Disco SSD 512 GB NVMe', categoria: 'Almacenamiento', unidad: 'Unidad', stockBodega: 3, tipo: 'Repuesto / Consumible', ubicacion: 'Bodega principal - Estante B2'),
        WarehouseMaterial(id: 'mat-3', codigo: 'MAT-003', nombre: 'Cable UTP Categoría 6', categoria: 'Redes', unidad: 'Metro', stockBodega: 120, tipo: 'Repuesto / Consumible', ubicacion: 'Bodega principal - Rack C1'),
        WarehouseMaterial(id: 'mat-4', codigo: 'MAT-004', nombre: 'Fuente de poder ATX 500W', categoria: 'Energía', unidad: 'Pieza', stockBodega: 2, tipo: 'Repuesto / Consumible', ubicacion: 'Bodega principal - Estante B1'),
        WarehouseMaterial(id: 'mat-5', codigo: 'MAT-005', nombre: 'Conectores RJ45 Cat 6', categoria: 'Redes', unidad: 'Caja', stockBodega: 4, tipo: 'Repuesto / Consumible', ubicacion: 'Bodega principal - Cajón C2'),
        WarehouseMaterial(id: 'mat-6', codigo: 'MAT-006', nombre: 'Pasta térmica de alto rendimiento', categoria: 'Mantenimiento', unidad: 'Unidad', stockBodega: 8, tipo: 'Repuesto / Consumible', ubicacion: 'Bodega principal - Estante A2'),
        WarehouseMaterial(id: 'mat-7', codigo: 'MAT-007', nombre: 'Etiqueta térmica 4x2 pulgadas', categoria: 'Impresión', unidad: 'Rollo', stockBodega: 10, tipo: 'Repuesto / Consumible', ubicacion: 'Bodega principal - Estante A1'),
        WarehouseMaterial(id: 'mat-8', codigo: 'HER-001', nombre: 'Kit de desarmadores de precisión', categoria: 'Herramientas', unidad: 'Kit', stockBodega: 2, tipo: 'Herramienta', ubicacion: 'Bodega principal - Gabinete H1'),
        WarehouseMaterial(id: 'mat-9', codigo: 'HER-002', nombre: 'Crimpadora RJ45/RJ11', categoria: 'Herramientas', unidad: 'Unidad', stockBodega: 1, tipo: 'Herramienta', ubicacion: 'Bodega principal - Gabinete H1'),
        WarehouseMaterial(id: 'mat-10', codigo: 'HER-003', nombre: 'Multímetro digital', categoria: 'Herramientas', unidad: 'Unidad', stockBodega: 1, tipo: 'Herramienta', ubicacion: 'Bodega principal - Gabinete H2'),
        WarehouseMaterial(id: 'mat-11', codigo: 'HER-004', nombre: 'Taladro percutor inalámbrico', categoria: 'Herramientas', unidad: 'Unidad', stockBodega: 0, tipo: 'Herramienta', ubicacion: 'Bodega principal - Gabinete H2'),
      ],
      requests: [],
      movements: [],
    );
  }
}