import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ticket_catalog.dart';
import 'core_providers.dart';

/// Unica fuente de estados, prioridades, categorias de equipo y roles.
/// La respuesta se sirve desde SQL Server en GET /api/catalogos/tickets.
final ticketCatalogProvider = FutureProvider<TicketCatalog>((ref) async {
  final response = await ref.watch(apiClientProvider).get('/catalogos/tickets');
  final payload = response is Map ? response['data'] : null;
  if (payload is! Map) {
    throw StateError('El servidor no devolvio los catalogos de tickets');
  }
  return TicketCatalog.fromJson(Map<String, dynamic>.from(payload));
});
