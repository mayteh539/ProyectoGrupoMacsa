/// Opcion de catalogo identificada por un codigo estable (clave).
class CatalogOption {
  const CatalogOption({
    required this.clave,
    required this.etiqueta,
    this.color,
    this.orden = 0,
    this.activo = true,
    this.predeterminada = false,
  });

  final String clave;
  final String etiqueta;
  final String? color;
  final int orden;
  final bool activo;
  final bool predeterminada;

  factory CatalogOption.fromJson(Map<String, dynamic> json) {
    return CatalogOption(
      clave: '${json['clave'] ?? ''}',
      etiqueta: '${json['etiqueta'] ?? json['clave'] ?? ''}',
      color: json['color'] as String?,
      orden: (json['orden'] as num?)?.toInt() ?? 0,
      activo: json['activo'] as bool? ?? true,
      predeterminada: json['es_predeterminada'] as bool? ?? false,
    );
  }
}

/// Opcion de catalogo con identificador numerico.
class NamedCatalogOption {
  const NamedCatalogOption({
    required this.id,
    required this.nombre,
    this.orden = 0,
    this.activo = true,
  });

  final int id;
  final String nombre;
  final int orden;
  final bool activo;

  factory NamedCatalogOption.fromJson(Map<String, dynamic> json) {
    return NamedCatalogOption(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nombre: '${json['nombre'] ?? ''}',
      orden: (json['orden'] as num?)?.toInt() ?? 0,
      activo: json['activo'] as bool? ?? true,
    );
  }
}

/// Catalogos del modulo de tickets, servidos por GET /api/catalogos/tickets.
class TicketCatalog {
  const TicketCatalog({
    required this.estados,
    required this.prioridades,
    required this.categoriasEquipo,
    required this.estadosOperativos,
    required this.roles,
  });

  final List<CatalogOption> estados;
  final List<CatalogOption> prioridades;
  final List<NamedCatalogOption> categoriasEquipo;
  final List<CatalogOption> estadosOperativos;
  final List<CatalogOption> roles;

  factory TicketCatalog.fromJson(Map<String, dynamic> json) {
    return TicketCatalog(
      estados: _options(json['estados']),
      prioridades: _options(json['prioridades']),
      categoriasEquipo: _named(json['categoriasEquipo']),
      estadosOperativos: _options(json['estadosOperativos']),
      roles: _roles(json['roles']),
    );
  }

  static List<CatalogOption> _options(Object? value) =>
      (value as List? ?? const [])
          .whereType<Map>()
          .map(
            (item) => CatalogOption.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();

  static List<NamedCatalogOption> _named(Object? value) =>
      (value as List? ?? const [])
          .whereType<Map>()
          .map(
            (item) =>
                NamedCatalogOption.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();

  static List<CatalogOption> _roles(Object? value) =>
      (value as List? ?? const [])
          .whereType<Map>()
          .map(
            (item) => CatalogOption(
              clave: '${item['clave'] ?? ''}',
              etiqueta: '${item['etiqueta'] ?? item['clave'] ?? ''}',
            ),
          )
          .toList();

  List<CatalogOption> get activeEstados =>
      estados.where((item) => item.activo).toList();

  List<CatalogOption> get activePrioridades =>
      prioridades.where((item) => item.activo).toList();

  List<NamedCatalogOption> get activeCategoriasEquipo =>
      categoriasEquipo.where((item) => item.activo).toList();

  String labelForEstado(String clave) => _label(estados, clave);

  String labelForPrioridad(String clave) => _label(prioridades, clave);

  String? colorForEstado(String clave) => _color(estados, clave);

  String? colorForPrioridad(String clave) => _color(prioridades, clave);

  String? get clavePrioridadPredeterminada {
    final predeterminada = activePrioridades
        .where((item) => item.predeterminada)
        .map((item) => item.clave)
        .firstOrNull;
    return predeterminada ?? activePrioridades.firstOrNull?.clave;
  }

  static String _label(List<CatalogOption> options, String clave) =>
      options
          .where((item) => item.clave == clave)
          .map((item) => item.etiqueta)
          .firstOrNull ??
      clave;

  static String? _color(List<CatalogOption> options, String clave) => options
      .where((item) => item.clave == clave)
      .map((item) => item.color)
      .firstOrNull;
}
