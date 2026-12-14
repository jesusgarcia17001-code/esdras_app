import 'package:flutter/material.dart';
import '../../models/evento_model.dart';
import '../../models/grupo_model.dart';
import '../../models/miembro_model.dart';
import '../../services/firestore_service.dart';
import '../../services/permisos_eventos.dart';
import '../../theme/app_theme.dart';
import 'formulario_evento_screen.dart';
import 'package:intl/intl.dart';

class DetalleEventoScreen extends StatefulWidget {
  final Evento evento;
  final String? miGrupoIdPreseleccionado;

  const DetalleEventoScreen({
    super.key,
    required this.evento,
    this.miGrupoIdPreseleccionado,
  });

  @override
  State<DetalleEventoScreen> createState() => _DetalleEventoScreenState();
}

class _DetalleEventoScreenState extends State<DetalleEventoScreen>
    with SingleTickerProviderStateMixin {
  final _service = FirestoreService();
  late TabController _tabController;
  late Evento _eventoActual;

  String? _grupoFiltroId;
  String _busquedaPastoral = '';
  String _busquedaCheckIn = '';
  PermisosEventos _permisos = const PermisosEventos.vacio();

  @override
  void initState() {
    super.initState();
    _eventoActual = widget.evento;
    _grupoFiltroId = widget.miGrupoIdPreseleccionado;
    _tabController = TabController(length: 4, vsync: this);
    _cargarPerfil();
  }

  Future<void> _cargarPerfil() async {
    final permisos = await PermisosEventos.cargar();
    if (mounted) {
      setState(() {
        _permisos = permisos;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  bool get _esAdminOPastor => _permisos.puedeEditarEvento(_eventoActual);

  String get _nombreUsuarioActual =>
      _permisos.usuario?.nombreCompleto ?? 'Líder';

  String get _uidActual => _permisos.uidActual;

  // ==========================================
  // ACCIONES DE POSTULACIÓN Y CONFIRMACIÓN
  // ==========================================

  void _abrirModalPostular(List<Grupo> grupos) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ModalPostularPersona(
        evento: _eventoActual,
        grupos: grupos,
        grupoInicialId: _grupoFiltroId,
        nombreLiderActual: _nombreUsuarioActual,
        uidActual: _uidActual,
        onGuardado: () {
          Navigator.pop(ctx);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Invitado postulado exitosamente'),
              backgroundColor: AppColors.exito,
            ),
          );
        },
      ),
    );
  }

  Future<void> _cambiarEstado(InscripcionEvento ins, String nuevoEstado) async {
    try {
      await _service.actualizarEstadoInscripcion(
        _eventoActual.id!,
        ins.id!,
        nuevoEstado,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(nuevoEstado == EstadoInscripcion.confirmado
                ? '✅ Confirmado: ${ins.nombreCompleto} SÍ VA'
                : '❌ Descartado: ${ins.nombreCompleto} NO VA'),
            backgroundColor: nuevoEstado == EstadoInscripcion.confirmado
                ? AppColors.exito
                : AppColors.advertencia,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _abrirModalPago(InscripcionEvento ins) async {
    final montoCtrl = TextEditingController(
        text: ins.montoAbonado > 0 ? ins.montoAbonado.toStringAsFixed(0) : '');
    String estadoPagoSel = ins.estadoPago;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Text('💵 Registro de Pago',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ins.nombreCompleto,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.textoPrimario)),
              Text(
                  'Costo del evento: ${_eventoActual.esGratuito ? "Gratis" : "\$${_eventoActual.costo.toStringAsFixed(0)}"}',
                  style: const TextStyle(
                      color: AppColors.textoSecundario, fontSize: 13)),
              const SizedBox(height: 16),
              const Text('ESTADO DEL PAGO',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textoSecundario)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: estadoPagoSel,
                items: [
                  EstadoPago.pendiente,
                  EstadoPago.abono,
                  EstadoPago.pagado,
                  EstadoPago.gratuito,
                ].map((ep) {
                  return DropdownMenuItem(
                      value: ep, child: Text(EstadoPago.nombre(ep)));
                }).toList(),
                onChanged: (v) {
                  if (v != null) {
                    setModalState(() {
                      estadoPagoSel = v;
                      if (v == EstadoPago.pagado) {
                        montoCtrl.text = _eventoActual.costo.toStringAsFixed(0);
                      }
                    });
                  }
                },
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.fondoInput,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text('MONTO ABONADO (\$)',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textoSecundario)),
              const SizedBox(height: 6),
              TextField(
                controller: montoCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: '0',
                  prefixIcon: const Icon(Icons.attach_money, size: 20),
                  filled: true,
                  fillColor: AppColors.fondoInput,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar',
                  style: TextStyle(color: AppColors.textoSecundario)),
            ),
            ElevatedButton(
              onPressed: () async {
                final monto = double.tryParse(montoCtrl.text.trim()) ?? 0.0;
                await _service.actualizarEstadoInscripcion(
                  _eventoActual.id!,
                  ins.id!,
                  ins.estado,
                  nuevoEstadoPago: estadoPagoSel,
                  montoAbonado: monto,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.acento,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Guardar Pago'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _eliminarPostulacion(InscripcionEvento ins) async {
    final conf = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar postulación?'),
        content: Text(
            '¿Deseas quitar a ${ins.nombreCompleto} de la lista de este evento?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (conf == true) {
      await _service.eliminarInscripcion(_eventoActual.id!, ins.id!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Postulación eliminada')),
        );
      }
    }
  }

  Future<void> _checkIn(InscripcionEvento ins) async {
    await _service.registrarCheckIn(_eventoActual.id!, ins.id!);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('🎟️ Check-in registrado para ${ins.nombreCompleto}'),
          backgroundColor: AppColors.exito,
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  String _formatearFecha(DateTime fecha) {
    try {
      return DateFormat('dd MMM yyyy', 'es').format(fecha);
    } catch (_) {
      return DateFormat('dd/MM/yyyy').format(fecha);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondoPrincipal,
      appBar: AppBar(
        title: Text(_eventoActual.titulo,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        elevation: 0,
        actions: [
          if (_esAdminOPastor)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Editar Evento',
              onPressed: () async {
                final act = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        FormularioEventoScreen(eventoExistente: _eventoActual),
                  ),
                );
                if (act == true) {
                  final evActualizado =
                      await _service.getEventoPorId(_eventoActual.id!);
                  if (evActualizado != null && mounted) {
                    setState(() => _eventoActual = evActualizado);
                  }
                }
              },
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.acento,
          unselectedLabelColor: AppColors.textoSecundario,
          indicatorColor: AppColors.acento,
          indicatorWeight: 3,
          labelStyle:
              const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: const [
            Tab(text: '📊 TABLERO PASTORAL'),
            Tab(text: '🏠 MI CÉLULA (POSTULADOS)'),
            Tab(text: '🎟️ CHECK-IN DÍA D'),
            Tab(text: '📋 LOGÍSTICA & DETALLE'),
          ],
        ),
      ),
      body: StreamBuilder<List<InscripcionEvento>>(
        stream: _service.getInscripcionesEvento(_eventoActual.id!),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator(color: AppColors.acento));
          }

          final inscripciones = snapshot.data ?? [];

          return StreamBuilder<List<Grupo>>(
            stream: _service.getGrupos(),
            builder: (context, gruposSnap) {
              final grupos = gruposSnap.data ?? [];

              return TabBarView(
                controller: _tabController,
                children: [
                  // 1. Tablero Pastoral (Consolidado por Célula)
                  _buildTableroPastoral(inscripciones, grupos),

                  // 2. Mi Célula / Postulaciones Celulares
                  _buildTabMiCelula(inscripciones, grupos),

                  // 3. Check-in Presencial
                  _buildTabCheckIn(inscripciones),

                  // 4. Logística y Datos del Evento
                  _buildTabLogistica(),
                ],
              );
            },
          );
        },
      ),
    );
  }

  // ==========================================
  // TAB 1: TABLERO PASTORAL (CONSOLIDADO POR CÉLULA)
  // ==========================================
  Widget _buildTableroPastoral(
      List<InscripcionEvento> inscripciones, List<Grupo> grupos) {
    final consolidados = ResumenConsolidadoCelula.agrupar(inscripciones);
    final totalConfirmados =
        inscripciones.where((i) => i.estaConfirmado).length;
    final totalNoVa =
        inscripciones.where((i) => i.estado == EstadoInscripcion.noVa).length;
    final totalPagados =
        inscripciones.where((i) => i.estadoPago == EstadoPago.pagado).length;
    final totalRecaudado =
        inscripciones.fold(0.0, (acc, i) => acc + i.montoAbonado);

    final listaFiltrada = consolidados.where((c) {
      if (_busquedaPastoral.isEmpty) return true;
      final query = _busquedaPastoral.toLowerCase();
      return c.grupoNombre.toLowerCase().contains(query) ||
          c.liderResponsableNombre.toLowerCase().contains(query) ||
          c.redNombre.toLowerCase().contains(query);
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Tarjetas Métricas Rápidas
        Row(
          children: [
            Expanded(
              child: _tarjetaMetrica(
                'POSTULADOS',
                inscripciones.length.toString(),
                Icons.people_outline,
                AppColors.info,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _tarjetaMetrica(
                'SÍ VAN ✅',
                totalConfirmados.toString(),
                Icons.check_circle_outline,
                AppColors.exito,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _tarjetaMetrica(
                'NO VAN ❌',
                totalNoVa.toString(),
                Icons.cancel_outlined,
                AppColors.advertencia,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _tarjetaMetrica(
                'PAGADOS 💵',
                totalPagados.toString(),
                Icons.monetization_on_outlined,
                const Color(0xFF0D9488),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Barra de Aforo y Recaudación
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.fondoTarjeta,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borde),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _eventoActual.tieneCupoLimite
                        ? 'Aforo: $totalConfirmados de ${_eventoActual.aforoMaximo} confirmados'
                        : 'Aforo: $totalConfirmados confirmados (Sin límite)',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  if (!_eventoActual.esGratuito)
                    Text(
                      'Recaudación: \$${totalRecaudado.toStringAsFixed(0)}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.exito,
                          fontSize: 13),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: _eventoActual.tieneCupoLimite
                      ? (totalConfirmados / _eventoActual.aforoMaximo!)
                          .clamp(0.0, 1.0)
                      : (totalConfirmados > 0 ? 1.0 : 0.0),
                  backgroundColor: AppColors.fondoInput,
                  color: _eventoActual.cupoLleno
                      ? AppColors.error
                      : AppColors.acento,
                  minHeight: 8,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Buscador de Célula
        TextField(
          onChanged: (val) => setState(() => _busquedaPastoral = val),
          decoration: InputDecoration(
            hintText: 'Buscar célula o líder (ej. Fanny)...',
            prefixIcon: const Icon(Icons.search, color: AppColors.textoSecundario),
            filled: true,
            fillColor: AppColors.fondoTarjeta,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.borde),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.borde),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
        const SizedBox(height: 16),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'CONSOLIDADO POR CÉLULAS',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textoSecundario,
                  letterSpacing: 0.5),
            ),
            Text(
              '${listaFiltrada.length} grupos reportando',
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textoSecundario),
            ),
          ],
        ),
        const SizedBox(height: 8),

        if (listaFiltrada.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  const Icon(Icons.group_off_outlined,
                      size: 48, color: AppColors.textoSecundario),
                  const SizedBox(height: 12),
                  const Text('No hay postulaciones registradas aún',
                      style: TextStyle(
                          color: AppColors.textoSecundario, fontSize: 14)),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => _abrirModalPostular(grupos),
                    icon: const Icon(Icons.person_add),
                    label: const Text('Postular el primer invitado'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.acento,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ...listaFiltrada.map((item) => _itemConsolidadoCelula(item)),
      ],
    );
  }

  Widget _tarjetaMetrica(
      String titulo, String valor, IconData icono, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.fondoTarjeta,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borde),
      ),
      child: Column(
        children: [
          Icon(icono, size: 20, color: color),
          const SizedBox(height: 4),
          Text(valor,
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 2),
          Text(titulo,
              style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textoSecundario)),
        ],
      ),
    );
  }

  Widget _itemConsolidadoCelula(ResumenConsolidadoCelula item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.fondoTarjeta,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borde),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.acento.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Center(
              child: Text('🏠', style: TextStyle(fontSize: 20))),
        ),
        title: Text(item.grupoNombre,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: AppColors.textoPrimario)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Líder: ${item.liderResponsableNombre} • ${item.redNombre}',
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textoSecundario)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _miniBadge('${item.totalInscritos} postulados', AppColors.info),
                _miniBadge('${item.totalConfirmados} sí van ✅', AppColors.exito),
                if (item.totalNoVa > 0)
                  _miniBadge('${item.totalNoVa} no van ❌', AppColors.advertencia),
                if (!_eventoActual.esGratuito)
                  _miniBadge('${item.totalPagados} pagados 💵',
                      const Color(0xFF0D9488)),
              ],
            ),
          ],
        ),
        children: [
          const Divider(height: 1),
          ...item.inscripciones.map((ins) => ListTile(
                dense: true,
                title: Text(ins.nombreCompleto,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13)),
                subtitle: Text(
                    '${EstadoInscripcion.nombre(ins.estado)} • ${_eventoActual.esGratuito ? "Gratis" : EstadoPago.nombre(ins.estadoPago)}',
                    style: TextStyle(
                      fontSize: 11,
                      color: ins.estaConfirmado
                          ? AppColors.exito
                          : (ins.estaCancelado
                              ? AppColors.error
                              : AppColors.textoSecundario),
                    )),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.check_circle_outline,
                          color: AppColors.exito, size: 20),
                      tooltip: 'Confirmar (Sí va)',
                      onPressed: () =>
                          _cambiarEstado(ins, EstadoInscripcion.confirmado),
                    ),
                    IconButton(
                      icon: const Icon(Icons.cancel_outlined,
                          color: AppColors.advertencia, size: 20),
                      tooltip: 'Descartar (No va)',
                      onPressed: () =>
                          _cambiarEstado(ins, EstadoInscripcion.noVa),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _miniBadge(String texto, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(texto,
          style: TextStyle(
              fontSize: 10, fontWeight: FontWeight.bold, color: color)),
    );
  }

  // ==========================================
  // TAB 2: MI CÉLULA (POSTULACIONES CELULARES)
  // ==========================================
  Widget _buildTabMiCelula(
      List<InscripcionEvento> todasInscripciones, List<Grupo> grupos) {
    // Filtrar por la célula seleccionada
    final celulaInscripciones = todasInscripciones.where((i) {
      if (_grupoFiltroId == null) return true;
      return i.grupoId == _grupoFiltroId;
    }).toList();

    return Column(
      children: [
        // Barra superior con selector de célula y botón postular
        Container(
          padding: const EdgeInsets.all(12),
          color: AppColors.fondoTarjeta,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      value: _grupoFiltroId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Seleccionar Célula',
                        labelStyle: const TextStyle(fontSize: 13),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppColors.borde),
                        ),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('Todas las células',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                        ...grupos.map((g) => DropdownMenuItem(
                              value: g.id,
                              child: Text('${g.nombre} (${g.lideresCedulaNombres.join(", ")})',
                                  overflow: TextOverflow.ellipsis),
                            )),
                      ],
                      onChanged: (val) =>
                          setState(() => _grupoFiltroId = val),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (_permisos.puedeAgregarAsistente(_eventoActual))
                    ElevatedButton.icon(
                      onPressed: () => _abrirModalPostular(grupos),
                      icon: const Icon(Icons.person_add, size: 18),
                      label: const Text('Postular'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.acento,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        // Lista de personas postuladas en esta célula
        Expanded(
          child: celulaInscripciones.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('⛺', style: TextStyle(fontSize: 48)),
                      const SizedBox(height: 12),
                      const Text('No hay personas postuladas en esta célula',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textoPrimario)),
                      const SizedBox(height: 6),
                      const Text(
                          'Toca el botón "+ Postular" para invitar discípulos de la célula o personas nuevas al encuentro.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: AppColors.textoSecundario, fontSize: 13)),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => _abrirModalPostular(grupos),
                        icon: const Icon(Icons.add),
                        label: const Text('Postular invitado ahora'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.acento,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: celulaInscripciones.length,
                itemBuilder: (context, index) {
                  final ins = celulaInscripciones[index];
                  return _tarjetaPersonaPostulada(ins);
                },
              ),
        ),
      ],
    );
  }

  Widget _tarjetaPersonaPostulada(InscripcionEvento ins) {
    Color estadoColor = AppColors.textoSecundario;
    if (ins.estaConfirmado) estadoColor = AppColors.exito;
    if (ins.estaCancelado) estadoColor = AppColors.advertencia;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.fondoTarjeta,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: ins.estaConfirmado
              ? AppColors.exito.withValues(alpha: 0.4)
              : AppColors.borde,
          width: ins.estaConfirmado ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: estadoColor.withValues(alpha: 0.15),
                  child: Text(
                    EstadoInscripcion.badgeIcon(ins.estado),
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ins.nombreCompleto,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppColors.textoPrimario),
                      ),
                      Text(
                        '${ins.grupoNombre ?? "Sin célula"} • Resp: ${ins.liderResponsableNombre ?? "Líder"}',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textoSecundario),
                      ),
                    ],
                  ),
                ),
                if (!_eventoActual.esGratuito ||
                    _permisos.puedeQuitarAsistente(_eventoActual, ins))
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert,
                        color: AppColors.textoSecundario),
                    onSelected: (val) {
                      if (val == 'pago') _abrirModalPago(ins);
                      if (val == 'eliminar') _eliminarPostulacion(ins);
                    },
                    itemBuilder: (ctx) => [
                      if (!_eventoActual.esGratuito)
                        const PopupMenuItem(
                          value: 'pago',
                          child: Row(
                            children: [
                              Icon(Icons.attach_money,
                                  size: 18, color: AppColors.exito),
                              SizedBox(width: 8),
                              Text('Registrar Pago / Abono'),
                            ],
                          ),
                        ),
                      if (_permisos.puedeQuitarAsistente(_eventoActual, ins))
                        const PopupMenuItem(
                          value: 'eliminar',
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline,
                                  size: 18, color: AppColors.error),
                              SizedBox(width: 8),
                              Text('Eliminar Postulación'),
                            ],
                          ),
                        ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _miniBadge(EstadoInscripcion.nombre(ins.estado), estadoColor),
                const SizedBox(width: 6),
                if (!_eventoActual.esGratuito)
                  _miniBadge(
                    '${EstadoPago.nombre(ins.estadoPago)} (${ins.montoAbonado.toStringAsFixed(0)}\$)',
                    ins.estadoPago == EstadoPago.pagado
                        ? AppColors.exito
                        : AppColors.advertencia,
                  ),
                if (ins.esInvitadoExterno) ...[
                  const SizedBox(width: 6),
                  _miniBadge('Invitado Nuevo ⭐', AppColors.info),
                ],
              ],
            ),
            if (ins.telefono != null && ins.telefono!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('📞 ${ins.telefono}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textoSecundario)),
            ],
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 6),

            // Acciones Rápidas: Sí va / No va / Pago
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _cambiarEstado(ins, EstadoInscripcion.confirmado),
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('SÍ VA'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.exito,
                      side: BorderSide(
                        color: ins.estado == EstadoInscripcion.confirmado
                            ? AppColors.exito
                            : AppColors.borde,
                        width: ins.estado == EstadoInscripcion.confirmado ? 2 : 1,
                      ),
                      backgroundColor: ins.estado == EstadoInscripcion.confirmado
                          ? AppColors.exito.withValues(alpha: 0.08)
                          : Colors.transparent,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _cambiarEstado(ins, EstadoInscripcion.noVa),
                    icon: const Icon(Icons.close, size: 16),
                    label: const Text('NO VA'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.advertencia,
                      side: BorderSide(
                        color: ins.estado == EstadoInscripcion.noVa
                            ? AppColors.advertencia
                            : AppColors.borde,
                        width: ins.estado == EstadoInscripcion.noVa ? 2 : 1,
                      ),
                      backgroundColor: ins.estado == EstadoInscripcion.noVa
                          ? AppColors.advertencia.withValues(alpha: 0.08)
                          : Colors.transparent,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
                if (!_eventoActual.esGratuito) ...[
                  const SizedBox(width: 6),
                  IconButton(
                    onPressed: () => _abrirModalPago(ins),
                    icon: const Icon(Icons.payments_outlined,
                        color: AppColors.acento),
                    tooltip: 'Registrar Pago',
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // TAB 3: CHECK-IN DÍA D (ASISTENCIA PRESENCIAL)
  // ==========================================
  Widget _buildTabCheckIn(List<InscripcionEvento> inscripciones) {
    // Sólo los confirmados o los que ya hicieron check-in
    final confirmados = inscripciones
        .where((i) =>
            i.estado == EstadoInscripcion.confirmado ||
            i.estado == EstadoInscripcion.asistio)
        .toList();

    final filtrados = confirmados.where((i) {
      if (_busquedaCheckIn.isEmpty) return true;
      final q = _busquedaCheckIn.toLowerCase();
      return i.nombreCompleto.toLowerCase().contains(q) ||
          (i.cedula?.toLowerCase().contains(q) ?? false) ||
          (i.grupoNombre?.toLowerCase().contains(q) ?? false);
    }).toList();

    final yaAsistieron =
        confirmados.where((i) => i.estado == EstadoInscripcion.asistio).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Resumen de Check-in
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.fondoTarjeta,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borde),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('ASISTENCIA EN SALA / CAMPAMENTO',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textoSecundario)),
                  const SizedBox(height: 4),
                  Text('$yaAsistieron de ${confirmados.length} Ingresados',
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.acento)),
                ],
              ),
              const Icon(Icons.qr_code_scanner,
                  size: 36, color: AppColors.acento),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Buscador rápido
        TextField(
          onChanged: (v) => setState(() => _busquedaCheckIn = v),
          decoration: InputDecoration(
            hintText: 'Buscar por nombre o cédula para dar entrada...',
            prefixIcon: const Icon(Icons.search, color: AppColors.textoSecundario),
            filled: true,
            fillColor: AppColors.fondoTarjeta,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.borde),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.borde),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
        const SizedBox(height: 14),

        if (filtrados.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Text('No hay personas confirmadas coincidentes',
                  style: TextStyle(color: AppColors.textoSecundario)),
            ),
          )
        else
          ...filtrados.map((ins) {
            final checkInHecho = ins.estado == EstadoInscripcion.asistio;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: AppColors.fondoTarjeta,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: checkInHecho ? AppColors.exito : AppColors.borde,
                  width: checkInHecho ? 1.5 : 1,
                ),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: checkInHecho
                      ? AppColors.exito.withValues(alpha: 0.15)
                      : AppColors.fondoInput,
                  child: Icon(
                    checkInHecho ? Icons.check : Icons.person_outline,
                    color: checkInHecho
                        ? AppColors.exito
                        : AppColors.textoSecundario,
                  ),
                ),
                title: Text(ins.nombreCompleto,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                    '${ins.grupoNombre ?? "Sin célula"} • ${_eventoActual.esGratuito ? "Gratis" : EstadoPago.nombre(ins.estadoPago)}'),
                trailing: ElevatedButton.icon(
                  onPressed: checkInHecho ? null : () => _checkIn(ins),
                  icon: Icon(checkInHecho ? Icons.check : Icons.login,
                      size: 16),
                  label: Text(checkInHecho ? 'Ingresó' : 'Check-In'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        checkInHecho ? AppColors.fondoInput : AppColors.acento,
                    foregroundColor:
                        checkInHecho ? AppColors.exito : Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  // ==========================================
  // TAB 4: LOGÍSTICA & DETALLE DEL EVENTO
  // ==========================================
  Widget _buildTabLogistica() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Tarjeta Cabecera
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.fondoTarjeta,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borde),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: AppColors.acento.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(TipoEvento.icono(_eventoActual.tipo),
                          style: const TextStyle(fontSize: 26)),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(TipoEvento.nombre(_eventoActual.tipo),
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.acento)),
                        Text(_eventoActual.titulo,
                            style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textoPrimario)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 12),

              _filaDetalle(Icons.calendar_month, 'Fecha Inicio',
                  _formatearFecha(_eventoActual.fechaInicio)),
              if (_eventoActual.fechaFin != null)
                _filaDetalle(Icons.calendar_today, 'Fecha Fin',
                    _formatearFecha(_eventoActual.fechaFin!)),
              if (_eventoActual.lugar != null &&
                  _eventoActual.lugar!.isNotEmpty)
                _filaDetalle(Icons.place_outlined, 'Lugar', _eventoActual.lugar!),
              _filaDetalle(
                  Icons.how_to_reg_outlined,
                  'Modalidad',
                  ModalidadAdmision.nombre(_eventoActual.modalidad)),
              _filaDetalle(
                Icons.attach_money,
                'Costo / Aporte',
                _eventoActual.esGratuito
                    ? 'Gratuito'
                    : '\$${_eventoActual.costo.toStringAsFixed(0)} por persona',
              ),
              _filaDetalle(
                Icons.people_outline,
                'Aforo',
                _eventoActual.tieneCupoLimite
                    ? '${_eventoActual.aforoMaximo} personas max'
                    : 'Ilimitado',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (_eventoActual.descripcion != null &&
            _eventoActual.descripcion!.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.fondoTarjeta,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borde),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('DESCRIPCIÓN E INSTRUCCIONES',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textoSecundario,
                        letterSpacing: 0.5)),
                const SizedBox(height: 8),
                Text(_eventoActual.descripcion!,
                    style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textoPrimario,
                        height: 1.4)),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Botón de autopostulación para eventos abiertos
        if (_eventoActual.modalidad == ModalidadAdmision.abierta)
          ElevatedButton.icon(
            onPressed: () => _autoInscribirse(),
            icon: const Icon(Icons.how_to_reg),
            label: const Text('POSTULARME PARA ASISTIR A ESTE EVENTO'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.acento,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
      ],
    );
  }

  Widget _filaDetalle(IconData icono, String etiqueta, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icono, size: 18, color: AppColors.textoSecundario),
          const SizedBox(width: 10),
          Text('$etiqueta: ',
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: AppColors.textoSecundario)),
          Expanded(
            child: Text(valor,
                style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: AppColors.textoPrimario)),
          ),
        ],
      ),
    );
  }

  Future<void> _autoInscribirse() async {
    final nombre = _nombreUsuarioActual;
    final conf = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar Inscripción'),
        content: Text(
            '¿Deseas postularte para asistir a ${_eventoActual.titulo}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.acento),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );

    if (conf == true) {
      final ins = InscripcionEvento(
        eventoId: _eventoActual.id!,
        iglesiaId: _service.iglesiaId,
        nombreCompleto: nombre,
        liderResponsableNombre: 'Autopostulación',
        estado: EstadoInscripcion.confirmado,
        fechaInscripcion: DateTime.now(),
        fechaConfirmacion: DateTime.now(),
        registradoPorUid: _uidActual,
      );

      final err = await _service.inscribirPersonaEvento(ins);
      if (mounted) {
        if (err == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('¡Te has postulado exitosamente al evento!'),
              backgroundColor: AppColors.exito,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(err), backgroundColor: AppColors.advertencia),
          );
        }
      }
    }
  }
}

// ==========================================
// MODAL BOTTOM SHEET: POSTULAR PERSONA A UN EVENTO
// ==========================================
class _ModalPostularPersona extends StatefulWidget {
  final Evento evento;
  final List<Grupo> grupos;
  final String? grupoInicialId;
  final String nombreLiderActual;
  final String uidActual;
  final VoidCallback onGuardado;

  const _ModalPostularPersona({
    required this.evento,
    required this.grupos,
    this.grupoInicialId,
    required this.nombreLiderActual,
    required this.uidActual,
    required this.onGuardado,
  });

  @override
  State<_ModalPostularPersona> createState() => _ModalPostularPersonaState();
}

class _ModalPostularPersonaState extends State<_ModalPostularPersona> {
  final _service = FirestoreService();
  final _formKey = GlobalKey<FormState>();

  bool _esMiembroExistente = true;
  String? _grupoSeleccionadoId;
  Miembro? _miembroSeleccionado;

  final _nombreCtrl = TextEditingController();
  final _cedulaCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  final _notasCtrl = TextEditingController();
  bool _confirmarDeInmediato = true;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _grupoSeleccionadoId = widget.grupoInicialId ??
        (widget.grupos.isNotEmpty ? widget.grupos.first.id : null);
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _cedulaCtrl.dispose();
    _telefonoCtrl.dispose();
    _notasCtrl.dispose();
    super.dispose();
  }

  Grupo? get _grupoSeleccionado {
    if (_grupoSeleccionadoId == null) return null;
    try {
      return widget.grupos.firstWhere((g) => g.id == _grupoSeleccionadoId);
    } catch (_) {
      return null;
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _guardando = true);

    try {
      final grp = _grupoSeleccionado;
      final nombreLider = grp != null && grp.lideresCedulaNombres.isNotEmpty
          ? grp.lideresCedulaNombres.first
          : widget.nombreLiderActual;

      final inscripcion = InscripcionEvento(
        eventoId: widget.evento.id!,
        iglesiaId: _service.iglesiaId,
        personaId: _esMiembroExistente ? _miembroSeleccionado?.id : null,
        nombreCompleto: _esMiembroExistente
            ? _miembroSeleccionado!.nombreCompleto
            : _nombreCtrl.text.trim(),
        cedula: _esMiembroExistente
            ? _miembroSeleccionado?.cedula
            : (_cedulaCtrl.text.trim().isEmpty ? null : _cedulaCtrl.text.trim()),
        telefono: _esMiembroExistente
            ? _miembroSeleccionado?.telefono
            : (_telefonoCtrl.text.trim().isEmpty ? null : _telefonoCtrl.text.trim()),
        esInvitadoExterno: !_esMiembroExistente,
        grupoId: grp?.id,
        grupoNombre: grp?.nombre,
        redId: grp?.redId,
        redNombre: grp?.redNombre,
        liderResponsableId: grp != null && grp.lideresCedulaIds.isNotEmpty
            ? grp.lideresCedulaIds.first
            : null,
        liderResponsableNombre: nombreLider,
        estado: _confirmarDeInmediato
            ? EstadoInscripcion.confirmado
            : EstadoInscripcion.postulado,
        estadoPago: widget.evento.esGratuito
            ? EstadoPago.gratuito
            : EstadoPago.pendiente,
        montoAbonado: 0.0,
        notas: _notasCtrl.text.trim().isEmpty ? null : _notasCtrl.text.trim(),
        fechaInscripcion: DateTime.now(),
        fechaConfirmacion: _confirmarDeInmediato ? DateTime.now() : null,
        registradoPorUid: widget.uidActual,
      );

      final error = await _service.inscribirPersonaEvento(inscripcion);
      if (error != null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error), backgroundColor: AppColors.error),
          );
        }
      } else {
        widget.onGuardado();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: AppColors.fondoTarjeta,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('➕ Postular a Encuentro / Evento',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Selector de Célula
              const Text('CÉLULA DE ORIGEN',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textoSecundario)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _grupoSeleccionadoId,
                isExpanded: true,
                items: widget.grupos.map((g) {
                  return DropdownMenuItem(
                    value: g.id,
                    child: Text(
                        '${g.nombre} (Líder: ${g.lideresCedulaNombres.join(", ")})',
                        overflow: TextOverflow.ellipsis),
                  );
                }).toList(),
                onChanged: (val) {
                  setState(() {
                    _grupoSeleccionadoId = val;
                    _miembroSeleccionado = null;
                  });
                },
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.fondoInput,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Tipo: Miembro de la Iglesia vs Invitado Nuevo
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Discípulo de Célula')),
                      selected: _esMiembroExistente,
                      selectedColor: AppColors.acento.withValues(alpha: 0.15),
                      labelStyle: TextStyle(
                        fontWeight: _esMiembroExistente
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: _esMiembroExistente
                            ? AppColors.acento
                            : AppColors.textoPrimario,
                      ),
                      onSelected: (v) =>
                          setState(() => _esMiembroExistente = true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Invitado / Visita')),
                      selected: !_esMiembroExistente,
                      selectedColor: AppColors.acento.withValues(alpha: 0.15),
                      labelStyle: TextStyle(
                        fontWeight: !_esMiembroExistente
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: !_esMiembroExistente
                            ? AppColors.acento
                            : AppColors.textoPrimario,
                      ),
                      onSelected: (v) =>
                          setState(() => _esMiembroExistente = false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              if (_esMiembroExistente) ...[
                const Text('SELECCIONAR DISCÍPULO / MIEMBRO *',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textoSecundario)),
                const SizedBox(height: 6),
                StreamBuilder<List<Miembro>>(
                  stream: _service.getMiembros(),
                  builder: (context, snap) {
                    final todos = snap.data ?? [];
                    // Filtrar miembros pertenecientes a esta célula si hay grupo
                    final miembrosGrupo = todos.where((m) {
                      if (_grupoSeleccionadoId == null) return true;
                      final grp = _grupoSeleccionado;
                      return grp?.miembrosIds.contains(m.id) ?? false;
                    }).toList();

                    final opciones = miembrosGrupo.isNotEmpty
                        ? miembrosGrupo
                        : todos;

                    return DropdownButtonFormField<Miembro>(
                      value: _miembroSeleccionado,
                      isExpanded: true,
                      hint: const Text('Elige a un miembro de la lista'),
                      items: opciones.map((m) {
                        return DropdownMenuItem(
                          value: m,
                          child: Text(
                              '${m.nombreCompleto} ${m.cedula.isNotEmpty ? "(${m.cedula})" : ""}',
                              overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                      onChanged: (val) =>
                          setState(() => _miembroSeleccionado = val),
                      validator: (v) => _esMiembroExistente && v == null
                          ? 'Selecciona a un discípulo'
                          : null,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.fondoInput,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    );
                  },
                ),
              ] else ...[
                const Text('NOMBRE COMPLETO DEL INVITADO *',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textoSecundario)),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _nombreCtrl,
                  decoration: InputDecoration(
                    hintText: 'Ej. Carlos Méndez',
                    filled: true,
                    fillColor: AppColors.fondoInput,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (v) =>
                      !_esMiembroExistente && (v == null || v.trim().isEmpty)
                          ? 'Ingresa el nombre del invitado'
                          : null,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('CÉDULA (OPCIONAL)',
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textoSecundario)),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _cedulaCtrl,
                            decoration: InputDecoration(
                              hintText: 'V-12345678',
                              filled: true,
                              fillColor: AppColors.fondoInput,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('TELÉFONO',
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textoSecundario)),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _telefonoCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              hintText: '0414-1234567',
                              filled: true,
                              fillColor: AppColors.fondoInput,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),

              // Confirmar de inmediato
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Confirmar asistencia de inmediato ("Sí va")',
                    style:
                        TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                subtitle: const Text(
                    'Si ya habló con el invitado y confirmó que asistirá al encuentro.',
                    style: TextStyle(
                        fontSize: 11, color: AppColors.textoSecundario)),
                value: _confirmarDeInmediato,
                activeColor: AppColors.exito,
                onChanged: (v) => setState(() => _confirmarDeInmediato = v),
              ),
              const SizedBox(height: 16),

              // Botón Postular
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _guardando ? null : _guardar,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.acento,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _guardando
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('POSTULAR E INVITAR',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
