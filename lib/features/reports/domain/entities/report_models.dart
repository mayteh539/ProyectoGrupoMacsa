import 'package:intl/intl.dart';

import '../../../../core/utils/honduras_time.dart';

import '../../../external_support/domain/entities/external_support_models.dart';
import '../../../tickets/domain/entities/ticket.dart';

class TimeMetric {
  const TimeMetric({
    required this.label,
    required this.key,
    required this.promedioMinutos,
    required this.muestras,
    required this.total,
  });

  final String label;
  final String key;
  final double? promedioMinutos;
  final int muestras;
  final int total;

  bool get hasData => muestras > 0 && promedioMinutos != null;
}

class DashboardSummary {
  const DashboardSummary({
    required this.totalTickets,
    required this.abiertos,
    required this.asignados,
    required this.enProceso,
    required this.resueltos,
    required this.cerrados,
    required this.cancelados,
    required this.creadosHoy,
    required this.creadosSemana,
    required this.creadosMes,
    required this.totalEncuestas,
    required this.pendientesEncuesta,
    this.promedioMinutosResolucion,
    this.promedioMinutosPrimeraRespuesta,
    this.muestrasResolucion = 0,
    this.muestrasPrimeraRespuesta = 0,
    this.promedioMinutosExterno,
    this.muestrasExternas = 0,
    this.promedioSatisfaccion,
  });

  final int totalTickets;
  final int abiertos;
  final int asignados;
  final int enProceso;
  final int resueltos;
  final int cerrados;
  final int cancelados;
  final int creadosHoy;
  final int creadosSemana;
  final int creadosMes;
  final double? promedioMinutosResolucion;
  final double? promedioMinutosPrimeraRespuesta;
  final int muestrasResolucion;
  final int muestrasPrimeraRespuesta;

  /// Tiempo consumido por escalaciones a proveedores con fecha de retorno.
  final double? promedioMinutosExterno;
  final int muestrasExternas;

  final double? promedioSatisfaccion;
  final int totalEncuestas;
  final int pendientesEncuesta;

  int get activos => abiertos + asignados + enProceso;
}

class CountByKey {
  const CountByKey({required this.clave, required this.total});

  final String clave;
  final int total;
}

class TopEquipment {
  const TopEquipment({
    required this.idEquipo,
    required this.codigoActivo,
    required this.nombreEquipo,
    required this.categoria,
    required this.nombreDepartamento,
    required this.totalTickets,
    required this.abiertos,
    required this.cerrados,
  });

  final int idEquipo;
  final String codigoActivo;
  final String nombreEquipo;
  final String categoria;
  final String nombreDepartamento;
  final int totalTickets;
  final int abiertos;
  final int cerrados;
}

class TopRequester {
  const TopRequester({
    required this.idUsuario,
    required this.nombreCompleto,
    required this.usuario,
    required this.nombreDepartamento,
    required this.totalTickets,
    required this.abiertos,
  });

  final int idUsuario;
  final String nombreCompleto;
  final String usuario;
  final String nombreDepartamento;
  final int totalTickets;
  final int abiertos;
}

class ResolutionTime {
  const ResolutionTime({
    required this.idTecnicoAsignado,
    required this.tecnico,
    required this.nombreCategoria,
    required this.resueltos,
    this.promedioMinutos,
  });

  final int idTecnicoAsignado;
  final String tecnico;
  final String nombreCategoria;
  final int resueltos;
  final double? promedioMinutos;
}

class SatisfactionSummary {
  const SatisfactionSummary({
    required this.totalEncuestas,
    required this.solucionados,
    required this.noSolucionados,
    required this.distribucion,
    this.promedioSatisfaccion,
  });

  final int totalEncuestas;
  final double? promedioSatisfaccion;
  final int solucionados;
  final int noSolucionados;
  final List<CountByKey> distribucion;
}

class TrendPoint {
  const TrendPoint({
    required this.dia,
    required this.total,
    required this.atendidos,
  });

  final String dia;
  final int total;
  final int atendidos;
}

/// Filtros aplicables al informe. El endpoint `/tickets` ya acepta
/// `id_departamento`, asi que todas las condiciones se envian al servidor.
class ReportFilter {
  const ReportFilter({
    this.desde,
    this.hasta,
    this.estado,
    this.idDepartamento,
    this.departamentoNombre,
    this.prioridad,
    this.idTecnico,
    this.tecnicoNombre,
  });

  final DateTime? desde;
  final DateTime? hasta;
  final String? estado;
  final int? idDepartamento;
  final String? departamentoNombre;
  final String? prioridad;
  final int? idTecnico;
  final String? tecnicoNombre;

  bool get tieneFiltros =>
      desde != null ||
      hasta != null ||
      estado != null ||
      idDepartamento != null ||
      prioridad != null ||
      idTecnico != null;

  Map<String, dynamic> toQueryParameters() {
    final query = <String, dynamic>{};
    if (estado != null) query['estado'] = estado;
    if (prioridad != null) query['prioridad'] = prioridad;
    if (idDepartamento != null) query['id_departamento'] = idDepartamento;
    if (idTecnico != null) query['id_tecnico'] = idTecnico;
    if (desde != null) {
      query['desde'] = DateFormat('yyyy-MM-dd').format(desde!);
    }
    if (hasta != null) {
      query['hasta'] = DateFormat('yyyy-MM-dd').format(hasta!);
    }
    return query;
  }

  ReportFilter copyWith({
    DateTime? desde,
    DateTime? hasta,
    String? estado,
    int? idDepartamento,
    String? departamentoNombre,
    String? prioridad,
    int? idTecnico,
    String? tecnicoNombre,
    bool clearDesde = false,
    bool clearHasta = false,
    bool clearEstado = false,
    bool clearDepartamento = false,
    bool clearPrioridad = false,
    bool clearTecnico = false,
  }) {
    return ReportFilter(
      desde: clearDesde ? null : (desde ?? this.desde),
      hasta: clearHasta ? null : (hasta ?? this.hasta),
      estado: clearEstado ? null : (estado ?? this.estado),
      idDepartamento: clearDepartamento
          ? null
          : (idDepartamento ?? this.idDepartamento),
      departamentoNombre: clearDepartamento
          ? null
          : (departamentoNombre ?? this.departamentoNombre),
      prioridad: clearPrioridad ? null : (prioridad ?? this.prioridad),
      idTecnico: clearTecnico ? null : (idTecnico ?? this.idTecnico),
      tecnicoNombre: clearTecnico
          ? null
          : (tecnicoNombre ?? this.tecnicoNombre),
    );
  }
}

/// Instantanea de los tickets que cumplen los filtros. Tanto la vista previa
/// como los archivos exportados se construyen a partir de esta clase para que
/// nunca puedan descuadrarse.
class ReportSnapshot {
  const ReportSnapshot({
    required this.tickets,
    required this.porEstado,
    required this.porPrioridad,
    required this.porCategoria,
    required this.porDepartamento,
    required this.porCentroCosto,
    required this.topEquipos,
    required this.topRequesters,
    required this.tiemposResolucion,
    required this.tiemposResolucionPorPrioridad,
    required this.satisfaccion,
    required this.resumen,
    required this.totalesPorEstado,
    required this.estados,
    required this.prioridades,
    this.tiemposExternos = const [],
  });

  final List<Ticket> tickets;
  final List<CountByKey> porEstado;
  final List<CountByKey> porPrioridad;
  final List<CountByKey> porCategoria;
  final List<CountByKey> porDepartamento;
  final List<CountByKey> porCentroCosto;
  final List<TopEquipment> topEquipos;
  final List<TopRequester> topRequesters;
  final List<TimeMetric> tiemposResolucion;
  final List<TimeMetric> tiemposResolucionPorPrioridad;
  final SatisfactionSummary satisfaccion;
  final DashboardSummary resumen;
  final Map<String, int> totalesPorEstado;

  /// Codigos observados en los datos; el catalogo remoto se usa cuando esta
  /// disponible para incluir tambien opciones sin tickets.
  final List<String> estados;
  final List<String> prioridades;

  /// Promedio de tiempo externo por sistema/proveedor, separado del tiempo de
  /// atención interna para no mezclar responsabilidades en las métricas.
  final List<TimeMetric> tiemposExternos;

  factory ReportSnapshot.fromTickets(
    List<Ticket> tickets, {
    List<ExternalEscalation> escalaciones = const [],
  }) {
    final totalesPorEstado = <String, int>{};
    for (final ticket in tickets) {
      totalesPorEstado[ticket.estado] =
          (totalesPorEstado[ticket.estado] ?? 0) + 1;
    }
    final estados = totalesPorEstado.keys.toList();
    final prioridades = _countBy(
      tickets,
      (ticket) => ticket.prioridad,
    ).keys.toList();

    final encuestas = tickets
        .where((ticket) => ticket.nivelSatisfaccion != null)
        .toList();
    final promedioSatisfaccion = encuestas.isEmpty
        ? null
        : encuestas
                  .map((ticket) => ticket.nivelSatisfaccion!)
                  .reduce((a, b) => a + b) /
              encuestas.length;

    final minutosPrimeraRespuesta = tickets
        .map(_minutosPrimeraRespuesta)
        .whereType<double>()
        .toList();
    final minutosResolucion = tickets
        .map(_minutosResolucion)
        .whereType<double>()
        .toList();
    // El tiempo externo solo entra en el informe cuando su ticket también está
    // dentro de los filtros; así no se mezclan escalaciones de otros periodos.
    final idsVisibles = tickets.map((ticket) => ticket.idTicket).toSet();
    final escalacionesVisibles = escalaciones
        .where((escalacion) => idsVisibles.contains(escalacion.idTicket))
        .toList();
    final tiemposExternos = _tiemposExternos(escalacionesVisibles);
    final minutosExternos = escalacionesVisibles
        .map(_minutosExternos)
        .whereType<double>()
        .toList();

    final now = HondurasTime.now();
    final hoy = DateTime(now.year, now.month, now.day);
    final inicioSemana = hoy.subtract(Duration(days: hoy.weekday - 1));
    final inicioMes = DateTime(now.year, now.month);

    return ReportSnapshot(
      tickets: tickets,
      porEstado: _sortedCounts(totalesPorEstado),
      porPrioridad: _sortedCounts(
        _countBy(tickets, (ticket) => ticket.prioridad),
      ),
      porCategoria: _sortedCounts(
        _countBy(tickets, (ticket) => ticket.nombreCategoria),
      ),
      porDepartamento: _sortedCounts(
        _countBy(tickets, (ticket) => ticket.nombreDepartamento),
      ),
      porCentroCosto: _sortedCounts(
        _countBy(tickets, (ticket) => ticket.areaCentroCostoLabel),
      ),
      topEquipos: _topEquipos(tickets),
      topRequesters: _topRequesters(tickets),
      tiemposResolucion: _tiemposResolucionPorCategoria(tickets),
      tiemposResolucionPorPrioridad: _tiemposResolucionPorPrioridad(tickets),
      satisfaccion: SatisfactionSummary(
        totalEncuestas: encuestas.length,
        promedioSatisfaccion: promedioSatisfaccion,
        solucionados: tickets
            .where((ticket) => ticket.solucionoProblema == true)
            .length,
        noSolucionados: tickets
            .where((ticket) => ticket.solucionoProblema == false)
            .length,
        distribucion: _sortedCounts(
          _countBy(encuestas, (ticket) => '${ticket.nivelSatisfaccion}', const [
            '1',
            '2',
            '3',
            '4',
            '5',
          ]),
        ),
      ),
      resumen: DashboardSummary(
        totalTickets: tickets.length,
        abiertos: totalesPorEstado['ABIERTO'] ?? 0,
        asignados: totalesPorEstado['ASIGNADO'] ?? 0,
        enProceso: totalesPorEstado['EN_PROCESO'] ?? 0,
        resueltos: totalesPorEstado['RESUELTO'] ?? 0,
        cerrados: totalesPorEstado['CERRADO'] ?? 0,
        cancelados: totalesPorEstado['CANCELADO'] ?? 0,
        creadosHoy: _creadosDesde(tickets, hoy),
        creadosSemana: _creadosDesde(tickets, inicioSemana),
        creadosMes: _creadosDesde(tickets, inicioMes),
        totalEncuestas: encuestas.length,
        pendientesEncuesta: tickets
            .where(
              (ticket) =>
                  ticket.estado == 'RESUELTO' && ticket.idEncuesta == null,
            )
            .length,
        promedioMinutosResolucion: _average(minutosResolucion),
        promedioMinutosPrimeraRespuesta: _average(minutosPrimeraRespuesta),
        muestrasResolucion: minutosResolucion.length,
        muestrasPrimeraRespuesta: minutosPrimeraRespuesta.length,
        promedioMinutosExterno: _average(minutosExternos),
        muestrasExternas: minutosExternos.length,
        promedioSatisfaccion: promedioSatisfaccion,
      ),
      totalesPorEstado: totalesPorEstado,
      estados: estados,
      prioridades: prioridades,
      tiemposExternos: tiemposExternos,
    );
  }

  static double? _average(List<double> values) {
    if (values.isEmpty) return null;
    return values.reduce((a, b) => a + b) / values.length;
  }

  static DateTime? _parseHonduras(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    final raw = iso.trim();
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return null;
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(raw)) {
      return DateTime(parsed.year, parsed.month, parsed.day);
    }
    if (parsed.isUtc ||
        RegExp(r'(Z|[+-]\d{2}:?\d{2})$', caseSensitive: false).hasMatch(raw)) {
      return HondurasTime.fromInstant(parsed);
    }
    return DateTime(
      parsed.year,
      parsed.month,
      parsed.day,
      parsed.hour,
      parsed.minute,
      parsed.second,
      parsed.millisecond,
      parsed.microsecond,
    );
  }

  static double? _minutesBetween(String? startIso, String? endIso) {
    final start = _parseHonduras(startIso);
    final end = _parseHonduras(endIso);
    if (start == null || end == null) return null;
    final diff = end.difference(start).inMinutes;
    return (diff < 0 ? 0 : diff).toDouble();
  }

  static double? _minutosPrimeraRespuesta(Ticket ticket) {
    return _minutesBetween(ticket.fechaCreacion, ticket.fechaInicioAtencion);
  }

  static double? _minutosResolucion(Ticket ticket) {
    if (ticket.fechaResolucion == null) return null;
    if (ticket.estado != 'RESUELTO' && ticket.estado != 'CERRADO') {
      return null;
    }
    return _minutesBetween(ticket.fechaCreacion, ticket.fechaResolucion);
  }

  /// Solo cuenta el tiempo externo de escalaciones que ya tienen retorno.
  static double? _minutosExternos(ExternalEscalation escalacion) {
    if (escalacion.fechaRetornoIso == null) return null;
    return _minutesBetween(
      escalacion.fechaEscalacionIso,
      escalacion.fechaRetornoIso,
    );
  }

  static List<TimeMetric> _tiemposExternos(
    List<ExternalEscalation> escalaciones,
  ) {
    final totales = <String, int>{};
    final minutos = <String, List<double>>{};
    for (final escalacion in escalaciones) {
      final proveedor = escalacion.proveedor.trim();
      final sistema = escalacion.nombreSistema.trim();
      final key = [
        proveedor,
        sistema,
      ].where((value) => value.isNotEmpty).join(' — ');
      final etiqueta = key.isEmpty ? 'Sin proveedor' : key;
      totales[etiqueta] = (totales[etiqueta] ?? 0) + 1;
      final value = _minutosExternos(escalacion);
      if (value == null) continue;
      minutos.putIfAbsent(etiqueta, () => []).add(value);
    }

    final items = totales.entries.map((entry) {
      final values = minutos[entry.key] ?? const <double>[];
      return TimeMetric(
        label: entry.key,
        key: entry.key,
        promedioMinutos: _average(values),
        muestras: values.length,
        total: entry.value,
      );
    }).toList();
    items.sort((a, b) {
      final comparator = (b.promedioMinutos ?? -1).compareTo(
        a.promedioMinutos ?? -1,
      );
      if (comparator != 0) return comparator;
      return a.label.compareTo(b.label);
    });
    return items;
  }

  static int _creadosDesde(List<Ticket> tickets, DateTime desde) {
    return tickets.where((ticket) {
      final fecha = _parseHonduras(ticket.fechaCreacion);
      if (fecha == null) return false;
      return !fecha.isBefore(desde);
    }).length;
  }

  static Map<String, int> _countBy(
    List<Ticket> tickets,
    String Function(Ticket) keyOf, [
    List<String>? keys,
  ]) {
    final counts = <String, int>{
      for (final key in keys ?? const <String>[]) key: 0,
    };
    for (final ticket in tickets) {
      final key = keyOf(ticket);
      counts[key] = (counts[key] ?? 0) + 1;
    }
    return counts;
  }

  static List<CountByKey> _sortedCounts(Map<String, int> counts) {
    final entries = counts.entries.where((entry) => entry.value > 0).toList();
    entries.sort((a, b) {
      final comparator = b.value.compareTo(a.value);
      return comparator != 0 ? comparator : a.key.compareTo(b.key);
    });
    return entries
        .map((entry) => CountByKey(clave: entry.key, total: entry.value))
        .toList();
  }

  static List<TopEquipment> _topEquipos(List<Ticket> tickets) {
    final groups = <int, List<Ticket>>{};
    for (final ticket in tickets) {
      groups.putIfAbsent(ticket.idEquipo, () => []).add(ticket);
    }
    final items = groups.entries.map((entry) {
      final first = entry.value.first;
      return TopEquipment(
        idEquipo: first.idEquipo,
        codigoActivo: first.codigoActivo,
        nombreEquipo: first.nombreEquipo,
        categoria: first.categoriaEquipo,
        nombreDepartamento: first.nombreDepartamento,
        totalTickets: entry.value.length,
        abiertos: entry.value
            .where(
              (ticket) =>
                  ticket.estado == 'ABIERTO' ||
                  ticket.estado == 'ASIGNADO' ||
                  ticket.estado == 'EN_PROCESO',
            )
            .length,
        cerrados: entry.value
            .where(
              (ticket) =>
                  ticket.estado == 'RESUELTO' || ticket.estado == 'CERRADO',
            )
            .length,
      );
    }).toList();
    items.sort((a, b) {
      final comparator = b.totalTickets.compareTo(a.totalTickets);
      return comparator != 0
          ? comparator
          : a.nombreEquipo.compareTo(b.nombreEquipo);
    });
    return items.take(10).toList();
  }

  static List<TopRequester> _topRequesters(List<Ticket> tickets) {
    final groups = <int, List<Ticket>>{};
    for (final ticket in tickets) {
      groups.putIfAbsent(ticket.idSolicitante, () => []).add(ticket);
    }
    final items = groups.entries.map((entry) {
      final first = entry.value.first;
      return TopRequester(
        idUsuario: first.idSolicitante,
        nombreCompleto: first.solicitante,
        usuario: first.usuarioSolicitante,
        nombreDepartamento: first.nombreDepartamento,
        totalTickets: entry.value.length,
        abiertos: entry.value
            .where(
              (ticket) =>
                  ticket.estado == 'ABIERTO' ||
                  ticket.estado == 'ASIGNADO' ||
                  ticket.estado == 'EN_PROCESO',
            )
            .length,
      );
    }).toList();
    items.sort((a, b) {
      final comparator = b.totalTickets.compareTo(a.totalTickets);
      return comparator != 0
          ? comparator
          : a.nombreCompleto.compareTo(b.nombreCompleto);
    });
    return items.take(10).toList();
  }

  static List<TimeMetric> _tiemposResolucionPorCategoria(
    List<Ticket> tickets,
  ) {
    final groups = <String, List<Ticket>>{};
    for (final ticket in tickets) {
      final key = ticket.nombreCategoria.trim().isEmpty
          ? 'Sin categoría'
          : ticket.nombreCategoria.trim();
      groups.putIfAbsent(key, () => []).add(ticket);
    }
    final items = groups.entries.map((entry) {
      final muestras = entry.value
          .map(_minutosResolucion)
          .whereType<double>()
          .toList();
      return TimeMetric(
        label: entry.key,
        key: entry.key,
        promedioMinutos: _average(muestras),
        muestras: muestras.length,
        total: entry.value.length,
      );
    }).toList();
    items.sort((a, b) {
      final aProm = a.promedioMinutos ?? -1;
      final bProm = b.promedioMinutos ?? -1;
      final comparator = bProm.compareTo(aProm);
      if (comparator != 0) return comparator;
      final byCount = b.muestras.compareTo(a.muestras);
      return byCount != 0 ? byCount : a.label.compareTo(b.label);
    });
    return items;
  }

  static List<TimeMetric> _tiemposResolucionPorPrioridad(
    List<Ticket> tickets,
  ) {
    const prioridades = <(String, String)>[
      ('CRITICA', 'Crítica'),
      ('ALTA', 'Alta'),
      ('MEDIA', 'Media'),
      ('BAJA', 'Baja'),
    ];
    return [
      for (final prioridad in prioridades)
        () {
          final grupo = tickets
              .where((ticket) => ticket.prioridad == prioridad.$1)
              .toList();
          final muestras = grupo
              .map(_minutosResolucion)
              .whereType<double>()
              .toList();
          return TimeMetric(
            label: prioridad.$2,
            key: prioridad.$1,
            promedioMinutos: _average(muestras),
            muestras: muestras.length,
            total: grupo.length,
          );
        }(),
    ];
  }
}
