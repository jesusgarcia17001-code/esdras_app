import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/grupo_model.dart';
import '../../models/miembro_model.dart';
import '../../models/rol_model.dart';
import '../../models/solicitud_eliminacion_model.dart';
import '../../models/usuario_iglesia_model.dart';
import '../../models/academia_model.dart';
import '../../services/firestore_service.dart';
import '../../services/iglesia_service.dart';
import '../../services/roles_service.dart';
import '../../theme/app_theme.dart';
import 'formulario_miembro_screen.dart';
import '../../widgets/tarjeta_asistencia_miembro.dart';

class PerfilMiembroScreen extends StatefulWidget {
  final Miembro miembro;
  const PerfilMiembroScreen({super.key, required this.miembro});

  @override
  State<PerfilMiembroScreen> createState() => _PerfilMiembroScreenState();
}

class _PerfilMiembroScreenState extends State<PerfilMiembroScreen> {
  final _firestoreService = FirestoreService();
  final _rolesService = RolesService();
  final _iglesiaService = IglesiaService();

  late Miembro _miembro;
  UsuarioIglesia? _usuarioActual;
  bool _tieneSolicitudPendiente = false;
  Grupo? _celulaAsignada;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _miembro = widget.miembro;
    _cargarEstado();
  }

  bool get _puedeGestionarVinculacion {
    if (_usuarioActual == null) return false;
    return _usuarioActual!.tienePermiso(Permiso.controlTotal) ||
        _usuarioActual!.tienePermiso(Permiso.vincularCuentas) ||
        _usuarioActual!.nivelRol <= 2;
  }

  Future<void> _cargarEstado() async {
    try {
      final u = await _iglesiaService.getUsuario();
      if (u?.iglesiaId != null) {
        final usuario =
            await _rolesService.getUsuarioActual(u!.iglesiaId!);
        final pendiente = _miembro.id != null
            ? await _firestoreService
                .tieneSolicitudPendiente(_miembro.id!)
            : false;

        Grupo? celula;
        Miembro miembroFresca = _miembro;
        if (_miembro.id != null) {
          try {
            final f = await _firestoreService.getMiembroPorId(_miembro.id!);
            if (f != null) miembroFresca = f;

            final grupos = await _firestoreService.getGrupos().first;
            celula = grupos.firstWhere((g) =>
                g.miembrosIds.contains(_miembro.id!) ||
                g.lideresCedulaIds.contains(_miembro.id!) ||
                g.lideresLineaIds.contains(_miembro.id!));
          } catch (_) {}
        }

        if (mounted) {
          setState(() {
            _miembro = miembroFresca;
            _usuarioActual = usuario;
            _tieneSolicitudPendiente = pendiente;
            _celulaAsignada = celula;
            _cargando = false;
          });
        }
      } else {
        if (mounted) setState(() => _cargando = false);
      }
    } catch (_) {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _mostrarDialogoVinculacion() async {
    final usuarioSeleccionado = await showModalBottomSheet<UsuarioIglesia>(
      context: context,
      backgroundColor: AppColors.fondoTarjeta,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        String busqueda = '';
        return StatefulBuilder(
          builder: (dialogCtx, setModalState) {
            return StreamBuilder<List<UsuarioIglesia>>(
              stream: _firestoreService.getUsuariosSinVincular(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const SizedBox(
                    height: 250,
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.acento),
                    ),
                  );
                }

                final usuarios = snapshot.data!;
                final filtrados = busqueda.isEmpty
                    ? usuarios
                    : usuarios
                        .where((u) =>
                            u.nombreCompleto.toLowerCase().contains(busqueda) ||
                            u.email.toLowerCase().contains(busqueda))
                        .toList();

                return Padding(
                  padding: EdgeInsets.only(
                    left: 20,
                    right: 20,
                    top: 20,
                    bottom: MediaQuery.of(dialogCtx).viewInsets.bottom + 20,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(dialogCtx).size.height * 0.75,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: AppColors.borde,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Vincular con cuenta de la App',
                          style: TextStyle(
                            color: AppColors.textoPrimario,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Selecciona la cuenta registrada que corresponde a "${_miembro.nombreCompleto}":',
                          style: const TextStyle(
                            color: AppColors.textoSecundario,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (usuarios.isNotEmpty)
                          TextField(
                            style: const TextStyle(
                              color: AppColors.textoPrimario,
                              fontSize: 13,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Buscar por nombre o correo...',
                              hintStyle: const TextStyle(
                                color: AppColors.textoTerciario,
                                fontSize: 13,
                              ),
                              prefixIcon: const Icon(Icons.search,
                                  color: AppColors.textoTerciario, size: 18),
                              filled: true,
                              fillColor: AppColors.fondoInput,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                            ),
                            onChanged: (v) => setModalState(
                                () => busqueda = v.trim().toLowerCase()),
                          ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: usuarios.isEmpty
                              ? const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(24.0),
                                    child: Text(
                                      'No hay cuentas digitales sin vincular en esta iglesia.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: AppColors.textoTerciario,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                )
                              : filtrados.isEmpty
                                  ? const Center(
                                      child: Text(
                                        'No se encontraron coincidencias',
                                        style: TextStyle(
                                          color: AppColors.textoTerciario,
                                          fontSize: 13,
                                        ),
                                      ),
                                    )
                                  : ListView.separated(
                                      shrinkWrap: true,
                                      itemCount: filtrados.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(height: 8),
                                      itemBuilder: (_, i) {
                                        final u = filtrados[i];
                                        return Container(
                                          decoration: BoxDecoration(
                                            color: AppColors.fondoInput,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                                color: AppColors.borde),
                                          ),
                                          child: ListTile(
                                            leading: CircleAvatar(
                                              backgroundColor:
                                                  AppColors.acentoSuave,
                                              child: Text(
                                                u.nombreCompleto.isNotEmpty
                                                    ? u.nombreCompleto[0]
                                                        .toUpperCase()
                                                    : '?',
                                                style: const TextStyle(
                                                  color: AppColors.acento,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            title: Text(
                                              u.nombreCompleto,
                                              style: const TextStyle(
                                                color: AppColors.textoPrimario,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            subtitle: Text(
                                              '${u.email} • Rol: ${u.rolNombre}',
                                              style: const TextStyle(
                                                color: AppColors.textoSecundario,
                                                fontSize: 11,
                                              ),
                                            ),
                                            trailing: const Icon(
                                              Icons.link,
                                              color: AppColors.acento,
                                              size: 20,
                                            ),
                                            onTap: () =>
                                                Navigator.pop(dialogCtx, u),
                                          ),
                                        );
                                      },
                                    ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );

    if (usuarioSeleccionado == null || !mounted || _miembro.id == null) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.fondoTarjeta,
        title: const Text(
          'Confirmar vinculación',
          style: TextStyle(color: AppColors.textoPrimario),
        ),
        content: Text(
          '¿Vincular la cuenta digital de "${usuarioSeleccionado.nombreCompleto}" (${usuarioSeleccionado.email}) con la ficha de "${_miembro.nombreCompleto}"?',
          style: const TextStyle(color: AppColors.textoSecundario),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.acento),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Vincular'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted || _miembro.id == null) return;

    final error = await _firestoreService.vincularMiembroConUsuario(
      miembroId: _miembro.id!,
      usuarioUid: usuarioSeleccionado.uid,
      rolId: usuarioSeleccionado.rolId,
      rolNombre: usuarioSeleccionado.rolNombre,
      nivelRol: usuarioSeleccionado.nivelRol,
    );

    if (!mounted) return;

    if (error == null) {
      await _cargarEstado();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cuenta digital vinculada exitosamente'),
          backgroundColor: AppColors.exito,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al vincular: $error'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _desvincularCuentaDigital() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.fondoTarjeta,
        title: const Text('Desvincular cuenta digital',
            style: TextStyle(color: AppColors.textoPrimario)),
        content: Text(
          '¿Deseas desvincular la cuenta digital de "${_miembro.nombreCompleto}"? La persona seguirá en la lista de miembros de la iglesia pero perderá el acceso vinculado a esta ficha.',
          style: const TextStyle(color: AppColors.textoSecundario),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Desvincular'),
          ),
        ],
      ),
    );

    if (confirmar == true && _miembro.id != null) {
      final error = await _firestoreService.desvincularMiembroDeUsuario(
        miembroId: _miembro.id!,
        usuarioUid: _miembro.usuarioUid,
      );

      if (!mounted) return;

      if (error == null) {
        await _cargarEstado();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cuenta digital desvinculada'),
            backgroundColor: AppColors.exito,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al desvincular: $error'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _gestionarEliminacion() async {
    final miembro = _miembro;
    final nivelRol = _usuarioActual?.nivelRol ?? 99;

    // 1. Si ya tiene solicitud pendiente
    if (_tieneSolicitudPendiente) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Este creyente ya tiene una solicitud de eliminación pendiente de revisión.'),
          backgroundColor: AppColors.advertencia,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // 2. Líder de Célula / Creyente (Nivel > 4): No tiene permisos
    if (nivelRol > 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No tienes permisos para eliminar creyentes.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // 3. Líder de Línea (Nivel 4): Debe justificar obligatoriamente
    if (nivelRol == 4) {
      final motivoCtrl = TextEditingController();
      final formKey = GlobalKey<FormState>();

      final enviar = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.fondoSecundario,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Solicitar eliminación',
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
                  'Como Líder de Línea, debes justificar la eliminación de "${miembro.nombreCompleto}" para que el Pastor o Líder Principal la autorice:',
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
                      'Explica la razón (ej. Cambio de congregación, traslado...)',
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
        tipoElemento: 'miembro',
        elementoId: miembro.id!,
        elementoNombre: miembro.nombreCompleto,
        elementoDetalle:
            miembro.cedula.isNotEmpty ? 'Cédula: ${miembro.cedula}' : null,
        solicitanteId: _usuarioActual?.uid ?? '',
        solicitanteNombre:
            _usuarioActual?.nombreCompleto ?? 'Líder de Línea',
        solicitanteRol: _usuarioActual?.rolNombre ?? 'Líder de Línea',
        motivo: motivoCtrl.text.trim(),
        fechaSolicitud: DateTime.now(),
      );

      final error =
          await _firestoreService.crearSolicitudEliminacion(solicitud);

      if (!mounted) return;

      if (error == null) {
        setState(() => _tieneSolicitudPendiente = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Solicitud de eliminación enviada para aprobación del Pastor o Líder Principal'),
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

    // 4. Niveles 1, 2 y 3 (Super Admin, Pastor, Líder Principal): Eliminación Directa
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.fondoTarjeta,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Eliminar miembro',
            style: TextStyle(color: AppColors.textoPrimario)),
        content: Text(
          '¿Seguro que quieres eliminar a '
          '${miembro.nombreCompleto}? Esta acción no se puede deshacer.',
          style: const TextStyle(color: AppColors.textoSecundario),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmar == true && mounted) {
      await _firestoreService.eliminarMiembro(miembro.id!);
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Miembro eliminado'),
            backgroundColor: AppColors.exito,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final miembro = _miembro;

    return Scaffold(
      backgroundColor: AppColors.fondoPrincipal,
      appBar: AppBar(
        backgroundColor: AppColors.fondoPrincipal,
        title: const Text('Perfil del miembro'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FormularioMiembroScreen(
                    miembro: miembro,
                    onGuardar: (m) async {
                      final service = FirestoreService();
                      await service.actualizarMiembro(
                          miembro.id!, m);
                      return miembro.id;
                    },
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: Icon(
              _tieneSolicitudPendiente
                  ? Icons.hourglass_top_rounded
                  : Icons.delete_outline,
              color: _tieneSolicitudPendiente
                  ? AppColors.advertencia
                  : AppColors.error,
            ),
            tooltip: _tieneSolicitudPendiente
                ? 'Eliminación pendiente de autorización'
                : 'Eliminar creyente',
            onPressed: _cargando ? null : _gestionarEliminacion,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner informativo si hay solicitud pendiente
            if (_tieneSolicitudPendiente) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: AppColors.advertencia.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.advertencia.withValues(alpha: 0.4)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.hourglass_empty_rounded,
                        color: AppColors.advertencia, size: 22),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Solicitud de eliminación pendiente de revisión por el Pastor o Líder Principal.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.advertencia,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            Center(
              child: Column(
                children: [
                  Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      color: AppColors.fondoTarjeta,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.borde),
                    ),
                    child: miembro.fotoUrl != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(23),
                            child: Image.network(miembro.fotoUrl!,
                                fit: BoxFit.cover))
                        : Center(
                            child: Text(
                              miembro.nombreCompleto.isNotEmpty
                                  ? miembro.nombreCompleto[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                  color: AppColors.textoPrimario,
                                  fontSize: 36,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),
                  Text(miembro.nombreCompleto,
                      style: const TextStyle(
                          color: AppColors.textoPrimario,
                          fontSize: 20,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (miembro.tieneAccesoApp)
                        _badgePerfil('📱 App · ${miembro.rolNombre ?? "Usuario"}',
                            color: const Color(0xFF6B5EFF)),
                      ...miembro.redesNombres.isEmpty
                          ? [
                              _badgePerfil(
                                !miembro.esLider ? '⚠️ Sin red' : 'Sin red',
                                color: !miembro.esLider
                                    ? AppColors.advertencia
                                    : null,
                              )
                            ]
                          : miembro.redesNombres
                              .map((r) => _badgePerfil(r)),
                      if (_celulaAsignada != null)
                        _badgePerfil('🏠 ${_celulaAsignada!.nombre}',
                            color: AppColors.info),
                      if (!miembro.esLider &&
                          miembro.redesNombres.isNotEmpty &&
                          _celulaAsignada == null)
                        _badgePerfil('⚠️ Sin Célula',
                            color: AppColors.advertencia),
                      if (miembro.bautizado)
                        _badgePerfil('✓ Bautizado', color: AppColors.exito),
                      _badgePerfil(miembro.estado,
                          color: miembro.estado == 'Activo'
                              ? AppColors.exito
                              : AppColors.error),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            _seccion('INFORMACIÓN PERSONAL', [
              if (miembro.cedula.isNotEmpty)
                _fila('Cédula', miembro.cedula),
              if (miembro.fechaNacimiento != null)
                _fila(
                    'Fecha de nacimiento',
                    DateFormat('dd/MM/yyyy')
                        .format(miembro.fechaNacimiento!)),
              if (miembro.fechaNacimiento != null)
                _fila('Edad', '${miembro.edad} años'),
              _fila('Género', miembro.genero),
              _fila('Estado civil', miembro.estadoCivil),
            ]),
            const SizedBox(height: 16),
            _seccion('CONTACTO', [
              if (miembro.telefono.isNotEmpty)
                _fila('Teléfono', miembro.telefono),
              if (miembro.email.isNotEmpty)
                _fila('Correo electrónico', miembro.email),
              if (miembro.direccion.isNotEmpty)
                _fila('Dirección', miembro.direccion),
            ]),
            const SizedBox(height: 16),
            _seccion('VIDA ESPIRITUAL', [
              _fila('Redes', miembro.redesTexto),
              _fila(
                'Célula / Grupo',
                _celulaAsignada?.nombre ??
                    (miembro.grupoNombre != null &&
                            miembro.grupoNombre!.isNotEmpty
                        ? miembro.grupoNombre!
                        : (miembro.esLider
                            ? 'No aplica'
                            : (miembro.redesNombres.isNotEmpty
                                ? 'Sin célula asignada'
                                : 'No asignada'))),
              ),
              if (miembro.liderAsignadoNombre != null &&
                  miembro.liderAsignadoNombre!.isNotEmpty)
                _fila('Líder asignado', miembro.liderAsignadoNombre!),
              if (miembro.rolIglesia.isNotEmpty)
                _fila('Rol en la iglesia', miembro.rolIglesia),
              if (miembro.ministerios.isNotEmpty)
                _fila('Ministerios', miembro.ministerios.join(', ')),
              _fila('Fecha de ingreso',
                  DateFormat('dd/MM/yyyy').format(miembro.fechaIngreso)),
            ]),
            if (miembro.id != null) ...[
              const SizedBox(height: 16),
              const Padding(
                padding: EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  'DESEMPEÑO Y ASISTENCIA',
                  style: TextStyle(
                    color: AppColors.textoSecundario,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              TarjetaAsistenciaMiembro(miembroId: miembro.id!),
              const SizedBox(height: 16),
              _seccionAcademia(miembro),
              if (_usuarioActual != null && _usuarioActual!.nivelRol <= 2) ...[
                const SizedBox(height: 16),
                _seccionAcompanamientoPastoral(miembro),
              ],
            ],
            const SizedBox(height: 16),
            _seccion('ACCESO A LA APP / CUENTA DIGITAL', [
              _fila(
                'Cuenta digital',
                miembro.tieneAccesoApp ? 'Activa / Vinculada' : 'Sin cuenta (Solo ficha)',
              ),
              if (miembro.tieneAccesoApp) ...[
                _fila('Rol asignado', miembro.rolNombre ?? 'Usuario'),
                if (miembro.usuarioUid != null)
                  _fila('ID de usuario', miembro.usuarioUid!),
              ],
              if (_puedeGestionarVinculacion)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: SizedBox(
                    width: double.infinity,
                    child: miembro.tieneAccesoApp
                        ? OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.error,
                              side: const BorderSide(color: AppColors.error),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(Icons.link_off, size: 18),
                            label: const Text('Desvincular cuenta digital'),
                            onPressed: _desvincularCuentaDigital,
                          )
                        : ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF6B5EFF),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(Icons.link, size: 18),
                            label: const Text('Vincular a cuenta de la app'),
                            onPressed: _mostrarDialogoVinculacion,
                          ),
                  ),
                ),
            ]),
            const SizedBox(height: 16),
            _seccion('INFORMACIÓN LABORAL', [
              _fila('¿Trabaja actualmente?',
                  miembro.trabaja ? 'Sí' : 'No'),
              if (miembro.profesion.isNotEmpty)
                _fila('Profesión u oficio', miembro.profesion),
              if (miembro.lugarTrabajo.isNotEmpty)
                _fila('Lugar de trabajo', miembro.lugarTrabajo),
            ]),
            if (miembro.notas.isNotEmpty) ...[
              const SizedBox(height: 16),
              _seccion('OBSERVACIONES', [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(miembro.notas,
                      style: const TextStyle(
                          color: AppColors.textoPrimario,
                          fontSize: 14,
                          height: 1.5)),
                ),
              ]),
            ],
            const SizedBox(height: 16),
            _seccion('REGISTRO', [
              _fila('Fecha de registro',
                  DateFormat('dd/MM/yyyy').format(miembro.fechaRegistro)),
              if (miembro.ultimoEditorNombre != null &&
                  miembro.ultimoEditorNombre!.isNotEmpty)
                _fila('Última edición por', miembro.ultimoEditorNombre!),
              if (miembro.fechaUltimaModificacion != null)
                _fila(
                  'Fecha de última edición',
                  DateFormat('dd/MM/yyyy HH:mm')
                      .format(miembro.fechaUltimaModificacion!),
                ),
            ]),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _seccionAcademia(Miembro miembro) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'TRAYECTORIA EN ACADEMIA DE LÍDERES',
            style: TextStyle(
              color: AppColors.textoSecundario,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
        ),
        StreamBuilder<List<NivelAcademia>>(
          stream: _firestoreService.getNiveles(),
          builder: (context, snapshotNiveles) {
            final niveles = snapshotNiveles.data ?? [];
            final nivelActual = niveles.cast<NivelAcademia?>().firstWhere(
                  (n) => n?.alumnosIds.contains(miembro.id) ?? false,
                  orElse: () => null,
                );

            return StreamBuilder<List<RegistroAvanceAlumno>>(
              stream: _firestoreService.getHistorialAvancesAlumno(miembro.id!),
              builder: (context, snapshotAvances) {
                final avances = snapshotAvances.data ?? [];
                final esGraduado = avances.any((a) => a.esGraduacion);

                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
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
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFBBF24).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.school,
                                color: Color(0xFFFBBF24), size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  esGraduado
                                      ? '🎓 Graduado de la Academia'
                                      : (nivelActual != null
                                          ? nivelActual.nombre
                                          : 'Sin nivel activo'),
                                  style: const TextStyle(
                                    color: AppColors.textoPrimario,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  esGraduado
                                      ? 'Completó los 4 niveles de formación'
                                      : (nivelActual != null
                                          ? 'Cursando actualmente · Escala 0 a 20 pts'
                                          : 'No inscrito en clases activas'),
                                  style: const TextStyle(
                                    color: AppColors.textoTerciario,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (nivelActual != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Activo',
                                style: TextStyle(
                                  color: Color(0xFF10B981),
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (avances.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        const Divider(color: AppColors.borde, height: 1),
                        const SizedBox(height: 10),
                        const Text(
                          'HISTORIAL DE PROMOCIONES Y NIVELES',
                          style: TextStyle(
                            color: AppColors.textoTerciario,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...avances.map((av) {
                          final fecha = DateFormat('dd/MM/yyyy').format(av.fechaPromocion);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Icon(
                                  av.esGraduacion ? Icons.workspace_premium : Icons.check_circle,
                                  color: av.esGraduacion
                                      ? const Color(0xFFFBBF24)
                                      : const Color(0xFF60A5FA),
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    av.esGraduacion
                                        ? 'Graduación Final'
                                        : '${av.nivelOrigenNombre} ➔ ${av.nivelDestinoNombre ?? "Aprobado"}',
                                    style: const TextStyle(
                                      color: AppColors.textoPrimario,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                Text(
                                  'Nota: ${av.promedioFinal.toStringAsFixed(1)}/20 · $fecha',
                                  style: const TextStyle(
                                    color: AppColors.textoTerciario,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _seccionAcompanamientoPastoral(Miembro miembro) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Padding(
              padding: EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                'ACOMPAÑAMIENTO PASTORAL (CONFIDENCIAL)',
                style: TextStyle(
                  color: Color(0xFFFBBF24),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            GestureDetector(
              onTap: () => _abrirModalNotaPastoral(miembro),
              child: const Padding(
                padding: EdgeInsets.only(right: 4, bottom: 8),
                child: Text(
                  '+ Agregar nota',
                  style: TextStyle(
                    color: Color(0xFFFBBF24),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.fondoTarjeta,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFFBBF24).withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Estado de integración:',
                    style: TextStyle(color: AppColors.textoSecundario, fontSize: 13),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => _cambiarEstadoIntegracion(miembro),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFBBF24).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFBBF24).withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatearEstadoIntegracion(miembro.estadoIntegracion),
                            style: const TextStyle(
                              color: Color(0xFFFBBF24),
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.arrow_drop_down, color: Color(0xFFFBBF24), size: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'NOTAS PASTORALES Y SEGUIMIENTO:',
                style: TextStyle(
                  color: AppColors.textoTerciario,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.fondoPrincipal,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borde),
                ),
                child: Text(
                  miembro.notas.isEmpty
                      ? 'No hay notas pastorales registradas para este miembro.'
                      : miembro.notas,
                  style: const TextStyle(
                    color: AppColors.textoPrimario,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatearEstadoIntegracion(String? estado) {
    switch (estado) {
      case 'nuevo_creyente':
        return '🌱 Nuevo creyente';
      case 'en_consolidacion':
        return '🤝 En consolidación';
      case 'miembro_activo':
        return '✓ Miembro activo';
      case 'lider':
        return '⭐ Líder';
      case 'inactivo':
        return '⚠️ Inactivo';
      default:
        return '✓ Miembro activo';
    }
  }

  void _cambiarEstadoIntegracion(Miembro miembro) {
    final opciones = [
      {'val': 'nuevo_creyente', 'label': '🌱 Nuevo creyente'},
      {'val': 'en_consolidacion', 'label': '🤝 En consolidación'},
      {'val': 'miembro_activo', 'label': '✓ Miembro activo'},
      {'val': 'lider', 'label': '⭐ Líder'},
      {'val': 'inactivo', 'label': '⚠️ Inactivo'},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.fondoTarjeta,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Seleccionar Estado de Integración',
                style: TextStyle(
                  color: AppColors.textoPrimario,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 12),
              ...opciones.map((op) {
                final seleccionada = miembro.estadoIntegracion == op['val'];
                return ListTile(
                  title: Text(
                    op['label']!,
                    style: TextStyle(
                      color: seleccionada ? const Color(0xFFFBBF24) : AppColors.textoPrimario,
                      fontWeight: seleccionada ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  trailing: seleccionada
                      ? const Icon(Icons.check, color: Color(0xFFFBBF24))
                      : null,
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _firestoreService.actualizarEstadoIntegracion(
                      miembroId: miembro.id!,
                      nuevoEstado: op['val']!,
                    );
                    await _cargarEstado();
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _abrirModalNotaPastoral(Miembro miembro) {
    final notaCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.fondoTarjeta,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Añadir Nota Pastoral Confidencial',
              style: TextStyle(
                color: AppColors.textoPrimario,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Esta nota solo será visible para el Pastor y el Super Admin.',
              style: TextStyle(color: AppColors.textoTerciario, fontSize: 12),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: notaCtrl,
              maxLines: 4,
              style: const TextStyle(color: AppColors.textoPrimario),
              decoration: InputDecoration(
                hintText: 'Detalles del acompañamiento, visita o consejería pastoral...',
                hintStyle: const TextStyle(color: AppColors.textoTerciario, fontSize: 13),
                filled: true,
                fillColor: AppColors.fondoPrincipal,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.borde),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFBBF24),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () async {
                  final txt = notaCtrl.text.trim();
                  if (txt.isEmpty) return;
                  Navigator.pop(ctx);
                  await _firestoreService.agregarNotaPastoral(
                    miembroId: miembro.id!,
                    nota: txt,
                    autorNombre: _usuarioActual?.nombreCompleto ?? 'Pastor',
                  );
                  await _cargarEstado();
                },
                child: const Text(
                  'Guardar Nota Confidencial',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _seccion(String titulo, List<Widget> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(titulo,
              style: const TextStyle(
                  color: AppColors.textoSecundario,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2)),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.fondoTarjeta,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borde),
          ),
          child: Column(children: items),
        ),
      ],
    );
  }

  static Widget _fila(String label, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Text(label,
              style: const TextStyle(
                  color: AppColors.textoSecundario, fontSize: 13)),
          const Spacer(),
          Flexible(
            child: Text(valor,
                textAlign: TextAlign.right,
                style: const TextStyle(
                    color: AppColors.textoPrimario,
                    fontSize: 13,
                    fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }

  static Widget _badgePerfil(String texto, {Color? color}) {
    final baseColor = color ?? AppColors.textoSecundario;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: baseColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: baseColor.withValues(alpha: 0.3)),
      ),
      child: Text(texto,
          style: TextStyle(
              color: baseColor,
              fontSize: 12,
              fontWeight: FontWeight.w500)),
    );
  }
}