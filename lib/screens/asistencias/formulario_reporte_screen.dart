import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/asistencia_model.dart';
import '../../models/grupo_model.dart';
import '../../models/miembro_model.dart';
import '../../models/red_model.dart';
import '../../models/usuario_iglesia_model.dart';
import '../../services/firestore_service.dart';
import '../../services/iglesia_service.dart';
import '../../services/roles_service.dart';
import '../../theme/app_theme.dart';

class FormularioReporteScreen extends StatefulWidget {
  final ReporteReunion? reporteExistente;
  final Grupo? grupoPreseleccionado;
  final Red? redPreseleccionada;
  final String? tipoReunionInicial;

  const FormularioReporteScreen({
    super.key,
    this.reporteExistente,
    this.grupoPreseleccionado,
    this.redPreseleccionada,
    this.tipoReunionInicial,
  });

  @override
  State<FormularioReporteScreen> createState() =>
      _FormularioReporteScreenState();
}

class _FormularioReporteScreenState extends State<FormularioReporteScreen> {
  final _firestoreService = FirestoreService();
  final _iglesiaService = IglesiaService();
  final _rolesService = RolesService();

  final _formKey = GlobalKey<FormState>();
  final _tituloCtrl = TextEditingController();
  final _notasVisitantesCtrl = TextEditingController();
  final _observacionesCtrl = TextEditingController();

  String _tipoReunion = TipoReunion.sinaiEnCasa;
  DateTime _fecha = DateTime.now();
  Grupo? _grupoSeleccionado;
  List<Grupo> _todosGrupos = [];
  bool _cargandoGrupos = true;

  // Mapa de asistencias: miembroId -> ItemAsistencia
  final Map<String, ItemAsistencia> _asistenciasMap = {};
  List<Miembro> _miembrosParaListar = [];
  bool _cargandoMiembros = false;
  String _modoPredeterminado = EstadoAsistencia.ausente; // Por defecto ausente al tomar asistencia

  int _totalVisitantes = 0;
  bool _guardando = false;
  UsuarioIglesia? _usuarioActual;

  @override
  void initState() {
    super.initState();
    _cargarUsuarioYDatos();
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _notasVisitantesCtrl.dispose();
    _observacionesCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarUsuarioYDatos() async {
    try {
      final u = await _iglesiaService.getUsuario();
      if (u?.iglesiaId != null) {
        final actual = await _rolesService.getUsuarioActual(u!.iglesiaId!);
        if (mounted) setState(() => _usuarioActual = actual);
      }

      // Cargar grupos para el selector
      final gruposSnapshot = await _firestoreService.getGrupos().first;
      if (!mounted) return;

      setState(() {
        _todosGrupos = gruposSnapshot;
        _cargandoGrupos = false;
      });

      if (widget.reporteExistente != null) {
        final rep = widget.reporteExistente!;
        _tipoReunion = rep.tipo;
        _tituloCtrl.text = rep.titulo;
        _fecha = rep.fecha;
        _totalVisitantes = rep.totalVisitantes;
        _notasVisitantesCtrl.text = rep.notasVisitantes ?? '';
        _observacionesCtrl.text = rep.observaciones ?? '';

        if (rep.grupoId != null) {
          _grupoSeleccionado = _todosGrupos.firstWhere(
            (g) => g.id == rep.grupoId,
            orElse: () => Grupo(
              id: rep.grupoId,
              nombre: rep.grupoNombre ?? 'Célula',
              direccion: '',
              hora: '',
              estado: 'Activo',
              lideresLineaIds: [],
              lideresLineaNombres: [],
              lideresCedulaIds: [],
              lideresCedulaNombres: [],
              miembrosIds: [],
              miembrosNombres: [],
              fechaCreacion: DateTime.now(),
            ),
          );
        }

        for (final item in rep.asistencias) {
          _asistenciasMap[item.miembroId] = item;
        }

        await _cargarMiembrosDeGrupo();
      } else {
        // Nuevo reporte
        if (widget.tipoReunionInicial != null) {
          _tipoReunion = widget.tipoReunionInicial!;
        } else if (widget.redPreseleccionada != null) {
          if (widget.redPreseleccionada!.tipo == 'Niños') {
            _tipoReunion = TipoReunion.sinaiKids;
          } else if (widget.redPreseleccionada!.tipo == 'Jóvenes') {
            _tipoReunion = TipoReunion.redJovenes;
          } else if (widget.redPreseleccionada!.tipo == 'Hombres') {
            _tipoReunion = TipoReunion.redHombres;
          } else if (widget.redPreseleccionada!.tipo == 'Mujeres') {
            _tipoReunion = TipoReunion.redMujeres;
          }
        }

        if (widget.grupoPreseleccionado != null) {
          _grupoSeleccionado = widget.grupoPreseleccionado;
        } else if (_todosGrupos.isNotEmpty) {
          // Si el usuario es Líder de Célula, autoseleccionar su célula
          final celulaPropia = _todosGrupos.where((g) =>
              _usuarioActual != null &&
              g.lideresCedulaIds.contains(_usuarioActual!.uid));
          if (celulaPropia.isNotEmpty) {
            _grupoSeleccionado = celulaPropia.first;
          } else {
            _grupoSeleccionado = _todosGrupos.first;
          }
        }

        _actualizarTituloAutomatico();
        await _cargarMiembrosDeGrupo();
      }
    } catch (_) {
      if (mounted) setState(() => _cargandoGrupos = false);
    }
  }

  void _actualizarTituloAutomatico() {
    if (_tipoReunion == TipoReunion.sinaiEnCasa) {
      final nombreGrupo = _grupoSeleccionado?.nombre ?? 'Célula';
      _tituloCtrl.text =
          '$nombreGrupo - ${DateFormat('dd MMM yyyy').format(_fecha)}';
    } else {
      _tituloCtrl.text =
          '${TipoReunion.nombre(_tipoReunion)} - ${DateFormat('dd MMM yyyy').format(_fecha)}';
    }
  }

  Future<void> _cargarMiembrosDeGrupo() async {
    setState(() => _cargandoMiembros = true);

    try {
      final todosMiembros = await _firestoreService.getMiembros().first;
      if (!mounted) return;

      List<Miembro> filtrados = [];
      if (_tipoReunion == TipoReunion.sinaiEnCasa &&
          _grupoSeleccionado != null &&
          _grupoSeleccionado!.id != null) {
        // Filtrar miembros pertenecientes a esta célula
        final idsEnGrupo = _grupoSeleccionado!.miembrosIds;
        filtrados = todosMiembros
            .where((m) =>
                m.id != null &&
                (idsEnGrupo.contains(m.id) ||
                    m.grupoId == _grupoSeleccionado!.id))
            .toList();
      } else if (widget.redPreseleccionada != null) {
        // Filtrar miembros pertenecientes a esta red
        final red = widget.redPreseleccionada!;
        filtrados = todosMiembros
            .where((m) =>
                m.estado == 'Activo' &&
                (red.miembrosIds.contains(m.id) ||
                    m.redesIds.contains(red.id) ||
                    m.redesNombres.contains(red.nombre)))
            .toList();
        if (filtrados.isEmpty) {
          filtrados = todosMiembros.where((m) => m.estado == 'Activo').toList();
        }
      } else if (_tipoReunion == TipoReunion.sinaiKids) {
        // Filtrar automáticamente niños inscritos en la red Sinaí Kids
        filtrados = todosMiembros
            .where((m) =>
                m.estado == 'Activo' &&
                m.redesNombres.any((r) =>
                    r.toLowerCase().contains('niño') ||
                    r.toLowerCase().contains('kid')))
            .toList();
        if (filtrados.isEmpty) {
          filtrados = todosMiembros.where((m) => m.estado == 'Activo').toList();
        }
      } else {
        // Para cultos o reuniones generales, listar todos los miembros activos
        filtrados = todosMiembros.where((m) => m.estado == 'Activo').toList();
      }

      // Inicializar items de asistencia si no existen
      for (final m in filtrados) {
        if (m.id != null && !_asistenciasMap.containsKey(m.id)) {
          _asistenciasMap[m.id!] = ItemAsistencia(
            miembroId: m.id!,
            nombreCompleto: m.nombreCompleto,
            estado: _modoPredeterminado,
          );
        }
      }

      setState(() {
        _miembrosParaListar = filtrados;
        _cargandoMiembros = false;
      });
    } catch (_) {
      if (mounted) setState(() => _cargandoMiembros = false);
    }
  }

  int get _conteoPresentes =>
      _asistenciasMap.values.where((a) => a.esPresente).length;

  int get _conteoAusentes =>
      _asistenciasMap.values.where((a) => a.esAusente).length;

  int get _conteoJustificados =>
      _asistenciasMap.values.where((a) => a.esJustificado).length;

  void _marcarTodos(String nuevoEstado) {
    setState(() {
      _modoPredeterminado = nuevoEstado;
      for (final m in _miembrosParaListar) {
        if (m.id != null) {
          final itemPrev = _asistenciasMap[m.id!];
          _asistenciasMap[m.id!] = ItemAsistencia(
            miembroId: m.id!,
            nombreCompleto: m.nombreCompleto,
            estado: nuevoEstado,
            nota: itemPrev?.nota,
          );
        }
      }
    });
  }

  void _cambiarEstadoAsistencia(String miembroId, String nuevoEstado) {
    final item = _asistenciasMap[miembroId];
    if (item != null) {
      setState(() {
        _asistenciasMap[miembroId] = ItemAsistencia(
          miembroId: item.miembroId,
          nombreCompleto: item.nombreCompleto,
          estado: nuevoEstado,
          nota: item.nota,
        );
      });
    }
  }

  Future<void> _guardarReporte({bool enviarDirecto = true}) async {
    if (!_formKey.currentState!.validate()) return;
    if (_miembrosParaListar.isEmpty && _totalVisitantes == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay personas asignadas ni visitantes en este reporte'),
          backgroundColor: AppColors.advertencia,
        ),
      );
      return;
    }

    setState(() => _guardando = true);

    final nivelUsuario = _usuarioActual?.nivelRol ?? 5;
    // Si es Nivel 5 (Líder Célula), se envía a Líder de Línea
    // Si es Nivel 4 (Líder Línea), se considera verificado
    // Si es Nivel 1, 2 o 3 (Pastor/Líder Principal), se aprueba directamente
    final String estadoFinal;
    if (!enviarDirecto) {
      estadoFinal = EstadoReporte.borrador;
    } else if (nivelUsuario <= 3) {
      estadoFinal = EstadoReporte.aprobadoPastoral;
    } else if (nivelUsuario == 4) {
      estadoFinal = EstadoReporte.verificadoPorLinea;
    } else {
      estadoFinal = EstadoReporte.enviadoALinea;
    }

    final reporte = ReporteReunion(
      id: widget.reporteExistente?.id,
      tipo: _tipoReunion,
      titulo: _tituloCtrl.text.trim(),
      fecha: _fecha,
      grupoId: _grupoSeleccionado?.id,
      grupoNombre: _grupoSeleccionado?.nombre,
      redId: widget.redPreseleccionada?.id ?? _grupoSeleccionado?.redId,
      redNombre: widget.redPreseleccionada?.nombre ?? _grupoSeleccionado?.redNombre,
      liderLineaId: _grupoSeleccionado?.lideresLineaIds.isNotEmpty == true
          ? _grupoSeleccionado!.lideresLineaIds.first
          : null,
      liderLineaNombre: _grupoSeleccionado?.lideresLineaNombres.isNotEmpty == true
          ? _grupoSeleccionado!.lideresLineaNombres.first
          : null,
      creadoPorId: widget.reporteExistente?.creadoPorId ??
          _usuarioActual?.uid ??
          '',
      creadoPorNombre: widget.reporteExistente?.creadoPorNombre ??
          _usuarioActual?.nombreCompleto ??
          'Líder',
      estado: estadoFinal,
      asistencias: _asistenciasMap.values.toList(),
      totalPresentes: _conteoPresentes,
      totalAusentes: _conteoAusentes + _conteoJustificados,
      totalVisitantes: _totalVisitantes,
      notasVisitantes: _notasVisitantesCtrl.text.trim().isEmpty
          ? null
          : _notasVisitantesCtrl.text.trim(),
      observaciones: _observacionesCtrl.text.trim().isEmpty
          ? null
          : _observacionesCtrl.text.trim(),
      fechaCreacion: widget.reporteExistente?.fechaCreacion ?? DateTime.now(),
      fechaUltimaModificacion: DateTime.now(),
    );

    final String? error;
    if (widget.reporteExistente == null) {
      error = await _firestoreService.crearReporteReunion(reporte);
    } else {
      error = await _firestoreService.actualizarReporteReunion(reporte);
    }

    if (!mounted) return;
    setState(() => _guardando = false);

    if (error == null) {
      Navigator.pop(context);
      final mensajeExito = estadoFinal == EstadoReporte.enviadoALinea
          ? 'Reporte enviado a tu Líder de Línea para verificación'
          : estadoFinal == EstadoReporte.verificadoPorLinea
              ? 'Reporte verificado y enviado a Pastoral'
              : 'Reporte guardado y aprobado exitosamente';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(mensajeExito),
          backgroundColor: AppColors.exito,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al guardar reporte: $error'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondoPrincipal,
      appBar: AppBar(
        backgroundColor: AppColors.fondoPrincipal,
        title: Text(widget.reporteExistente != null
            ? 'Editar Reporte'
            : 'Tomar Asistencia y Reportar'),
        actions: [
          if (!_guardando)
            TextButton(
              onPressed: () => _guardarReporte(enviarDirecto: false),
              child: const Text('Borrador'),
            ),
        ],
      ),
      body: _cargandoGrupos
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.acento),
            )
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Selector de Tipo de Reunión
                    const Text(
                      'TIPO DE REUNIÓN',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textoSecundario,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.fondoTarjeta,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borde),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _tipoReunion,
                          isExpanded: true,
                          items: TipoReunion.todos.map((t) {
                            return DropdownMenuItem<String>(
                              value: t,
                              child: Row(
                                children: [
                                  Text(TipoReunion.icono(t),
                                      style: const TextStyle(fontSize: 16)),
                                  const SizedBox(width: 8),
                                  Text(
                                    TipoReunion.nombre(t),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: AppColors.textoPrimario,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _tipoReunion = val;
                                _actualizarTituloAutomatico();
                              });
                              _cargarMiembrosDeGrupo();
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 2. Selector de Célula (si es Sinaí en Casa)
                    if (_tipoReunion == TipoReunion.sinaiEnCasa) ...[
                      const Text(
                        'CÉLULA / GRUPO',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textoSecundario,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: AppColors.fondoTarjeta,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.borde),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<Grupo>(
                            value: _grupoSeleccionado,
                            isExpanded: true,
                            hint: const Text('Seleccionar Célula'),
                            items: _todosGrupos.map((g) {
                              return DropdownMenuItem<Grupo>(
                                value: g,
                                child: Text(
                                  '${g.nombre} (${g.redNombre ?? "Sin Red"})',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textoPrimario,
                                  ),
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _grupoSeleccionado = val;
                                  _actualizarTituloAutomatico();
                                });
                                _cargarMiembrosDeGrupo();
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // 3. Título y Fecha
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'FECHA DE REUNIÓN',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textoSecundario,
                                  letterSpacing: 1.1,
                                ),
                              ),
                              const SizedBox(height: 8),
                              GestureDetector(
                                onTap: () async {
                                  final pick = await showDatePicker(
                                    context: context,
                                    initialDate: _fecha,
                                    firstDate: DateTime(2024),
                                    lastDate: DateTime.now().add(
                                        const Duration(days: 7)),
                                  );
                                  if (pick != null) {
                                    setState(() {
                                      _fecha = pick;
                                      _actualizarTituloAutomatico();
                                    });
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: AppColors.fondoTarjeta,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: AppColors.borde),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.event,
                                          size: 18,
                                          color: AppColors.acento),
                                      const SizedBox(width: 8),
                                      Text(
                                        DateFormat('dd/MM/yyyy')
                                            .format(_fecha),
                                        style: const TextStyle(
                                          color: AppColors.textoPrimario,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // 4. Barra de Conteo en Vivo (KPIs)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.fondoTarjeta,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.borde),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _kpiContador(
                            'Presentes',
                            _conteoPresentes,
                            AppColors.exito,
                          ),
                          Container(
                              height: 30, width: 1, color: AppColors.borde),
                          _kpiContador(
                            'Ausentes',
                            _conteoAusentes,
                            AppColors.error,
                          ),
                          Container(
                              height: 30, width: 1, color: AppColors.borde),
                          _kpiContador(
                            'Visitantes',
                            _totalVisitantes,
                            const Color(0xFF6B5EFF),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // 5. Lista Nominal de Creyentes y Asistencia
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'LISTA DE ASISTENCIA (${_miembrosParaListar.length})',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textoSecundario,
                            letterSpacing: 1.1,
                          ),
                        ),
                        if (_miembrosParaListar.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: _conteoPresentes > 0
                                  ? AppColors.exito.withValues(alpha: 0.1)
                                  : AppColors.fondoInput,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '$_conteoPresentes presentes de ${_miembrosParaListar.length}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _conteoPresentes > 0
                                    ? AppColors.exito
                                    : AppColors.textoTerciario,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Barra de Acciones Globales Rápidas
                    if (_miembrosParaListar.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.fondoTarjeta,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.borde),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.flash_on_rounded,
                                    size: 15, color: AppColors.acento),
                                const SizedBox(width: 6),
                                const Text(
                                  'Ajuste rápido de toda la lista:',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textoPrimario,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _marcarTodos(
                                        EstadoAsistencia.ausente),
                                    icon: const Icon(
                                      Icons.highlight_off_rounded,
                                      size: 16,
                                      color: AppColors.error,
                                    ),
                                    label: const Text(
                                      'Todos No Asisten',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.error,
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      side: BorderSide(
                                        color: _conteoPresentes == 0 &&
                                                _conteoAusentes > 0
                                            ? AppColors.error
                                            : AppColors.borde,
                                        width: _conteoPresentes == 0 &&
                                                _conteoAusentes > 0
                                            ? 1.5
                                            : 1.0,
                                      ),
                                      backgroundColor: _conteoPresentes == 0 &&
                                              _conteoAusentes > 0
                                          ? AppColors.error
                                              .withValues(alpha: 0.08)
                                          : Colors.transparent,
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(10),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 8),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _marcarTodos(
                                        EstadoAsistencia.presente),
                                    icon: const Icon(
                                      Icons.check_circle_outline_rounded,
                                      size: 16,
                                      color: AppColors.exito,
                                    ),
                                    label: const Text(
                                      'Todos Asisten',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.exito,
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      side: BorderSide(
                                        color: _conteoAusentes == 0 &&
                                                _conteoPresentes > 0
                                            ? AppColors.exito
                                            : AppColors.borde,
                                        width: _conteoAusentes == 0 &&
                                                _conteoPresentes > 0
                                            ? 1.5
                                            : 1.0,
                                      ),
                                      backgroundColor: _conteoAusentes == 0 &&
                                              _conteoPresentes > 0
                                          ? AppColors.exito
                                              .withValues(alpha: 0.08)
                                          : Colors.transparent,
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(10),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 8),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    const SizedBox(height: 8),

                    if (_cargandoMiembros)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24.0),
                          child: CircularProgressIndicator(
                              color: AppColors.acento),
                        ),
                      )
                    else if (_miembrosParaListar.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.fondoTarjeta,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.borde),
                        ),
                        child: const Center(
                          child: Text(
                            'Esta célula no tiene creyentes asignados aún.',
                            style: TextStyle(
                              color: AppColors.textoSecundario,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _miembrosParaListar.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final m = _miembrosParaListar[i];
                          final item = _asistenciasMap[m.id];
                          final estado =
                              item?.estado ?? EstadoAsistencia.presente;

                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.fondoTarjeta,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.borde),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor: AppColors.fondoInput,
                                  child: Text(
                                    m.nombreCompleto.isNotEmpty
                                        ? m.nombreCompleto[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      color: AppColors.textoPrimario,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        m.nombreCompleto,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                          color: AppColors.textoPrimario,
                                        ),
                                      ),
                                      if (m.telefono.isNotEmpty)
                                        Text(
                                          m.telefono,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textoTerciario,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                // Segmented Control de 3 Estados
                                _selectorEstado(
                                  estadoActual: estado,
                                  onSeleccionado: (nuevo) {
                                    if (m.id != null) {
                                      _cambiarEstadoAsistencia(m.id!, nuevo);
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    const SizedBox(height: 24),

                    // 6. Sección de Visitantes
                    const Text(
                      'VISITANTES EN LA REUNIÓN',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textoSecundario,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.fondoTarjeta,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borde),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              const Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Total de personas que visitaron',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                      color: AppColors.textoPrimario,
                                    ),
                                  ),
                                  Text(
                                    'No se registran como miembros todavía',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textoTerciario,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline),
                                    color: AppColors.textoSecundario,
                                    onPressed: _totalVisitantes > 0
                                        ? () => setState(
                                            () => _totalVisitantes--)
                                        : null,
                                  ),
                                  Text(
                                    '$_totalVisitantes',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textoPrimario,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline),
                                    color: AppColors.acento,
                                    onPressed: () => setState(
                                        () => _totalVisitantes++),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (_totalVisitantes > 0) ...[
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _notasVisitantesCtrl,
                              maxLines: 2,
                              decoration: InputDecoration(
                                hintText:
                                    'Nombres de los visitantes, quién los invitó, peticiones...',
                                hintStyle: const TextStyle(
                                  color: AppColors.textoTerciario,
                                  fontSize: 12,
                                ),
                                filled: true,
                                fillColor: AppColors.fondoInput,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: const BorderSide(
                                      color: AppColors.borde),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 7. Observaciones y Notas Pastorales
                    const Text(
                      'OBSERVACIONES / PETICIONES DE ORACIÓN',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textoSecundario,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _observacionesCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText:
                            'Escribe detalles de la reunión, necesidades de creyentes, motivos de oración...',
                        hintStyle: const TextStyle(
                          color: AppColors.textoTerciario,
                          fontSize: 12,
                        ),
                        filled: true,
                        fillColor: AppColors.fondoTarjeta,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: AppColors.borde),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Botón Principal de Envío
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.acento,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        icon: _guardando
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.send_rounded, size: 20),
                        label: Text(
                          _guardando
                              ? 'Enviando...'
                              : (_usuarioActual?.nivelRol ?? 5) == 5
                                  ? 'Enviar Reporte a Líder de Línea'
                                  : (_usuarioActual?.nivelRol ?? 5) == 4
                                      ? 'Verificar y Enviar a Pastoral'
                                      : 'Guardar y Aprobar Reporte',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: _guardando
                            ? null
                            : () => _guardarReporte(enviarDirecto: true),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _kpiContador(String label, int valor, Color color) {
    return Column(
      children: [
        Text(
          '$valor',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textoSecundario,
          ),
        ),
      ],
    );
  }

  Widget _selectorEstado({
    required String estadoActual,
    required ValueChanged<String> onSeleccionado,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.fondoInput,
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.all(2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _botonOpcionEstado(
            label: '✓',
            estado: EstadoAsistencia.presente,
            seleccionado: estadoActual == EstadoAsistencia.presente,
            colorActivo: AppColors.exito,
            onTap: () => onSeleccionado(EstadoAsistencia.presente),
          ),
          _botonOpcionEstado(
            label: '✗',
            estado: EstadoAsistencia.ausente,
            seleccionado: estadoActual == EstadoAsistencia.ausente,
            colorActivo: AppColors.error,
            onTap: () => onSeleccionado(EstadoAsistencia.ausente),
          ),
          _botonOpcionEstado(
            label: 'J',
            estado: EstadoAsistencia.justificado,
            seleccionado: estadoActual == EstadoAsistencia.justificado,
            colorActivo: AppColors.advertencia,
            onTap: () => onSeleccionado(EstadoAsistencia.justificado),
          ),
        ],
      ),
    );
  }

  Widget _botonOpcionEstado({
    required String label,
    required String estado,
    required bool seleccionado,
    required Color colorActivo,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 30,
        decoration: BoxDecoration(
          color: seleccionado ? colorActivo : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: seleccionado ? Colors.white : AppColors.textoTerciario,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}
