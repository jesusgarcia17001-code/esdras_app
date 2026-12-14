import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/solicitud_eliminacion_model.dart';
import '../models/usuario_iglesia_model.dart';
import '../services/firestore_service.dart';
import '../services/iglesia_service.dart';
import '../services/roles_service.dart';
import '../theme/app_theme.dart';

class SolicitudesEliminacionScreen extends StatefulWidget {
  const SolicitudesEliminacionScreen({super.key});

  @override
  State<SolicitudesEliminacionScreen> createState() =>
      _SolicitudesEliminacionScreenState();
}

class _SolicitudesEliminacionScreenState
    extends State<SolicitudesEliminacionScreen> {
  final _firestoreService = FirestoreService();
  final _rolesService = RolesService();
  final _iglesiaService = IglesiaService();

  UsuarioIglesia? _usuarioActual;
  bool _cargandoUsuario = true;

  @override
  void initState() {
    super.initState();
    _cargarUsuario();
  }

  Future<void> _cargarUsuario() async {
    try {
      final u = await _iglesiaService.getUsuario();
      if (u?.iglesiaId != null) {
        final actual =
            await _rolesService.getUsuarioActual(u!.iglesiaId!);
        if (mounted) {
          setState(() {
            _usuarioActual = actual;
            _cargandoUsuario = false;
          });
        }
      } else {
        if (mounted) setState(() => _cargandoUsuario = false);
      }
    } catch (_) {
      if (mounted) setState(() => _cargandoUsuario = false);
    }
  }

  Future<void> _aprobar(SolicitudEliminacion solicitud) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.fondoSecundario,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Confirmar eliminación',
            style: TextStyle(
                color: AppColors.textoPrimario, fontWeight: FontWeight.bold)),
        content: Text(
          '¿Estás seguro de que deseas autorizar y eliminar definitivamente '
          '${solicitud.tipoElemento == "miembro" ? "al creyente" : "la célula"} "${solicitud.elementoNombre}"?\n\n'
          'Esta acción no se puede deshacer.',
          style: const TextStyle(color: AppColors.textoSecundario),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar',
                style: TextStyle(color: AppColors.textoSecundario)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Aprobar y Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    final error = await _firestoreService.aprobarSolicitudEliminacion(
      solicitud: solicitud,
      resolutorId: _usuarioActual?.uid ?? '',
      resolutorNombre: _usuarioActual?.nombreCompleto ?? 'Pastor/Líder Principal',
    );

    if (!mounted) return;

    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '${solicitud.tipoElemento == "miembro" ? "Creyente" : "Célula"} eliminado correctamente'),
          backgroundColor: AppColors.exito,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al procesar: $error'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _rechazar(SolicitudEliminacion solicitud) async {
    final motivoCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.fondoSecundario,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Rechazar solicitud',
            style: TextStyle(
                color: AppColors.textoPrimario, fontWeight: FontWeight.bold)),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Indica la razón por la que se rechaza la eliminación de "${solicitud.elementoNombre}":',
                style: const TextStyle(color: AppColors.textoSecundario),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: motivoCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Ej. Se debe transferir a otra célula primero...',
                  filled: true,
                  fillColor: AppColors.fondoInput,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.borde),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.trim().length < 5) {
                    return 'Ingresa al menos 5 caracteres';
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
              backgroundColor: AppColors.textoSecundario,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Rechazar Solicitud'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    final error = await _firestoreService.rechazarSolicitudEliminacion(
      solicitudId: solicitud.id!,
      resolutorId: _usuarioActual?.uid ?? '',
      resolutorNombre: _usuarioActual?.nombreCompleto ?? 'Pastor/Líder Principal',
      motivoRechazo: motivoCtrl.text.trim(),
    );

    if (!mounted) return;

    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Solicitud rechazada con éxito'),
          backgroundColor: AppColors.info,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al rechazar: $error'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargandoUsuario) {
      return const Scaffold(
        backgroundColor: AppColors.fondoPrincipal,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.acento),
        ),
      );
    }

    // Validación de acceso: Solo niveles 1, 2 o 3 (Super Admin, Pastor, Líder Principal)
    final tieneAcceso =
        _usuarioActual != null && _usuarioActual!.nivelRol <= 3;

    if (!tieneAcceso) {
      return Scaffold(
        backgroundColor: AppColors.fondoPrincipal,
        appBar: AppBar(title: const Text('Solicitudes de Eliminación')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_outline, size: 64, color: AppColors.error),
                SizedBox(height: 16),
                Text('Acceso Restringido',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textoPrimario)),
                SizedBox(height: 8),
                Text(
                  'Solo los Pastores y Líderes Principales tienen autorización para aprobar o rechazar solicitudes de eliminación.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textoSecundario),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.fondoPrincipal,
      appBar: AppBar(
        title: const Text('Solicitudes de Eliminación'),
      ),
      body: StreamBuilder<List<SolicitudEliminacion>>(
        stream: _firestoreService.getSolicitudesEliminacionPendientes(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.acento),
            );
          }

          final solicitudes = snapshot.data ?? [];

          if (solicitudes.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.acentoSuave,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check_circle_outline,
                          size: 54, color: AppColors.acento),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'No hay solicitudes pendientes',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textoPrimario,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Cuando un Líder de Línea solicite eliminar un creyente o una célula, aparecerá aquí para tu autorización.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textoSecundario),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: solicitudes.length,
            separatorBuilder: (context, index) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final sol = solicitudes[index];
              return _tarjetaSolicitud(sol);
            },
          );
        },
      ),
    );
  }

  Widget _tarjetaSolicitud(SolicitudEliminacion sol) {
    final esMiembro = sol.tipoElemento == 'miembro';
    final formatoFecha = DateFormat('dd/MM/yyyy • hh:mm a');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.fondoTarjeta,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borde),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Tipo y Fecha
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: esMiembro
                      ? AppColors.acentoSuave
                      : AppColors.redMujeres.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      esMiembro ? Icons.person_outline : Icons.groups_outlined,
                      size: 14,
                      color:
                          esMiembro ? AppColors.acento : AppColors.redMujeres,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      esMiembro ? 'CREYENTE / MIEMBRO' : 'CÉLULA / GRUPO',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: esMiembro
                            ? AppColors.acento
                            : AppColors.redMujeres,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                formatoFecha.format(sol.fechaSolicitud),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textoTerciario,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Nombre del elemento objetivo
          Text(
            sol.elementoNombre,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppColors.textoPrimario,
            ),
          ),
          if (sol.elementoDetalle != null && sol.elementoDetalle!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              sol.elementoDetalle!,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textoSecundario,
              ),
            ),
          ],
          const SizedBox(height: 10),

          // Solicitante
          Row(
            children: [
              const Icon(Icons.account_circle_outlined,
                  size: 16, color: AppColors.textoSecundario),
              const SizedBox(width: 6),
              Text(
                'Solicitado por: ',
                style: const TextStyle(
                    fontSize: 13, color: AppColors.textoSecundario),
              ),
              Text(
                '${sol.solicitanteNombre} (${sol.solicitanteRol})',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textoPrimario,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Justificación / Motivo
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.fondoInput,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borde),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.notes_rounded,
                        size: 14, color: AppColors.textoSecundario),
                    SizedBox(width: 5),
                    Text(
                      'Motivo / Justificación obligatoria:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textoSecundario,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '"${sol.motivo}"',
                  style: const TextStyle(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    color: AppColors.textoPrimario,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Acciones: Rechazar y Aprobar
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Rechazar'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () => _rechazar(sol),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Aprobar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () => _aprobar(sol),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
