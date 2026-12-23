import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:universal_html/html.dart' as html;

class WarehouseAuditEntry {
  const WarehouseAuditEntry({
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

  factory WarehouseAuditEntry.fromJson(Map<String, dynamic> json) {
    return WarehouseAuditEntry(
      id: json['id']?.toString() ?? '',
      accion: json['accion']?.toString() ?? '',
      entidad: json['entidad']?.toString() ?? '',
      detalle: json['detalle']?.toString() ?? '',
      motivo: json['motivo']?.toString() ?? '',
      actor: json['actor']?.toString() ?? '',
      fechaIso: json['fechaIso']?.toString() ?? '',
    );
  }
}

class WarehouseAuditStore {
  static const _fileName = 'warehouse_audit_v1.json';
  static const _webKey = 'macsa_warehouse_audit_v1';

  Future<List<WarehouseAuditEntry>> load() async {
    try {
      final raw = await _readRaw();
      if (raw == null || raw.trim().isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final items = decoded
          .whereType<Map>()
          .map((e) => WarehouseAuditEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      items.sort((a, b) => b.fechaIso.compareTo(a.fechaIso));
      return items;
    } catch (_) {
      return const [];
    }
  }

  Future<void> append(WarehouseAuditEntry entry) async {
    final current = await load();
    final next = [entry, ...current];
    final capped = next.length > 500 ? next.take(500).toList() : next;
    final raw = jsonEncode(capped.map((e) => e.toJson()).toList());
    if (kIsWeb) {
      html.window.localStorage[_webKey] = raw;
      return;
    }
    final file = await _file();
    await file.writeAsString(raw, flush: true);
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
}
