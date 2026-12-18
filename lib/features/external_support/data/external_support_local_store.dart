import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:universal_html/html.dart' as html;

import '../domain/entities/external_support_models.dart';

class ExternalSupportLocalStore {
  static const _fileName = 'external_support_store.json';
  static const _webKey = 'macsa_external_support_store_v1';

  Future<ExternalSupportStoreData> load() async {
    try {
      final raw = await _readRaw();
      if (raw == null || raw.trim().isEmpty) {
        return const ExternalSupportStoreData();
      }
      return ExternalSupportStoreData.decode(raw);
    } catch (_) {
      return const ExternalSupportStoreData();
    }
  }

  Future<void> save(ExternalSupportStoreData store) async {
    final raw = store.encode();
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

class ExternalSupportAuditStore {
  static const _fileName = 'external_support_audit.json';
  static const _webKey = 'macsa_external_support_audit_v1';

  Future<List<ExternalSupportAuditEntry>> load() async {
    try {
      final raw = await _readRaw();
      if (raw == null || raw.trim().isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final items = decoded
          .whereType<Map>()
          .map(
            (e) => ExternalSupportAuditEntry.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList();
      items.sort((a, b) => b.fechaIso.compareTo(a.fechaIso));
      return items;
    } catch (_) {
      return const [];
    }
  }

  Future<void> append(ExternalSupportAuditEntry entry) async {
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
