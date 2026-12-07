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
    required this.tasaResolucion,
    required this.criticosActivos,
    required this.resueltos,
    required this.total,
  });

  final int pendientes;
  final int sinAsignar;
  final double? promedioResolucionMinutos;
  final double tasaResolucion;
  final int criticosActivos;
  final int resueltos;
  final int total;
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
  }) {
    final sinRango = desde == null || hasta == null || period.esEnVivo;
    final enRango = sinRango
        ? tickets
        : tickets.where((ticket) {
            final fecha = _fecha(ticket.fechaCreacion);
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
    final conTiempo = resueltos
        .where((ticket) => ticket.minutosResolucion != null)
        .toList();
    final promedio = conTiempo.isEmpty
        ? null
        : conTiempo
                  .map((ticket) => ticket.minutosResolucion!)
                  .reduce((a, b) => a + b) /
              conTiempo.length;
    final criticos = activos.where(_esCritico).toList();
    criticos.sort((a, b) {
      final prioridad = _prioridadPeso(b.prioridad)
          .compareTo(_prioridadPeso(a.prioridad));
      if (prioridad != 0) return prioridad;
      return _fecha(a.fechaCreacion).compareTo(_fecha(b.fechaCreacion));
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
        promedioResolucionMinutos: promedio,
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

  static DateTime _fecha(String value) =>
      DateTime.tryParse(value)?.toLocal() ??
      DateTime.fromMillisecondsSinceEpoch(0);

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

    if (period.esEnVivo || desde == null || hasta == null) {
      // Vista general: ultimos 12 meses, sin cortar las metricas por fecha.
      final referencia = hasta ?? DateTime.now();
      for (var i = 11; i >= 0; i--) {
        final mes = DateTime(referencia.year, referencia.month - i);
        keys.add(mes);
        labels.add(_meses[mes.month - 1]);
      }
    } else if (period == DashboardPeriod.hoy) {
      for (var hora = 0; hora < 24; hora++) {
        keys.add(DateTime(hasta.year, hasta.month, hasta.day, hora));
        labels.add('${hora.toString().padLeft(2, '0')}:00');
      }
    } else if (period == DashboardPeriod.esteAnio) {
      for (var mes = 1; mes <= 12; mes++) {
        keys.add(DateTime(hasta.year, mes));
        labels.add(_meses[mes - 1]);
      }
    } else {
      var dia = DateTime(desde.year, desde.month, desde.day);
      final fin = DateTime(hasta.year, hasta.month, hasta.day);
      while (!dia.isAfter(fin)) {
        keys.add(dia);
        labels.add('${dia.day}/${dia.month}');
        dia = dia.add(const Duration(days: 1));
      }
    }

    final creados = <int, int>{for (var i = 0; i < keys.length; i++) i: 0};
    final resueltos = <int, int>{for (var i = 0; i < keys.length; i++) i: 0};

    int? bucketOf(DateTime fecha) {
      DateTime key;
      if (period.esEnVivo || desde == null || hasta == null) {
        key = DateTime(fecha.year, fecha.month);
      } else if (period == DashboardPeriod.hoy) {
        key = DateTime(fecha.year, fecha.month, fecha.day, fecha.hour);
      } else if (period == DashboardPeriod.esteAnio) {
        key = DateTime(fecha.year, fecha.month);
      } else {
        key = DateTime(fecha.year, fecha.month, fecha.day);
      }
      for (var i = 0; i < keys.length; i++) {
        if (keys[i] == key) return i;
      }
      return null;
    }

    for (final ticket in tickets) {
      final creacion = bucketOf(_fecha(ticket.fechaCreacion));
      if (creacion != null) creados[creacion] = creados[creacion]! + 1;

      final fechaResolucion = ticket.fechaResolucion;
      if (fechaResolucion != null) {
        final resolucion = bucketOf(_fecha(fechaResolucion));
        if (resolucion != null && _esResuelto(ticket)) {
          resueltos[resolucion] = resueltos[resolucion]! + 1;
        }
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
