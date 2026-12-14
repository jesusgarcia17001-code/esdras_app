import 'package:flutter/material.dart';
import '../models/grupo_model.dart';
import '../models/miembro_model.dart';
import '../models/red_model.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import 'miembros/formulario_miembro_screen.dart';
import 'miembros/perfil_miembro_screen.dart';

export 'miembros/formulario_miembro_screen.dart';
export 'miembros/perfil_miembro_screen.dart';

class MiembrosScreen extends StatefulWidget {
  final bool soloSinRed;
  final bool soloSinCelula;
  final bool soloLideres;
  const MiembrosScreen({
    super.key,
    this.soloSinRed = false,
    this.soloSinCelula = false,
    this.soloLideres = false,
  });

  @override
  State<MiembrosScreen> createState() =>
      _MiembrosScreenState();
}

class _MiembrosScreenState extends State<MiembrosScreen> {
  final _service = FirestoreService();
  bool _filtroSoloSinRed = false;
  bool _filtroSoloSinCelula = false;
  bool _filtroSoloConApp = false;
  bool _filtroSoloLideres = false;
  String _filtroRed = 'Todos';
  String _filtroEstado = 'Todos';
  String _filtroBautizado = 'Todos';
  String _filtroGenero = 'Todos';
  String _busqueda = '';
  final _buscadorCtrl = TextEditingController();
  bool _importando = false;
  List<Red> _redesDisponibles = [];
  List<Grupo> _gruposDisponibles = [];

  @override
  void initState() {
    super.initState();
    _filtroSoloSinRed = widget.soloSinRed;
    _filtroSoloSinCelula = widget.soloSinCelula;
    _filtroSoloLideres = widget.soloLideres;
    _service.getRedes().listen((lista) {
      if (!mounted) return;
      setState(() => _redesDisponibles = lista);
    });
    _service.getGrupos().listen((lista) {
      if (!mounted) return;
      setState(() => _gruposDisponibles = lista);
    });
  }

  Future<void> _confirmarImportacion() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.fondoTarjeta,
        title: const Text('Importar miembros',
            style: TextStyle(color: AppColors.textoPrimario)),
        content: const Text(
          'Se van a subir los miembros del archivo base_sinai_perfiles.json '
          'a esta iglesia. Si un miembro ya fue importado antes, se '
          'actualiza en vez de duplicarse. ¿Continuar?',
          style: TextStyle(color: AppColors.textoSecundario),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Importar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    setState(() => _importando = true);
    try {
      final cantidad = await _service.importarMiembrosDesdeJson();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$cantidad miembros importados correctamente'),
            backgroundColor: AppColors.exito,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al importar: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _importando = false);
    }
  }

  List<String> get _redes => [
        'Todos',
        ..._redesDisponibles.map((r) => r.nombre),
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondoPrincipal,
      appBar: AppBar(
        backgroundColor: AppColors.fondoPrincipal,
        title: const Text('Miembros'),
        actions: [
          IconButton(
            icon: _importando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.cloud_upload_outlined),
            tooltip: 'Importar miembros desde archivo',
            onPressed: _importando ? null : _confirmarImportacion,
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _mostrarFiltros,
          ),
          IconButton(
            icon: const Icon(Icons.person_add_outlined),
            onPressed: () => _abrirFormulario(context),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.fondoTarjeta,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borde),
              ),
              child: TextField(
                controller: _buscadorCtrl,
                style: const TextStyle(
                    color: AppColors.textoPrimario,
                    fontSize: 14),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  hintText: 'Buscar por nombre, cédula, teléfono...',
                  hintStyle: TextStyle(
                    color: AppColors.textoSecundario,
                    fontSize: 13,
                  ),
                  prefixIcon: Icon(Icons.search,
                      color: AppColors.textoSecundario,
                      size: 20),
                  contentPadding:
                      EdgeInsets.symmetric(vertical: 12),
                ),
                onChanged: (v) =>
                    setState(() => _busqueda = v.toLowerCase()),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _chipFiltro(
                    label: 'Todos',
                    seleccionado: !_filtroSoloSinRed && !_filtroSoloSinCelula && !_filtroSoloConApp && !_filtroSoloLideres,
                    onTap: () => setState(() {
                      _filtroSoloSinRed = false;
                      _filtroSoloSinCelula = false;
                      _filtroSoloConApp = false;
                      _filtroSoloLideres = false;
                    }),
                  ),
                  const SizedBox(width: 8),
                  _chipFiltro(
                    label: '👑 Líderes',
                    colorAcento: const Color(0xFFA78BFA),
                    seleccionado: _filtroSoloLideres,
                    onTap: () => setState(() {
                      _filtroSoloLideres = !_filtroSoloLideres;
                      if (_filtroSoloLideres) {
                        _filtroSoloSinRed = false;
                        _filtroSoloSinCelula = false;
                      }
                    }),
                  ),
                  const SizedBox(width: 8),
                  _chipFiltro(
                    label: '📱 Con App',
                    colorAcento: const Color(0xFF6B5EFF),
                    seleccionado: _filtroSoloConApp,
                    onTap: () => setState(() {
                      _filtroSoloConApp = !_filtroSoloConApp;
                    }),
                  ),
                  const SizedBox(width: 8),
                  _chipFiltro(
                    label: '⚠️ Sin Red',
                    colorAcento: const Color(0xFFFBBF24),
                    seleccionado: _filtroSoloSinRed,
                    onTap: () => setState(() {
                      _filtroSoloSinRed = !_filtroSoloSinRed;
                      if (_filtroSoloSinRed) _filtroSoloSinCelula = false;
                    }),
                  ),
                  const SizedBox(width: 8),
                  _chipFiltro(
                    label: '⚠️ Sin Célula',
                    colorAcento: const Color(0xFF38BDF8),
                    seleccionado: _filtroSoloSinCelula,
                    onTap: () => setState(() {
                      _filtroSoloSinCelula = !_filtroSoloSinCelula;
                      if (_filtroSoloSinCelula) _filtroSoloSinRed = false;
                    }),
                  ),
                  const SizedBox(width: 8),
                  _chipFiltro(
                    label: 'Bautizados',
                    seleccionado: _filtroBautizado == 'Bautizados',
                    onTap: () => setState(() {
                      _filtroBautizado = _filtroBautizado == 'Bautizados' ? 'Todos' : 'Bautizados';
                    }),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<List<Miembro>>(
              stream: _service.getMiembros(),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                      child: CircularProgressIndicator(
                          color: Colors.white));
                }
                final todos = snapshot.data ?? [];
                final miembros = _filtrar(todos);
                if (miembros.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: AppColors.fondoTarjeta,
                            borderRadius:
                                BorderRadius.circular(16),
                            border: Border.all(
                                color: AppColors.borde),
                          ),
                          child: const Icon(
                              Icons.people_outline,
                              color: AppColors.textoSecundario,
                              size: 28),
                        ),
                        const SizedBox(height: 16),
                        const Text('No hay miembros registrados',
                            style: TextStyle(
                                color: AppColors.textoSecundario,
                                fontSize: 15)),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () =>
                              _abrirFormulario(context),
                          child: const Text(
                              'Registrar primer miembro',
                              style: TextStyle(
                                  color: AppColors.textoPrimario)),
                        ),
                      ],
                    ),
                  );
                }
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 4),
                      child: Row(
                        children: [
                          Text(
                            '${miembros.length} miembro${miembros.length != 1 ? 's' : ''}',
                            style: const TextStyle(
                                color: AppColors.textoSecundario,
                                fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16),
                        itemCount: miembros.length,
                        itemBuilder: (_, i) =>
                            _tarjetaMiembro(miembros[i]),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.fondoTarjeta,
        onPressed: () => _abrirFormulario(context),
        child: const Icon(Icons.add,
            color: AppColors.textoPrimario),
      ),
    );
  }

  bool _estaEnCelula(Miembro m) {
    if (m.id == null || m.id!.isEmpty) return false;
    return _gruposDisponibles.any((g) =>
        g.miembrosIds.contains(m.id) ||
        g.lideresCedulaIds.contains(m.id) ||
        g.lideresLineaIds.contains(m.id));
  }

  Grupo? _obtenerCelulaDeMiembro(Miembro m) {
    if (m.id == null || m.id!.isEmpty) return null;
    try {
      return _gruposDisponibles.firstWhere((g) =>
          g.miembrosIds.contains(m.id) ||
          g.lideresCedulaIds.contains(m.id) ||
          g.lideresLineaIds.contains(m.id));
    } catch (_) {
      return null;
    }
  }

  List<Miembro> _filtrar(List<Miembro> todos) {
    return todos.where((m) {
      // Filtro exclusivo de Líderes
      if (_filtroSoloLideres && !m.esLider) {
        return false;
      }

      // 1. Si es líder, no se toma en cuenta para Sin Red ni para Sin Célula
      if (m.esLider) {
        if (_filtroSoloSinRed || _filtroSoloSinCelula) {
          return false;
        }
      }

      // 2. Filtro Sin Red: El creyente no pertenece a ninguna red
      if (_filtroSoloSinRed) {
        final tieneRed = m.redesIds.isNotEmpty || m.redesNombres.isNotEmpty;
        if (tieneRed) {
          return false;
        }
      }

      // 3. Filtro Sin Célula: Pertenece a una red, pero no forma parte de ninguna célula en Grupos
      if (_filtroSoloSinCelula) {
        final tieneRed = m.redesIds.isNotEmpty || m.redesNombres.isNotEmpty;
        final enCelula = _estaEnCelula(m);
        if (!tieneRed || enCelula) {
          return false;
        }
      }
      if (_filtroRed != 'Todos' &&
          !m.redesNombres.contains(_filtroRed)) {
        return false;
      }
      if (_filtroEstado != 'Todos' &&
          m.estado != _filtroEstado) {
        return false;
      }
      if (_filtroSoloConApp && !m.tieneAccesoApp) {
        return false;
      }
      if (_filtroBautizado == 'Bautizados' && !m.bautizado) {
        return false;
      }
      if (_filtroBautizado == 'No bautizados' && m.bautizado) {
        return false;
      }
      if (_filtroGenero != 'Todos' &&
          m.genero != _filtroGenero) {
        return false;
      }
      if (_busqueda.isNotEmpty) {
        final q = _busqueda;
        if (!m.nombreCompleto.toLowerCase().contains(q) &&
            !m.cedula.toLowerCase().contains(q) &&
            !m.telefono.toLowerCase().contains(q) &&
            !m.email.toLowerCase().contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  void _mostrarFiltros() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.fondoSecundario,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight:
                  MediaQuery.of(ctx).size.height * 0.85,
            ),
            child: SingleChildScrollView(
              child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                      color: AppColors.borde,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Filtros',
                  style: TextStyle(
                      color: AppColors.textoPrimario,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              _labelFiltro('ESTADO'),
              _chipsFiltro(
                ['Todos', 'Activo', 'Inactivo'],
                _filtroEstado,
                (v) => setS(() =>
                    setState(() => _filtroEstado = v)),
              ),
              const SizedBox(height: 12),
              _labelFiltro('BAUTISMO'),
              _chipsFiltro(
                ['Todos', 'Bautizados', 'No bautizados'],
                _filtroBautizado,
                (v) => setS(() =>
                    setState(() => _filtroBautizado = v)),
              ),
              const SizedBox(height: 12),
              _labelFiltro('GÉNERO'),
              _chipsFiltro(
                ['Todos', 'Masculino', 'Femenino'],
                _filtroGenero,
                (v) => setS(() =>
                    setState(() => _filtroGenero = v)),
              ),
              const SizedBox(height: 12),
              _labelFiltro('RED'),
              _chipsFiltro(
                _redes,
                _filtroRed,
                (v) => setS(() =>
                    setState(() => _filtroRed = v)),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    setS(() => setState(() {
                          _filtroEstado = 'Todos';
                          _filtroBautizado = 'Todos';
                          _filtroGenero = 'Todos';
                          _filtroRed = 'Todos';
                        }));
                    Navigator.pop(ctx);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.fondoTarjeta,
                    foregroundColor: AppColors.textoPrimario,
                  ),
                  child: const Text('Limpiar filtros'),
                ),
              ),
            ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _labelFiltro(String texto) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(texto,
          style: const TextStyle(
              color: AppColors.textoSecundario,
              fontSize: 11,
              letterSpacing: 0.8)),
    );
  }

  Widget _chipsFiltro(List<String> opciones,
      String seleccionado, Function(String) onTap) {
    return Wrap(
      spacing: 8,
      children: opciones.map((o) {
        final sel = seleccionado == o;
        return GestureDetector(
          onTap: () => onTap(o),
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: sel
                  ? AppColors.textoPrimario
                  : AppColors.fondoTarjeta,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: sel
                      ? AppColors.textoPrimario
                      : AppColors.borde),
            ),
            child: Text(o,
                style: TextStyle(
                    color: sel
                        ? AppColors.fondoPrincipal
                        : AppColors.textoSecundario,
                    fontSize: 12)),
          ),
        );
      }).toList(),
    );
  }

  Widget _tarjetaMiembro(Miembro m) {
    final celula = _obtenerCelulaDeMiembro(m);
    return GestureDetector(
      onTap: () => _verPerfil(m),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.fondoTarjeta,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borde),
        ),
        child: Row(
          children: [
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(
                color: AppColors.acentoSuave,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borde),
              ),
              child: m.fotoUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(11),
                      child: Image.network(m.fotoUrl!,
                          fit: BoxFit.cover))
                  : Center(
                      child: Text(
                        m.nombreCompleto.isNotEmpty
                            ? m.nombreCompleto[0].toUpperCase()
                            : '?',
                        style: const TextStyle(
                            color: AppColors.textoPrimario,
                            fontSize: 18,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.nombreCompleto,
                      style: const TextStyle(
                          color: AppColors.textoPrimario,
                          fontSize: 14,
                          fontWeight: FontWeight.w500)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (m.cedula.isNotEmpty)
                        Text(m.cedula,
                            style: const TextStyle(
                                color: AppColors.textoSecundario,
                                fontSize: 11)),
                      if (m.esLider)
                        _badge('👑 Líder', color: const Color(0xFFA78BFA)),
                      ConstrainedBox(
                        constraints:
                            const BoxConstraints(maxWidth: 150),
                        child: _badge(
                          m.redesNombres.isEmpty
                              ? (!m.esLider ? '⚠️ Sin red' : 'Sin red')
                              : m.redesNombres.length == 1
                                  ? m.redesNombres.first
                                  : '${m.redesNombres.first} +${m.redesNombres.length - 1}',
                          color: (!m.esLider && m.redesNombres.isEmpty)
                              ? const Color(0xFFFBBF24)
                              : null,
                          ajustarTexto: true,
                        ),
                      ),
                      if (m.bautizado)
                        _badge('✓ Bautizado',
                            color: AppColors.exito),
                      if (m.tieneAccesoApp)
                        _badge('📱 App · ${m.rolNombre ?? "Usuario"}',
                            color: const Color(0xFF6B5EFF)),
                      if (celula != null)
                        _badge('🏠 ${celula.nombre}', color: AppColors.info),
                      if (!m.esLider &&
                          m.redesNombres.isNotEmpty &&
                          celula == null)
                        _badge('⚠️ Sin Célula',
                            color: const Color(0xFF38BDF8)),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  width: 8, height: 8,
                  decoration: BoxDecoration(
                    color: m.estado == 'Activo'
                        ? AppColors.exito
                        : AppColors.error,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(height: 4),
                const Icon(Icons.chevron_right,
                    color: AppColors.textoTerciario, size: 16),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _badge(String texto,
      {Color? color, bool ajustarTexto = false}) {
    final baseColor = color ?? AppColors.textoSecundario;
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: baseColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(texto,
          maxLines: 1,
          overflow: ajustarTexto
              ? TextOverflow.ellipsis
              : TextOverflow.visible,
          style: TextStyle(
              color: baseColor,
              fontSize: 10)),
    );
  }

  Widget _chipFiltro({
    required String label,
    required bool seleccionado,
    required VoidCallback onTap,
    Color? colorAcento,
  }) {
    final acento = colorAcento ?? AppColors.textoPrimario;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: seleccionado
              ? acento.withValues(alpha: 0.18)
              : AppColors.fondoTarjeta,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: seleccionado
                ? acento
                : AppColors.borde,
            width: seleccionado ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: seleccionado ? acento : AppColors.textoSecundario,
            fontSize: 12,
            fontWeight: seleccionado ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  void _verPerfil(Miembro m) {
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) =>
                PerfilMiembroScreen(miembro: m)));
  }

  void _abrirFormulario(BuildContext context,
      {Miembro? miembro}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FormularioMiembroScreen(
          miembro: miembro,
          onGuardar: (m) async {
            if (miembro == null) {
              return await _service.agregarMiembro(m);
            } else {
              await _service.actualizarMiembro(
                  miembro.id!, m);
              return miembro.id;
            }
          },
        ),
      ),
    );
  }
}