import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/ticket_catalog.dart';
import '../../../../core/models/upload_file.dart';
import '../../../../core/providers/catalogs_provider.dart';
import '../../../../core/services/photo_picker_service.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../assets/domain/entities/equipo.dart';
import '../../../assets/presentation/providers/assets_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/presentation/widgets/notifications_bell.dart';
import '../providers/tickets_provider.dart';
import '../widgets/system_activity_banner.dart';

class CreateTicketPage extends ConsumerStatefulWidget {
  const CreateTicketPage({super.key});

  @override
  ConsumerState<CreateTicketPage> createState() => _CreateTicketPageState();
}

class _CreateTicketPageState extends ConsumerState<CreateTicketPage> {
  final _formKey = GlobalKey<FormState>();
  final _asuntoController = TextEditingController();
  final _descripcionController = TextEditingController();
  final _comoOcurrioController = TextEditingController();
  final _photoPicker = PhotoPickerService();

  final _equipoController = TextEditingController();
  final _equipoFocusNode = FocusNode();
  final _equipoFieldKey = GlobalKey<FormFieldState<Equipo>>();

  int? _idEquipo;
  Equipo? _equipoSeleccionado;
  int? _idCategoria;
  String? _prioridad;
  UploadFile? _imagen;
  String? _imagenNombre;
  bool _enviando = false;

  String? _selectedPrioridad() {
    final catalog = ref.read(ticketCatalogProvider).value;
    final opciones = catalog?.activePrioridades ?? const <CatalogOption>[];
    if (_prioridad != null && opciones.any((item) => item.clave == _prioridad)) {
      return _prioridad;
    }
    return catalog?.clavePrioridadPredeterminada;
  }

  static String _equipoLabel(Equipo equipo) =>
      '${equipo.codigoActivo} · ${equipo.nombreEquipo}';

  static String _normalizar(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[áàäâ]'), 'a')
      .replaceAll(RegExp(r'[éèëê]'), 'e')
      .replaceAll(RegExp(r'[íìïî]'), 'i')
      .replaceAll(RegExp(r'[óòöô]'), 'o')
      .replaceAll(RegExp(r'[úùüû]'), 'u')
      .replaceAll(RegExp(r'ñ'), 'n');

  @override
  void initState() {
    super.initState();
    _equipoController.addListener(_onEquipoTextChanged);
  }

  void _onEquipoTextChanged() {
    final seleccion = _equipoSeleccionado;
    if (seleccion == null ||
        _equipoController.text == _equipoLabel(seleccion)) {
      return;
    }
    setState(() {
      _equipoSeleccionado = null;
      _idEquipo = null;
    });
    _equipoFieldKey.currentState?.didChange(null);
  }

  void _onEquipoSelected(Equipo equipo) {
    _equipoSeleccionado = equipo;
    _idEquipo = equipo.idEquipo;
    _equipoFieldKey.currentState?.didChange(equipo);
  }

  Iterable<Equipo> _filterEquipos(
    Iterable<Equipo> equipos,
    TextEditingValue value,
  ) {
    final query = _normalizar(value.text.trim());
    if (query.isEmpty) return equipos;

    return equipos.where(
      (equipo) => [
        equipo.codigoActivo,
        equipo.nombreEquipo,
        equipo.departamento,
      ].any((campo) => _normalizar(campo).contains(query)),
    );
  }

  @override
  void dispose() {
    _equipoController.removeListener(_onEquipoTextChanged);
    _equipoController.dispose();
    _equipoFocusNode.dispose();
    _asuntoController.dispose();
    _descripcionController.dispose();
    _comoOcurrioController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(PhotoSource source) async {
    try {
      final imagen = await _photoPicker.pick(source);
      if (imagen == null || !mounted) return;
      setState(() {
        _imagen = imagen;
        _imagenNombre = imagen.name;
      });
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        PhotoPickerService.errorMessage(error, source),
        error: true,
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_idEquipo == null) {
      showAppSnackBar(context, 'Selecciona el equipo afectado', error: true);
      return;
    }
    if (_idCategoria == null) {
      showAppSnackBar(
        context,
        'Selecciona la categoria del problema',
        error: true,
      );
      return;
    }

    setState(() => _enviando = true);
    try {
      final detail = await ref
          .read(ticketsRepositoryProvider)
          .create(
            idEquipo: _idEquipo!,
            idCategoria: _idCategoria!,
            asunto: _asuntoController.text.trim(),
            descripcionProblema: _descripcionController.text.trim(),
            prioridad: _selectedPrioridad() ?? '',
            comoOcurrio: _comoOcurrioController.text,
            imagen: _imagen,
          );
      ref.invalidate(ticketsProvider);
      ref.invalidate(ticketSummaryProvider);
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Ticket ${detail.ticket.folio} creado correctamente',
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final assets = ref.watch(equiposParaTicketProvider);
    final categorias = ref.watch(categoriasProvider);
    final prioridades =
        ref.watch(ticketCatalogProvider).value?.activePrioridades ??
        const <CatalogOption>[];
    final departamentos =
        ref.watch(departamentosProvider).value ?? const <Departamento>[];
    final user = ref.watch(authProvider).user;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nuevo ticket'),
        actions: const [NotificationsBell()],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Reportar una falla',
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user == null
                                ? 'Describe el problema con el mayor detalle posible.'
                                : '${user.nombreCompleto} · ${user.departamento}',
                            style: textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SystemActivityBanner(
                            administracion:
                                user != null &&
                                departamentos.any(
                                  (departamento) =>
                                      departamento.idDepartamento ==
                                          user.idDepartamento &&
                                      departamento.esAdministracion,
                                ),
                          ),
                          const SizedBox(height: 20),
                          assets.when(
                            loading: () => const LinearProgressIndicator(),
                            error: (error, _) => Text(
                              'No se pudieron cargar los equipos: $error',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                            data: (equipos) => FormField<Equipo>(
                              key: _equipoFieldKey,
                              initialValue: null,
                              validator: (_) => _idEquipo == null
                                  ? 'Selecciona un equipo de la lista'
                                  : null,
                              builder: (field) => Autocomplete<Equipo>(
                                displayStringForOption: _equipoLabel,
                                textEditingController: _equipoController,
                                focusNode: _equipoFocusNode,
                                optionsBuilder: (value) =>
                                    _filterEquipos(equipos, value),
                                onSelected: _onEquipoSelected,
                                fieldViewBuilder:
                                    (
                                      context,
                                      controller,
                                      focusNode,
                                      onFieldSubmitted,
                                    ) {
                                      return TextFormField(
                                        controller: controller,
                                        focusNode: focusNode,
                                        onFieldSubmitted: (_) =>
                                            onFieldSubmitted(),
                                        decoration: InputDecoration(
                                          labelText: 'Equipo afectado *',
                                          hintText:
                                              'Código, nombre o departamento',
                                          errorText: field.errorText,
                                        ),
                                      );
                                    },
                                optionsViewBuilder: (context, onSelected, options) {
                                  final lista = options.toList();
                                  return Align(
                                    alignment: Alignment.topLeft,
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxHeight: 260,
                                      ),
                                      child: Material(
                                        elevation: 4,
                                        borderRadius: BorderRadius.circular(12),
                                        clipBehavior: Clip.antiAlias,
                                        child: lista.isEmpty
                                            ? const Padding(
                                                padding: EdgeInsets.all(16),
                                                child: Text(
                                                  'No hay equipos que coincidan',
                                                ),
                                              )
                                            : ListView.separated(
                                                padding: EdgeInsets.zero,
                                                shrinkWrap: true,
                                                itemCount: lista.length,
                                                separatorBuilder: (_, _) =>
                                                    const Divider(height: 1),
                                                itemBuilder: (context, index) {
                                                  final equipo = lista[index];
                                                  return ListTile(
                                                    dense: true,
                                                    title: Text(
                                                      _equipoLabel(equipo),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                    subtitle:
                                                        equipo
                                                            .departamento
                                                            .isEmpty
                                                        ? null
                                                        : Text(
                                                            equipo.departamento,
                                                          ),
                                                    onTap: () =>
                                                        onSelected(equipo),
                                                  );
                                                },
                                              ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          categorias.when(
                            loading: () => const LinearProgressIndicator(),
                            error: (error, _) => Text(
                              'No se pudieron cargar las categorias: $error',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                            data: (items) => DropdownButtonFormField<int>(
                              initialValue: _idCategoria,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Categoria del problema *',
                              ),
                              items: items
                                  .map(
                                    (categoria) => DropdownMenuItem(
                                      value: categoria.idCategoria,
                                      child: Text(
                                        categoria.nombreCategoria,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) =>
                                  setState(() => _idCategoria = value),
                              validator: (value) => value == null
                                  ? 'Selecciona una categoria'
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String?>(
                            initialValue: _selectedPrioridad(),
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Prioridad *',
                            ),
                            items: [
                              for (final opcion in prioridades)
                                DropdownMenuItem<String?>(
                                  value: opcion.clave,
                                  child: Text(
                                    opcion.etiqueta,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (value) =>
                                setState(() => _prioridad = value),
                            validator: (value) =>
                                value == null ? 'Requerido' : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextFormField(
                            controller: _asuntoController,
                            textCapitalization: TextCapitalization.sentences,
                            maxLength: 150,
                            decoration: const InputDecoration(
                              labelText: 'Asunto *',
                              hintText: 'Ej. PC de empaque sin acceso a la red',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().length < 5) {
                                return 'Describe el asunto (minimo 5 caracteres)';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _descripcionController,
                            textCapitalization: TextCapitalization.sentences,
                            minLines: 4,
                            maxLines: 8,
                            maxLength: 2000,
                            decoration: const InputDecoration(
                              labelText: 'Descripcion del problema *',
                              hintText:
                                  'Que ocurre, desde cuando, a quien afecta...',
                              alignLabelWithHint: true,
                            ),
                            validator: (value) {
                              if (value == null || value.trim().length < 10) {
                                return 'Describe el problema (minimo 10 caracteres)';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _comoOcurrioController,
                            textCapitalization: TextCapitalization.sentences,
                            minLines: 2,
                            maxLines: 4,
                            maxLength: 1000,
                            decoration: const InputDecoration(
                              labelText: '¿Como ocurrio? (opcional)',
                              hintText:
                                  'Acciones previas, cambios recientes...',
                              alignLabelWithHint: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Evidencia fotografica',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Adjunta una foto del equipo o del error (JPG, PNG o WEBP, max 5 MB).',
                            style: textTheme.bodySmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (_imagenNombre != null)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.image_outlined),
                              title: Text(
                                _imagenNombre!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: IconButton(
                                tooltip: 'Quitar',
                                onPressed: () => setState(() {
                                  _imagen = null;
                                  _imagenNombre = null;
                                }),
                                icon: const Icon(Icons.delete_outline_rounded),
                              ),
                            ),
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () =>
                                    _pickImage(PhotoSource.gallery),
                                icon: const Icon(Icons.photo_library_outlined),
                                label: const Text('Seleccionar de galeria'),
                              ),
                              if (PhotoPickerService.supportsCamera)
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      _pickImage(PhotoSource.camera),
                                  icon: const Icon(Icons.photo_camera_outlined),
                                  label: const Text('Tomar foto con camara'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _enviando ? null : _submit,
                    icon: _enviando
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded),
                    label: Text(
                      _enviando ? 'Creando ticket...' : 'Crear ticket',
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
