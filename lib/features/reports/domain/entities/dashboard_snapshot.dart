import '../../../../core/utils/honduras_time.dart';
import '../../../external_support/domain/entities/external_support_models.dart';
import '../../../tickets/domain/entities/ticket.dart';

/// Periodos rapidos del centro de mando. A diferencia de Reportes, no se usan
/// fechas arbitrarias: solo rangos predefinidos que se recalculan al instante.
/// `enVivo` es la vista general: no impone rango historico.
enum DashboardPeriod { enVivo, hoy, sieteDias, esteMes, esteAnio }

extension DashboardPeriodX on DashboardPeriod {
  String get label {
    switch (this) {
      case DashboardPeriod.enVivo:
        return '● En vivo';
      case DashboardPeriod.hoy:
        return 'Hoy';
      case DashboardPeriod.sieteDias:
        return 'Últimos 7 días';
      case DashboardPeriod.esteMes:
        return 'Este mes';
      case DashboardPeriod.esteAnio:
        return 'Este año';
    }
  }

  bool get esEnVivo => this == DashboardPeriod.enVivo;

  /// Inicio del rango. En vivo no tiene limite inferior, por eso es null.
  DateTime? startOfOrNull(DateTime now) {
    if (esEnVivo) return null;
    final hoy = DateTime(now.year, now.month, now.day);
    switch (this) {
      case DashboardPeriod.enVivo:
        return null;
      case DashboardPeriod.hoy:
        return hoy;
      case DashboardPeriod.sieteDias:
        return hoy.subtract(const Duration(days: 6));
      case DashboardPeriod.esteMes:
        return DateTime(now.year, now.month);
      case DashboardPeriod.esteAnio:
        return DateTime(now.year);
    }
  }

  DateTime startOf(DateTime now) =>
      startOfOrNull(now) ?? DateTime(now.year, now.month, now.day);
}

/// Estado de los filtros rapidos del Dashboard. Es independiente de
/// `ReportFilter`: Reportes conserva sus filtros avanzados y de exportacion.
class DashboardFilterState {
  const DashboardFilterState({
    this.period = DashboardPeriod.sieteDias,
    this.idDepartamento,
    this.departamentoNombre,
  });

  final DashboardPeriod period;
  final int? idDepartamento;
  final String? departamentoNombre;

  bool get tieneDepartamento =>
      idDepartamento != null || departamentoNombre != null;

  DashboardFilterState copyWith({
    DashboardPeriod? period,
    int? idDepartamento,
    String? departamentoNombre,
    bool clearDepartamento = false,
  }) {
    return DashboardFilterState(
      period: period ?? this.period,
      idDepartamento: clearDepartamento
          ? null
          : (idDepartamento ?? this.idDepartamento),
      departamentoNombre: clearDepartamento
          ? null
          : (departamentoNombre ?? this.departamentoNombre),
    );
  }
}

class DashboardKpis {
  const DashboardKpis({
    required this.pendientes,
    required this.sinAsignar,
    required this.promedioResolucionMinutos,
    required this.promedioPrimeraRespuestaMinutos,
    required this.tasaResolucion,
    required this.criticosActivos,
    required this.resueltos,
    required this.total,
    this.promedioMinutosExterno,
    this.muestrasExternas = 0,
  });

  final int pendientes;
  final int sinAsignar;
  final double? promedioResolucionMinutos;
  final double? promedioPrimeraRespuestaMinutos;
  final double tasaResolucion;
  final int criticosActivos;
  final int resueltos;
  final int total;

  /// Tiempo externo de escalaciones con retorno registrado.
  final double? promedioMinutosExterno;
  final int muestrasExternas;
}

class DashboardTrendPoint {
  const DashboardTrendPoint({
    required this.label,
    required this.creados,
    required this.resueltos,
  });

  final String label;
  final int creados;
  final int resueltos;
}

class DashboardDepartmentItem {
  const DashboardDepartmentItem({required this.nombre, required this.total});

  final String nombre;
  final int total;
}

class DashboardTechnicianItem {
  const DashboardTechnicianItem({
    required this.nombre,
    required this.asignados,
    required this.resueltos,
  });

  final String nombre;
  final int asignados;
  final int resueltos;

  double get efectividad => asignados == 0 ? 0 : resueltos / asignados;
}

class DashboardAlert {
  const DashboardAlert({
    required this.folio,
    required this.asunto,
    required this.prioridad,
    required this.estado,
    required this.departamento,
  });

  final String folio;
  final String asunto;
  final String prioridad;
  final String estado;
  final String departamento;
}

class DashboardEquipmentItem {
  const DashboardEquipmentItem({
    required this.codigo,
    required this.nombre,
    required this.departamento,
    required this.total,
    required this.abiertos,
  });

  final String codigo;
  final String nombre;
  final String departamento;
  final int total;
  final int abiertos;
}

/// Instantanea ejecutiva construida en cliente a partir de los tickets del
/// rango seleccionado. Asi, cualquier cambio de filtro recalcula todas las
/// secciones con una sola consulta y sin depender de los endpoints de Reportes.
class DashboardSnapshot {
  const DashboardSnapshot({
    this.desde,
    this.hasta,
    required this.period,
    this.idDepartamento,
    this.departamentoNombre,
    required this.kpis,
    required this.tendencia,
    required this.porDepartamento,
    required this.tecnicos,
    required this.topEquipos,
    required this.alertas,
  });

  /// Null en el modo En vivo: las metricas no se limitan por fecha.
  final DateTime? desde;
  final DateTime? hasta;
  final DashboardPeriod period;
  final int? idDepartamento;
  final String? departamentoNombre;
  final DashboardKpis kpis;
  final List<DashboardTrendPoint> tendencia;
  final List<DashboardDepartmentItem> porDepartamento;
  final List<DashboardTechnicianItem> tecnicos;
  final List<DashboardEquipmentItem> topEquipos;
  final List<DashboardAlert> alertas;

  factory DashboardSnapshot.fromTickets(
    List<Ticket> tickets, {
    DateTime? desde,
    DateTime? hasta,
    required DashboardPeriod period,
    int? idDepartamento,
    String? departamentoNombre,
    List<ExternalEscalation> escalaciones = const [],
  }) {
    final sinRango = desde == null || hasta == null || period.esEnVivo;
    final enRango = sinRango
        ? tickets
        : tickets.where((ticket) {
            final fecha = _fecha(ticket.fechaCreacion);
            if (fecha == null) return false;
            return !fecha.isBefore(desde) && !fecha.isAfter(hasta);
          }).toList();
    final scoped = (idDepartamento == null && departamentoNombre == null)
        ? enRango
        : enRango.where((ticket) {
            if (idDepartamento != null) {
              return ticket.idDepartamento == idDepartamento;
            }
            return ticket.nombreDepartamento == departamentoNombre;
          }).toList();

    final activos = scoped.where(_esActivo).toList();
    final resueltos = scoped.where(_esResuelto).toList();
    final minutosResolucion = scoped
        .map(_minutosResolucion)
        .whereType<double>()
        .toList();
    final minutosPrimeraRespuesta = scoped
        .map(_minutosPrimeraRespuesta)
        .whereType<double>()
        .toList();
    final idsVisibles = scoped.map((ticket) => ticket.idTicket).toSet();
    final escalacionesVisibles = escalaciones.where((escalacion) {
      if (!idsVisibles.contains(escalacion.idTicket)) return false;
      if (sinRango) return true;
      final fecha = _parseHonduras(escalacion.fechaEscalacionIso);
      if (fecha == null) return false;
      return !fecha.isBefore(desde) && !fecha.isAfter(hasta);
    }).toList();
    final minutosExternos = escalacionesVisibles
        .where((escalacion) => escalacion.fechaRetornoIso != null)
        .map(
          (escalacion) => _minutesBetween(
            escalacion.fechaEscalacionIso,
            escalacion.fechaRetornoIso,
          ),
        )
        .whereType<double>()
        .toList();
    final criticos = activos.where(_esCritico).toList();
    criticos.sort((a, b) {
      final prioridad = _prioridadPeso(
        b.prioridad,
      ).compareTo(_prioridadPeso(a.prioridad));
      if (prioridad != 0) return prioridad;
      final fa =
          _fecha(a.fechaCreacion) ?? DateTime.fromMillisecondsSinceEpoch(0);
      final fb =
          _fecha(b.fechaCreacion) ?? DateTime.fromMillisecondsSinceEpoch(0);
      return fa.compareTo(fb);
    });

    return DashboardSnapshot(
      desde: desde,
      hasta: hasta,
      period: period,
      idDepartamento: idDepartamento,
      departamentoNombre: departamentoNombre,
      kpis: DashboardKpis(
        pendientes: activos.length,
        sinAsignar: activos
            .where((ticket) => ticket.idTecnicoAsignado == null)
            .length,
        promedioResolucionMinutos: _average(minutosResolucion),
        promedioPrimeraRespuestaMinutos: _average(minutosPrimeraRespuesta),
        promedioMinutosExterno: _average(minutosExternos),
        muestrasExternas: minutosExternos.length,
        tasaResolucion: scoped.isEmpty
            ? 0
            : resueltos.length * 100 / scoped.length,
        criticosActivos: criticos.length,
        resueltos: resueltos.length,
        total: scoped.length,
      ),
      tendencia: _buildTrend(scoped, period, desde, hasta),
      porDepartamento: _countBy(scoped, (ticket) => ticket.nombreDepartamento),
      tecnicos: _buildTechnicians(scoped),
      topEquipos: _buildTopEquipment(scoped),
      alertas: [
        for (final ticket in criticos.take(3))
          DashboardAlert(
            folio: ticket.folio,
            asunto: ticket.asunto,
            prioridad: ticket.prioridad,
            estado: ticket.estado,
            departamento: ticket.nombreDepartamento,
          ),
      ],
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

  static bool _esActivo(Ticket ticket) =>
      ticket.estado == 'ABIERTO' ||
      ticket.estado == 'ASIGNADO' ||
      ticket.estado == 'EN_PROCESO';

  static bool _esResuelto(Ticket ticket) =>
      ticket.estado == 'RESUELTO' || ticket.estado == 'CERRADO';

  static bool _esCritico(Ticket ticket) =>
      ticket.prioridad == 'CRITICA' || ticket.prioridad == 'ALTA';

  static int _prioridadPeso(String prioridad) =>
      prioridad == 'CRITICA' ? 2 : (prioridad == 'ALTA' ? 1 : 0);

  static DateTime? _fecha(String? value) => _parseHonduras(value);

  static const _meses = [
    'Ene',
    'Feb',
    'Mar',
    'Abr',
    'May',
    'Jun',
    'Jul',
    'Ago',
    'Sep',
    'Oct',
    'Nov',
    'Dic',
  ];

  static List<DashboardTrendPoint> _buildTrend(
    List<Ticket> tickets,
    DashboardPeriod period,
    DateTime? desde,
    DateTime? hasta,
  ) {
    final keys = <DateTime>[];
    final labels = <String>[];
    final historico = period.esEnVivo || desde == null || hasta == null;
    final anioReferencia = hasta?.year ?? DateTime.now().year;

    if (historico) {
      // Vista general: ultimos 12 meses, sin cortar las metricas por fecha.
      final referencia = hasta ?? DateTime.now();
      for (var i = 11; i >= 0; i--) {
        final mes = DateTime(referencia.year, referencia.month - i);
        keys.add(mes);
        labels.add(_meses[mes.month - 1]);
      }
    } else {
      // Los rangos rapidos (Hoy, 7 dias, este mes o este ano) se resumen en
      // los 12 meses del ano de referencia: nunca se muestran dias sueltos.
      for (var mes = 1; mes <= 12; mes++) {
        keys.add(DateTime(anioReferencia, mes));
        labels.add(_meses[mes - 1]);
      }
    }

    final creados = <int, int>{for (var i = 0; i < keys.length; i++) i: 0};
    final resueltos = <int, int>{for (var i = 0; i < keys.length; i++) i: 0};

    int? bucketOf(DateTime? fecha) {
      if (fecha == null) return null;
      final key = historico
          ? DateTime(fecha.year, fecha.month)
          : DateTime(anioReferencia, fecha.month);
      for (var i = 0; i < keys.length; i++) {
        if (keys[i] == key) return i;
      }
      return null;
    }

    for (final ticket in tickets) {
      final creacion = bucketOf(_fecha(ticket.fechaCreacion));
      if (creacion != null) creados[creacion] = creados[creacion]! + 1;

      final fechaResolucion = _fecha(ticket.fechaResolucion);
      final resolucion = bucketOf(fechaResolucion);
      if (resolucion != null && _esResuelto(ticket)) {
        resueltos[resolucion] = resueltos[resolucion]! + 1;
      }
    }

    return [
      for (var i = 0; i < keys.length; i++)
        DashboardTrendPoint(
          label: labels[i],
          creados: creados[i]!,
          resueltos: resueltos[i]!,
        ),
    ];
  }

  static List<DashboardDepartmentItem> _countBy(
    List<Ticket> tickets,
    String Function(Ticket) keyOf,
  ) {
    final counts = <String, int>{};
    for (final ticket in tickets) {
      final key = keyOf(ticket).trim().isEmpty
          ? 'Sin departamento'
          : keyOf(ticket);
      counts[key] = (counts[key] ?? 0) + 1;
    }
    final items = counts.entries
        .map(
          (entry) =>
              DashboardDepartmentItem(nombre: entry.key, total: entry.value),
        )
        .toList();
    items.sort((a, b) {
      final comparator = b.total.compareTo(a.total);
      return comparator != 0 ? comparator : a.nombre.compareTo(b.nombre);
    });
    return items;
  }

  static List<DashboardTechnicianItem> _buildTechnicians(List<Ticket> tickets) {
    final groups = <int, List<Ticket>>{};
    for (final ticket in tickets) {
      final id = ticket.idTecnicoAsignado;
      if (id == null) continue;
      groups.putIfAbsent(id, () => []).add(ticket);
    }
    final items = groups.entries.map((entry) {
      final nombre = entry.value
          .map((ticket) => ticket.tecnico?.trim() ?? '')
          .firstWhere(
            (value) => value.isNotEmpty,
            orElse: () => 'Técnico ${entry.key}',
          );
      return DashboardTechnicianItem(
        nombre: nombre,
        asignados: entry.value.length,
        resueltos: entry.value.where(_esResuelto).length,
      );
    }).toList();
    items.sort((a, b) {
      final comparator = b.asignados.compareTo(a.asignados);
      return comparator != 0 ? comparator : a.nombre.compareTo(b.nombre);
    });
    return items.take(6).toList();
  }

  static List<DashboardEquipmentItem> _buildTopEquipment(List<Ticket> tickets) {
    final groups = <int, List<Ticket>>{};
    for (final ticket in tickets) {
      groups.putIfAbsent(ticket.idEquipo, () => []).add(ticket);
    }
    final items = groups.entries.map((entry) {
      final first = entry.value.first;
      return DashboardEquipmentItem(
        codigo: first.codigoActivo,
        nombre: first.nombreEquipo,
        departamento: first.nombreDepartamento,
        total: entry.value.length,
        abiertos: entry.value.where(_esActivo).length,
      );
    }).toList();
    items.sort((a, b) {
      final comparator = b.total.compareTo(a.total);
      return comparator != 0 ? comparator : a.nombre.compareTo(b.nombre);
    });
    return items.take(5).toList();
  }
}
