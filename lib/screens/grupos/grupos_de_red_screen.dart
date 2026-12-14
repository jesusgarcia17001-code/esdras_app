import 'package:flutter/material.dart';
import '../../models/grupo_model.dart';
import '../../models/solicitud_eliminacion_model.dart';
import '../../models/usuario_iglesia_model.dart';
import '../../services/firestore_service.dart';
import '../../services/iglesia_service.dart';
import '../../services/roles_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/red_colors.dart';
import 'formulario_grupo_screen.dart';
import '../asistencias/formulario_reporte_screen.dart';
import '../asistencias/reportes_reuniones_screen.dart';


// ---- PANTALLA DE GRUPOS DE UNA RED ----
// Muestra solo los grupos pequeños que pertenecen a la red indicada.
// Se abre al tocar una tarjeta de red en GruposScreen.
class GruposDeRedScreen extends StatefulWidget {
  final String? redId;
  final String redNombre;

  const GruposDeRedScreen({
    super.key,
    required this.redId,
    required this.redNombre,
  });

  @override
  State<GruposDeRedScreen> createState() =>
      _GruposDeRedScreenState();
}

class _GruposDeRedScreenState extends State<GruposDeRedScreen> {
  final _service = FirestoreService();
  UsuarioIglesia? _usuarioActual;

  @override
  void initState() {
    super.initState();
    _cargarUsuario();
  }

  Future<void> _cargarUsuario() async {
    try {
      final u = await IglesiaService().getUsuario();
      if (u?.iglesiaId != null) {
        final actual =
            await RolesService().getUsuarioActual(u!.iglesiaId!);
        if (mounted) setState(() => _usuarioActual = actual);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Grupo>>(
      stream: _service.getGrupos(),
      builder: (context, snapshot) {
        final todos = snapshot.data ?? [];
        final idsRedesOrdenados = todos
            .map((g) => g.redId)
            .whereType<String>()
            .where((id) => id.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
        final color =
            colorParaRed(widget.redId ?? '', idsRedesOrdenados);
        final grupos =
            todos.where((g) => g.redId == widget.redId).toList();

        return Scaffold(
          backgroundColor: AppColors.fondoPrincipal,
          appBar: AppBar(
            backgroundColor: AppColors.fondoPrincipal,
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10, height: 10,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                Flexible(
                  child: Text(widget.redNombre,
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: () => _abrirFormulario(context),
              ),
            ],
          ),
          body: Builder(
            builder: (context) {
              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.acento));
              }
              if (grupos.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 64, height: 64,
                        decoration: BoxDecoration(
                          color: AppColors.fondoTarjeta,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.borde),
                        ),
                        child: const Icon(
                            Icons.home_work_outlined,
                            color: AppColors.textoSecundario,
                            size: 28),
                      ),
                      const SizedBox(height: 16),
                      Text(
                          'Esta red todavía no tiene grupos '
                          'pequeños',
                          style: const TextStyle(
                              color: AppColors.textoSecundario,
                              fontSize: 15)),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () =>
                            _abrirFormulario(context),
                        child: const Text('Crear grupo en esta red',
                            style: TextStyle(
                                color: AppColors.textoPrimario)),
                      ),
                    ],
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: grupos.length,
                itemBuilder: (_, i) => _tarjetaGrupo(grupos[i]),
              );
            },
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: AppColors.fondoTarjeta,
            onPressed: () => _abrirFormulario(context),
            child: const Icon(Icons.add,
                color: AppColors.textoPrimario),
          ),
        );
      },
    );
  }

  Widget _tarjetaGrupo(Grupo g) {
    final colores = {
      'Activo': AppColors.exito,
      'En formación': AppColors.advertencia,
      'Inactivo': AppColors.error,
    };
    final color = colores[g.estado] ?? AppColors.exito;

    return GestureDetector(
      onTap: () => _verDetalle(g),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppColors.fondoTarjeta,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borde),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.acentoSuave,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borde),
                    ),
                    child: const Icon(Icons.home_work,
                        color: AppColors.textoPrimario,
                        size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(g.nombre,
                            style: const TextStyle(
                                color: AppColors.textoPrimario,
                                fontSize: 15,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 3),
                        Text(
                            'Jueves · ${g.hora} · ${g.direccion}',
                            style: const TextStyle(
                                color: AppColors.textoSecundario,
                                fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: color.withValues(alpha: 0.3)),
                    ),
                    child: Text(g.estado,
                        style: TextStyle(
                            color: color,
                            fontSize: 11,
                            fontWeight: FontWeight.w500)),
                  ),
                ],
              ),
            ),
            Container(height: 0.5, color: AppColors.borde,
                margin: const EdgeInsets.symmetric(
                    horizontal: 16)),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  _miniChip('${g.lideresLineaIds.length} Línea'),
                  const SizedBox(width: 8),
                  _miniChip('${g.lideresCedulaIds.length} Cédula'),
                  const SizedBox(width: 8),
                  _miniChip('${g.miembrosIds.length} Miembros'),
                  const Spacer(),
                  const Icon(Icons.chevron_right,
                      color: AppColors.textoTerciario, size: 18),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniChip(String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.acentoSuave,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borde),
      ),
      child: Text(texto,
          style: const TextStyle(
              color: AppColors.textoSecundario,
              fontSize: 10)),
    );
  }

  void _verDetalle(Grupo g) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.fondoSecundario,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _fichaGrupo(g),
    );
  }

  Widget _fichaGrupo(Grupo g) {
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      expand: false,
      builder: (_, ctrl) => SingleChildScrollView(
        controller: ctrl,
        padding: const EdgeInsets.all(20),
        child: Column(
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
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(g.nombre,
                      style: const TextStyle(
                          color: AppColors.textoPrimario,
                          fontSize: 20,
                          fontWeight: FontWeight.bold)),
                ),
                PopupMenuButton(
                  icon: const Icon(Icons.more_vert,
                      color: AppColors.textoSecundario),
                  color: AppColors.fondoTarjeta,
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                        value: 'editar',
                        child: Text('Editar',
                            style: TextStyle(
                                color: AppColors.textoPrimario))),
                    const PopupMenuItem(
                        value: 'eliminar',
                        child: Text('Eliminar',
                            style: TextStyle(
                                color: AppColors.error))),
                  ],
                  onSelected: (v) {
                    Navigator.pop(context);
                    if (v == 'editar') {
                      _abrirFormulario(context, grupo: g);
                    }
                    if (v == 'eliminar') {
                      _confirmarEliminar(g);
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text('Jueves · ${g.hora} · ${g.direccion}',
                style: const TextStyle(
                    color: AppColors.textoSecundario,
                    fontSize: 13)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.acento,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.playlist_add_check, size: 18),
                    label: const Text('Tomar Asistencia',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FormularioReporteScreen(
                            grupoPreseleccionado: g,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                    side: const BorderSide(color: AppColors.borde),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.history, size: 18, color: AppColors.textoSecundario),
                  label: const Text('Reportes',
                      style: TextStyle(fontSize: 12, color: AppColors.textoPrimario)),
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ReportesReunionesScreen(
                          grupoIdFiltro: g.id,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),

            _seccionFicha('LÍDERES DE LÍNEA'),
            if (g.lideresLineaNombres.isEmpty)
              _sinDatos('Sin líderes de línea asignados')
            else
              ...g.lideresLineaNombres
                  .map((n) => _chipPersona(n,
                      Icons.supervisor_account)),
            const SizedBox(height: 16),

            _seccionFicha('LÍDERES DE CÉDULA'),
            if (g.lideresCedulaNombres.isEmpty)
              _sinDatos('Sin líderes de cédula asignados')
            else
              ...g.lideresCedulaNombres
                  .map((n) => _chipPersona(n, Icons.person)),
            const SizedBox(height: 16),

            _seccionFicha('NUEVOS CREYENTES'),
            if (g.miembrosNombres.isEmpty)
              _sinDatos('Sin miembros asignados')
            else
              ...g.miembrosNombres.map((n) =>
                  _chipPersona(n, Icons.person_outline)),
          ],
        ),
      ),
    );
  }

  Widget _seccionFicha(String titulo) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(titulo,
          style: const TextStyle(
              color: AppColors.textoTerciario,
              fontSize: 10,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w600)),
    );
  }

  Widget _chipPersona(String nombre, IconData icono) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.fondoTarjeta,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borde),
      ),
      child: Row(
        children: [
          Container(
            width: 34, height: 34,
            decoration: BoxDecoration(
              color: AppColors.acentoSuave,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borde),
            ),
            child: Icon(icono,
                color: AppColors.textoPrimario, size: 16),
          ),
          const SizedBox(width: 10),
          Text(nombre,
              style: const TextStyle(
                  color: AppColors.textoPrimario,
                  fontSize: 13)),
        ],
      ),
    );
  }

  Widget _sinDatos(String texto) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(texto,
          style: const TextStyle(
              color: AppColors.textoTerciario, fontSize: 12)),
    );
  }

  Future<void> _confirmarEliminar(Grupo g) async {
    final nivelRol = _usuarioActual?.nivelRol ?? 99;

    // 1. Validar si ya existe solicitud pendiente
    final yaPendiente = g.id != null
        ? await _service.tieneSolicitudPendiente(g.id!)
        : false;

    if (!mounted) return;

    if (yaPendiente) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Esta célula ya tiene una solicitud de eliminación pendiente de revisión.'),
          backgroundColor: AppColors.advertencia,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // 2. Líder de Célula o sin rol superior (Nivel > 4): Sin permisos
    if (nivelRol > 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No tienes permisos para eliminar células.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // 3. Líder de Línea (Nivel 4): Justificación obligatoria
    if (nivelRol == 4) {
      final motivoCtrl = TextEditingController();
      final formKey = GlobalKey<FormState>();

      final enviar = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.fondoSecundario,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          title: const Text('Solicitar eliminación de célula',
              style: TextStyle(
                  color: AppColors.textoPrimario,
                  fontWeight: FontWeight.bold)),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Como Líder de Línea, debes justificar la eliminación del grupo "${g.nombre}" para que el Pastor o Líder Principal la autorice:',
                  style: const TextStyle(
                      color: AppColors.textoSecundario, fontSize: 13),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: motivoCtrl,
                  maxLines: 3,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText:
                        'Explica la razón (ej. Célula fusionada, cierre acordado...)',
                    filled: true,
                    fillColor: AppColors.fondoInput,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColors.borde),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().length < 10) {
                      return 'La justificación debe tener al menos 10 caracteres';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar',
                  style: TextStyle(color: AppColors.textoSecundario)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.acento,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(ctx, true);
                }
              },
              child: const Text('Enviar Solicitud'),
            ),
          ],
        ),
      );

      if (enviar != true || !mounted) return;

      final solicitud = SolicitudEliminacion(
        tipoElemento: 'grupo',
        elementoId: g.id!,
        elementoNombre: g.nombre,
        elementoDetalle:
            widget.redNombre.isNotEmpty ? 'Red: ${widget.redNombre}' : null,
        solicitanteId: _usuarioActual?.uid ?? '',
        solicitanteNombre:
            _usuarioActual?.nombreCompleto ?? 'Líder de Línea',
        solicitanteRol: _usuarioActual?.rolNombre ?? 'Líder de Línea',
        motivo: motivoCtrl.text.trim(),
        fechaSolicitud: DateTime.now(),
      );

      final error = await _service.crearSolicitudEliminacion(solicitud);

      if (!mounted) return;

      if (error == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Solicitud de eliminación de célula enviada para aprobación del Pastor o Líder Principal'),
            backgroundColor: AppColors.info,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al enviar solicitud: $error'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    // 4. Niveles 1, 2 y 3 (Super Admin, Pastor, Líder Principal): Eliminación directa
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.fondoSecundario,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text('Eliminar grupo',
            style: TextStyle(color: AppColors.textoPrimario)),
        content: Text('¿Eliminar el grupo "${g.nombre}"?',
            style: const TextStyle(color: AppColors.textoSecundario)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar',
                style: TextStyle(color: AppColors.textoSecundario)),
          ),
          TextButton(
            onPressed: () {
              _service.eliminarGrupo(g.id!);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Grupo eliminado'),
                  backgroundColor: AppColors.exito,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Eliminar',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  void _abrirFormulario(BuildContext context,
      {Grupo? grupo}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.fondoSecundario,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FormularioGrupo(
        grupo: grupo,
        redIdInicial: widget.redId,
        redNombreInicial: widget.redNombre,
        onGuardar: (g) async {
          if (grupo == null) {
            await _service.agregarGrupo(g);
          } else {
            await _service.actualizarGrupo(grupo.id!, g);
          }
          if (!context.mounted) return;
          Navigator.pop(context);
        },
      ),
    );
  }
}
