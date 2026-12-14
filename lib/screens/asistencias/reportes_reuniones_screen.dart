import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/asistencia_model.dart';
import '../../models/usuario_iglesia_model.dart';
import '../../services/firestore_service.dart';
import '../../services/iglesia_service.dart';
import '../../services/roles_service.dart';
import '../../theme/app_theme.dart';
import 'formulario_reporte_screen.dart';

class ReportesReunionesScreen extends StatefulWidget {
  final String? grupoIdFiltro;

  const ReportesReunionesScreen({super.key, this.grupoIdFiltro});

  @override
  State<ReportesReunionesScreen> createState() =>
      _ReportesReunionesScreenState();
}

class _ReportesReunionesScreenState extends State<ReportesReunionesScreen>
    with SingleTickerProviderStateMixin {
  final _firestoreService = FirestoreService();
  final _iglesiaService = IglesiaService();
  final _rolesService = RolesService();

  late TabController _tabController;
  UsuarioIglesia? _usuarioActual;
  bool _cargandoUsuario = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _cargarUsuario();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _cargarUsuario() async {
    try {
      final u = await _iglesiaService.getUsuario();
      if (u?.iglesiaId != null) {
        final actual = await _rolesService.getUsuarioActual(u!.iglesiaId!);
        if (mounted) {
          setState(() {
            _usuarioActual = actual;
            _cargandoUsuario = false;
          });
        }
      }
    } catch (_) {
      if (mounted) setState(() => _cargandoUsuario = false);
    }
  }

  int get _nivelUsuario => _usuarioActual?.nivelRol ?? 5;

  String _formatearFechaLarga(DateTime fecha) {
    try {
      return DateFormat('EEEE dd MMMM, yyyy', 'es').format(fecha);
    } catch (_) {
      return DateFormat('dd/MM/yyyy').format(fecha);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondoPrincipal,
      appBar: AppBar(
        backgroundColor: AppColors.fondoPrincipal,
        title: const Text('Reportes de Asistencia'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Nuevo Reporte de Reunión',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const FormularioReporteScreen(),
              ),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.acento,
          unselectedLabelColor: AppColors.textoSecundario,
          indicatorColor: AppColors.acento,
          tabs: const [
            Tab(text: 'Por Verificar'),
            Tab(text: 'Aprobados'),
            Tab(text: 'Todos'),
          ],
        ),
      ),
      body: _cargandoUsuario
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.acento),
            )
          : StreamBuilder<List<ReporteReunion>>(
              stream: _firestoreService.getReportesReuniones(
                grupoId: widget.grupoIdFiltro,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.acento),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline,
                              size: 44, color: AppColors.error),
                          const SizedBox(height: 12),
                          const Text(
                            'Error al cargar los reportes',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textoPrimario,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: AppColors.textoSecundario, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final todos = snapshot.data ?? [];

                // Filtrar según pestañas
                final pendientes = todos.where((r) {
                  if (_nivelUsuario == 4) {
                    // Líder de Línea: reportes enviados a línea
                    return r.esPendienteLinea || r.esObservado;
                  } else if (_nivelUsuario <= 3) {
                    // Pastor / Líder Principal: reportes verificados o enviados
                    return r.esVerificadoLinea || r.esPendienteLinea;
                  }
                  // Líder Célula: ve sus reportes en proceso
                  return r.esPendienteLinea || r.esBorrador || r.esObservado;
                }).toList();

                final aprobados = todos.where((r) => r.esAprobadoPastoral).toList();

                return TabBarView(
                  controller: _tabController,
                  children: [
                    _listaReportes(pendientes, esPestanaPendientes: true),
                    _listaReportes(aprobados),
                    _listaReportes(todos),
                  ],
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.acento,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.playlist_add_check),
        label: const Text('Tomar Asistencia'),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const FormularioReporteScreen(),
          ),
        ),
      ),
    );
  }

  Widget _listaReportes(List<ReporteReunion> reportes,
      {bool esPestanaPendientes = false}) {
    if (reportes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.assignment_turned_in_outlined,
                size: 48, color: AppColors.textoTerciario),
            const SizedBox(height: 12),
            Text(
              esPestanaPendientes
                  ? 'No hay reportes pendientes de verificación'
                  : 'No se encontraron reportes en esta sección',
              style: const TextStyle(
                color: AppColors.textoSecundario,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: reportes.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final r = reportes[i];
        return _tarjetaReporte(r);
      },
    );
  }

  Widget _tarjetaReporte(ReporteReunion r) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.fondoTarjeta,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borde),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Fila Superior: Icono, Título y Badge de Estado
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.fondoInput,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    TipoReunion.icono(r.tipo),
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.titulo,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textoPrimario,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_formatearFechaLarga(r.fecha)} • ${r.grupoNombre ?? TipoReunion.nombre(r.tipo)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textoSecundario,
                      ),
                    ),
                  ],
                ),
              ),
              _badgeEstadoReporte(r.estado),
            ],
          ),
          const SizedBox(height: 14),

          // Resumen de Métricas (Presentes, Ausentes, Visitantes)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.fondoInput,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _kpiItem('✓ Presentes', '${r.totalPresentes}', AppColors.exito),
                Container(height: 20, width: 1, color: AppColors.borde),
                _kpiItem('✗ Ausentes', '${r.totalAusentes}', AppColors.error),
                Container(height: 20, width: 1, color: AppColors.borde),
                _kpiItem(
                    '★ Visitantes', '${r.totalVisitantes}', const Color(0xFF6B5EFF)),
              ],
            ),
          ),

          if (r.notasVisitantes != null && r.notasVisitantes!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Visitantes: ${r.notasVisitantes}',
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF6B5EFF),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],

          if (r.notaRevision != null && r.notaRevision!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.advertencia.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Nota de supervisión: ${r.notaRevision}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.advertencia,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),

          // Fila Inferior: Reportado por y Botones de Aprobación
          Row(
            children: [
              Text(
                'Por: ${r.creadoPorNombre}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textoTerciario,
                ),
              ),
              const Spacer(),
              // Botón Ver Detalle Asistencia
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () => _mostrarDetalleAsistenciasModal(r),
                child: const Text('Ver lista', style: TextStyle(fontSize: 12)),
              ),
              const SizedBox(width: 8),

              // Botones de Acción de Jerarquía
              if (_nivelUsuario == 4 && r.esPendienteLinea) ...[
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.info,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () => _verificarReporteLinea(r),
                  child: const Text('Verificar',
                      style: TextStyle(fontSize: 12)),
                ),
              ] else if (_nivelUsuario <= 3 &&
                  (r.esVerificadoLinea || r.esPendienteLinea)) ...[
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.exito,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () => _aprobarReportePastoral(r),
                  child: const Text('Aprobar',
                      style: TextStyle(fontSize: 12)),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _kpiItem(String label, String valor, Color color) {
    return Row(
      children: [
        Text(
          valor,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(width: 4),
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

  Widget _badgeEstadoReporte(String estado) {
    Color color;
    String texto = EstadoReporte.nombre(estado);

    switch (estado) {
      case EstadoReporte.aprobadoPastoral:
        color = AppColors.exito;
        break;
      case EstadoReporte.verificadoPorLinea:
        color = AppColors.info;
        break;
      case EstadoReporte.observado:
        color = AppColors.error;
        break;
      case EstadoReporte.borrador:
        color = AppColors.textoTerciario;
        break;
      default:
        color = AppColors.advertencia;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Future<void> _verificarReporteLinea(ReporteReunion r) async {
    if (r.id == null) return;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.fondoTarjeta,
        title: const Text('Verificar reporte de célula',
            style: TextStyle(color: AppColors.textoPrimario)),
        content: Text(
          '¿Confirmas la verificación del reporte de "${r.titulo}" (${r.totalPresentes} presentes)? El reporte será enviado a los Líderes Principales y Pastores.',
          style: const TextStyle(color: AppColors.textoSecundario),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.info),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Verificar y Enviar'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      await _firestoreService.cambiarEstadoReporte(
        reporteId: r.id!,
        nuevoEstado: EstadoReporte.verificadoPorLinea,
        revisorId: _usuarioActual?.uid ?? '',
        revisorNombre: _usuarioActual?.nombreCompleto ?? 'Líder de Línea',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reporte verificado y avalado ante Pastoral'),
            backgroundColor: AppColors.exito,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _aprobarReportePastoral(ReporteReunion r) async {
    if (r.id == null) return;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.fondoTarjeta,
        title: const Text('Aprobar reporte',
            style: TextStyle(color: AppColors.textoPrimario)),
        content: Text(
          '¿Deseas dar por recibido y aprobado el reporte de "${r.titulo}"?',
          style: const TextStyle(color: AppColors.textoSecundario),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.exito),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Aprobar Reporte'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      await _firestoreService.cambiarEstadoReporte(
        reporteId: r.id!,
        nuevoEstado: EstadoReporte.aprobadoPastoral,
        revisorId: _usuarioActual?.uid ?? '',
        revisorNombre: _usuarioActual?.nombreCompleto ?? 'Pastor',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reporte aprobado formalmente'),
            backgroundColor: AppColors.exito,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _mostrarDetalleAsistenciasModal(ReporteReunion r) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.fondoTarjeta,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.75,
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
                Text(
                  r.titulo,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textoPrimario,
                  ),
                ),
                Text(
                  '${DateFormat('dd/MM/yyyy').format(r.fecha)} • ${r.asistencias.length} personas registradas',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textoSecundario,
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView.separated(
                    itemCount: r.asistencias.length,
                    separatorBuilder: (_, _) => const Divider(
                      height: 1,
                      color: AppColors.borde,
                    ),
                    itemBuilder: (context, i) {
                      final item = r.asistencias[i];
                      final Color col;
                      final String icon;
                      if (item.esPresente) {
                        col = AppColors.exito;
                        icon = '✓';
                      } else if (item.esJustificado) {
                        col = AppColors.advertencia;
                        icon = 'J';
                      } else {
                        col = AppColors.error;
                        icon = '✗';
                      }

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: col.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  icon,
                                  style: TextStyle(
                                    color: col,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.nombreCompleto,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textoPrimario,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Text(
                              EstadoAsistencia.nombre(item.estado),
                              style: TextStyle(
                                fontSize: 11,
                                color: col,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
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
  }
}
