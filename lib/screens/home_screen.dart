import 'package:flutter/material.dart';
import '../models/miembro_model.dart';
import '../models/usuario_iglesia_model.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../services/iglesia_service.dart';
import '../services/roles_service.dart';
import '../theme/app_theme.dart';
import '../widgets/tarjeta_cumpleanos_widget.dart';
import 'miembros_screen.dart';
import 'grupos_screen.dart';
import 'login_screen.dart';
import 'academia_screen.dart';
import 'redes_screen.dart';
import 'reportes_screen.dart';
import 'roles_screen.dart';
import 'mapa_grupos_screen.dart';
import 'asistencias/reportes_reuniones_screen.dart';
import 'eventos/eventos_screen.dart';
import '../models/asistencia_model.dart';

import 'solicitudes_eliminacion_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _firestoreService = FirestoreService();
  final _authService = AuthService();
  final _iglesiaService = IglesiaService();
  final _rolesService = RolesService();
  Map<String, dynamic>? _usuario;
  UsuarioIglesia? _usuarioIglesia;
  Map<String, dynamic>? _iglesia;
  int _paginaActual = 0;
  final _buscadorGlobalCtrl = TextEditingController();
  String _queryBuscadorGlobal = '';

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  @override
  void dispose() {
    _buscadorGlobalCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarDatos() async {
    final u = await _firestoreService.getUsuarioActual();
    setState(() => _usuario = u);
    if (u?['iglesiaId'] != null) {
      final igId = u!['iglesiaId'] as String;
      final ig = await _iglesiaService.getIglesia(igId);
      final uIg = await _rolesService.getUsuarioActual(igId);
      setState(() {
        _iglesia = ig;
        _usuarioIglesia = uIg;
      });
    }
  }

  Future<void> _cerrarSesion() async {
    await _authService.cerrarSesion();
    if (!mounted) return;
    Navigator.pushReplacement(context,
        MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondoPrincipal,
      body: _paginaActual == 0
          ? _dashboard()
          : _paginaActual == 1
              ? const MiembrosScreen()
              : _paginaActual == 2
                  ? const GruposScreen()
                  : const ReportesScreen(),
      bottomNavigationBar: _bottomNav(),
    );
  }

  bool get _puedeAccederRoles {
    final rol = (_usuario?['rol'] ?? '').toString().toLowerCase();
    if (rol.contains('cedula') || rol.contains('cédula') || rol.contains('creyente')) {
      return false;
    }
    return rol.contains('super') ||
        rol.contains('admin') ||
        rol.contains('pastor') ||
        rol.contains('principal') ||
        rol.contains('linea') ||
        rol.contains('línea');
  }

  Widget _dashboard() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            _encabezado(),
            const SizedBox(height: 16),
            _buscadorGlobalWidget(),
            const SizedBox(height: 20),
            _tarjetaPrincipal(),
            const SizedBox(height: 12),
            _estadisticas(),
            if (_usuarioIglesia != null && _usuarioIglesia!.nivelRol <= 3) ...[
              const SizedBox(height: 16),
              _alertaSolicitudesEliminacion(),
            ],
            _alertaReportesPendientes(),
            _bannerExpedientePersonal(),
            const SizedBox(height: 16),
            TarjetaCumpleanosWidget(usuarioActual: _usuarioIglesia),
            const SizedBox(height: 16),
            _alertaConsolidacion(),
            const SizedBox(height: 16),
            _kpiDiscipulado(),
            const SizedBox(height: 28),
            _tituloSeccion('MÓDULOS'),
            const SizedBox(height: 12),
            _modulosGrid(),
            const SizedBox(height: 28),
            _tituloSeccion('ACCIONES RÁPIDAS'),
            const SizedBox(height: 12),
            _accionesRapidas(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _encabezado() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _iglesia?['nombre'] ?? 'Mi iglesia',
              style: const TextStyle(
                  color: AppColors.textoSecundario,
                  fontSize: 12,
                  letterSpacing: 0.5),
            ),
            const SizedBox(height: 2),
            Text(
              _usuario?['nombreCompleto'] ?? 'Bienvenido',
              style: const TextStyle(
                  color: AppColors.textoPrimario,
                  fontSize: 20,
                  fontWeight: FontWeight.bold),
            ),
          ],
        ),
        Row(
          children: [
            // Botón de solicitudes de eliminación pendientes (Pastores y Líderes Principales)
            if (_usuarioIglesia != null && _usuarioIglesia!.nivelRol <= 3)
              StreamBuilder<int>(
                stream: _firestoreService.contarSolicitudesPendientes(),
                builder: (context, snap) {
                  final count = snap.data ?? 0;
                  return GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const SolicitudesEliminacionScreen(),
                      ),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: AppColors.fondoTarjeta,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.borde),
                          ),
                          child: const Icon(
                              Icons.notifications_none_rounded,
                              color: AppColors.textoSecundario,
                              size: 18),
                        ),
                        if (count > 0)
                          Positioned(
                            right: 4,
                            top: -3,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: AppColors.error,
                                shape: BoxShape.circle,
                              ),
                              constraints: const BoxConstraints(
                                minWidth: 16,
                                minHeight: 16,
                              ),
                              child: Text(
                                '$count',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            // Botón de roles (solo líderes de línea, pastores y super admin)
            if (_puedeAccederRoles)
              GestureDetector(
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const RolesScreen())),
                child: Container(
                  width: 38,
                  height: 38,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: AppColors.fondoTarjeta,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.borde),
                  ),
                  child: const Icon(Icons.manage_accounts,
                      color: AppColors.textoSecundario, size: 18),
                ),
              ),
            // Botón cerrar sesión
            GestureDetector(
              onTap: _cerrarSesion,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.fondoTarjeta,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borde),
                ),
                child: const Icon(Icons.logout,
                    color: AppColors.textoSecundario, size: 18),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buscadorGlobalWidget() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.fondoTarjeta,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _queryBuscadorGlobal.isNotEmpty
                  ? const Color(0xFF6B5EFF)
                  : AppColors.borde,
              width: _queryBuscadorGlobal.isNotEmpty ? 1.5 : 1.0,
            ),
          ),
          child: TextField(
            controller: _buscadorGlobalCtrl,
            style: const TextStyle(color: AppColors.textoPrimario, fontSize: 14),
            onChanged: (val) => setState(() => _queryBuscadorGlobal = val),
            decoration: InputDecoration(
              hintText: 'Buscar persona, cédula, célula o red...',
              hintStyle: const TextStyle(color: AppColors.textoTerciario, fontSize: 13),
              prefixIcon: const Icon(Icons.search, color: Color(0xFF6B5EFF), size: 20),
              suffixIcon: _queryBuscadorGlobal.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close, color: AppColors.textoSecundario, size: 18),
                      onPressed: () {
                        _buscadorGlobalCtrl.clear();
                        setState(() => _queryBuscadorGlobal = '');
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
        ),
        if (_queryBuscadorGlobal.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          _panelResultadosBusqueda(),
        ],
      ],
    );
  }

  Widget _panelResultadosBusqueda() {
    final query = _queryBuscadorGlobal.trim().toLowerCase();
    return StreamBuilder<List<Miembro>>(
      stream: _firestoreService.getMiembros(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(color: Color(0xFF6B5EFF), strokeWidth: 2),
              ),
            ),
          );
        }
        final todos = snapshot.data!;
        final coincidencias = todos.where((m) {
          final nombre = m.nombreCompleto.toLowerCase();
          final cedula = m.cedula.toLowerCase();
          final telefono = m.telefono.toLowerCase();
          final celula = (m.grupoNombre ?? '').toLowerCase();
          final red = m.redesNombres.join(' ').toLowerCase();
          return nombre.contains(query) ||
              cedula.contains(query) ||
              telefono.contains(query) ||
              celula.contains(query) ||
              red.contains(query);
        }).take(6).toList();

        if (coincidencias.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.fondoTarjeta,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borde),
            ),
            child: Row(
              children: [
                const Icon(Icons.person_search_outlined, color: AppColors.textoTerciario, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'No encontramos personas que coincidan con "$_queryBuscadorGlobal"',
                    style: const TextStyle(color: AppColors.textoSecundario, fontSize: 12),
                  ),
                ),
              ],
            ),
          );
        }

        return Container(
          decoration: BoxDecoration(
            color: AppColors.fondoTarjeta,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF6B5EFF).withValues(alpha: 0.3)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'RESULTADOS (${coincidencias.length})',
                      style: const TextStyle(
                        color: Color(0xFF6B5EFF),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const Text(
                      'Toca para ver expediente 360°',
                      style: TextStyle(color: AppColors.textoTerciario, fontSize: 10),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.borde),
              ...coincidencias.map((m) => _itemResultadoBusqueda(m)),
            ],
          ),
        );
      },
    );
  }

  Widget _itemResultadoBusqueda(Miembro m) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => PerfilMiembroScreen(miembro: m)),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.borde, width: 0.5)),
        ),
        child: Row(
          children: [
            // Avatar
            CircleAvatar(
              radius: 18,
              backgroundColor: m.esLider
                  ? const Color(0xFFA78BFA).withValues(alpha: 0.2)
                  : const Color(0xFF6B5EFF).withValues(alpha: 0.15),
              child: Text(
                m.nombreCompleto.isNotEmpty ? m.nombreCompleto[0].toUpperCase() : '?',
                style: TextStyle(
                  color: m.esLider ? const Color(0xFFA78BFA) : const Color(0xFF6B5EFF),
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          m.nombreCompleto,
                          style: const TextStyle(
                            color: AppColors.textoPrimario,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (m.esLider)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: const Color(0xFFA78BFA).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text('👑 Líder',
                              style: TextStyle(color: Color(0xFFA78BFA), fontSize: 9, fontWeight: FontWeight.bold)),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppColors.textoTerciario.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text('Creyente',
                              style: TextStyle(color: AppColors.textoSecundario, fontSize: 9)),
                        ),
                      if (m.tieneAccesoApp) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.smartphone_rounded, color: Color(0xFF38BDF8), size: 12),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  // Vínculos activos
                  Row(
                    children: [
                      const Icon(Icons.home_work_outlined, size: 11, color: AppColors.textoTerciario),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          m.grupoNombre != null && m.grupoNombre!.isNotEmpty ? m.grupoNombre! : 'Sin célula',
                          style: TextStyle(
                            color: m.grupoNombre != null ? AppColors.textoSecundario : AppColors.error,
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Icon(Icons.hub_outlined, size: 11, color: AppColors.textoTerciario),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          m.redesNombres.isNotEmpty ? m.redesNombres.first : 'Sin red',
                          style: TextStyle(
                            color: m.redesNombres.isNotEmpty ? AppColors.textoSecundario : const Color(0xFFFBBF24),
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textoTerciario, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _tarjetaPrincipal() {
    return StreamBuilder<int>(
      stream: _firestoreService.contarMiembros(),
      builder: (context, snapshot) {
        final total = snapshot.data ?? 0;
        return GestureDetector(
          onTap: () => setState(() => _paginaActual = 1),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.fondoTarjeta,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.borde),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total de miembros',
                        style: TextStyle(
                            color: AppColors.textoSecundario,
                            fontSize: 12,
                            letterSpacing: 0.5)),
                    Row(
                      children: const [
                        Text('Ver padrón',
                            style: TextStyle(color: Color(0xFF6B5EFF), fontSize: 11, fontWeight: FontWeight.w600)),
                        SizedBox(width: 4),
                        Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF6B5EFF), size: 10),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('$total',
                    style: const TextStyle(
                        color: AppColors.textoPrimario,
                        fontSize: 52,
                        fontWeight: FontWeight.bold,
                        height: 1)),
                const SizedBox(height: 4),
                const Text('en tu congregación general',
                    style: TextStyle(
                        color: AppColors.textoSecundario,
                        fontSize: 13)),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.acentoSuave,
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: AppColors.bordeActivo),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle,
                          color: AppColors.exito, size: 8),
                      SizedBox(width: 6),
                      Text('Activo • Toca para abrir lista completa',
                          style: TextStyle(
                              color: AppColors.textoPrimario,
                              fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _estadisticas() {
    return Row(
      children: [
        _statCard(
          'Grupos',
          _firestoreService.contarGrupos(),
          onTap: () => setState(() => _paginaActual = 2),
        ),
        const SizedBox(width: 8),
        _statCard(
          'Líderes',
          _firestoreService.contarLideres(),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const MiembrosScreen(soloLideres: true),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _statCard(
          'Academia',
          _firestoreService.contarAlumnosAcademia(),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AcademiaScreen()),
          ),
        ),
      ],
    );
  }

  Widget _statCard(String label, Stream<int> stream, {VoidCallback? onTap}) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: StreamBuilder<int>(
          stream: stream,
          builder: (context, snapshot) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.fondoTarjeta,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borde),
              ),
              child: Column(
                children: [
                  Text('${snapshot.data ?? 0}',
                      style: const TextStyle(
                          color: AppColors.textoPrimario,
                          fontSize: 22,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(label,
                          style: const TextStyle(
                              color: AppColors.textoSecundario,
                              fontSize: 11)),
                      const SizedBox(width: 2),
                      const Icon(Icons.arrow_forward_ios_rounded,
                          size: 9, color: AppColors.textoTerciario),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _alertaConsolidacion() {
    return Column(
      children: [
        StreamBuilder<int>(
          stream: _firestoreService.contarMiembrosSinRed(),
          builder: (context, snapshot) {
            final count = snapshot.data ?? 0;
            if (count == 0) return const SizedBox.shrink();

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const MiembrosScreen(soloSinRed: true),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBBF24).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFFBBF24).withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFBBF24).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.person_search,
                            color: Color(0xFFFBBF24), size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$count ${count == 1 ? "persona" : "personas"} sin Red ministerial',
                              style: const TextStyle(
                                color: AppColors.textoPrimario,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Toca para ver y asignar a una Red',
                              style: TextStyle(
                                color: Color(0xFFFBBF24),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right,
                          color: Color(0xFFFBBF24), size: 20),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        StreamBuilder<int>(
          stream: _firestoreService.contarMiembrosSinCelula(),
          builder: (context, snapshot) {
            final count = snapshot.data ?? 0;
            if (count == 0) return const SizedBox.shrink();

            return GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MiembrosScreen(soloSinCelula: true),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF38BDF8).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFF38BDF8).withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFF38BDF8).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.holiday_village_outlined,
                          color: Color(0xFF38BDF8), size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$count ${count == 1 ? "persona" : "personas"} en Red sin Célula',
                            style: const TextStyle(
                              color: AppColors.textoPrimario,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 3),
                          const Text(
                            'Toca para ver y vincular a una célula/Sinaí en casa',
                            style: TextStyle(
                              color: Color(0xFF38BDF8),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right,
                        color: Color(0xFF38BDF8), size: 20),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _alertaSolicitudesEliminacion() {
    return StreamBuilder<int>(
      stream: _firestoreService.contarSolicitudesPendientes(),
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;
        if (count == 0) return const SizedBox.shrink();

        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const SolicitudesEliminacionScreen(),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.error.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.rule_folder_outlined,
                    color: AppColors.error,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Solicitudes de eliminación',
                        style: TextStyle(
                          color: AppColors.error,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Hay $count ${count == 1 ? "solicitud" : "solicitudes"} esperando tu autorización',
                        style: const TextStyle(
                          color: AppColors.textoPrimario,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.error,
                  size: 20,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _bannerExpedientePersonal() {
    if (_usuarioIglesia?.miembroId == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: GestureDetector(
        onTap: () async {
          final m = await _firestoreService.getMiembroPorId(_usuarioIglesia!.miembroId!);
          if (m != null && mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => PerfilMiembroScreen(miembro: m)),
            );
          }
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF6B5EFF).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFF6B5EFF).withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFF6B5EFF).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.person_pin_rounded,
                  color: Color(0xFF6B5EFF),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mi Expediente Digital',
                      style: TextStyle(
                        color: Color(0xFF6B5EFF),
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Consulta tu asistencia personal, fidelidad y Academia',
                      style: TextStyle(
                        color: AppColors.textoPrimario,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: Color(0xFF6B5EFF),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _alertaReportesPendientes() {
    final nivel = _usuarioIglesia?.nivelRol ?? 5;
    if (nivel > 4) return const SizedBox.shrink();

    return StreamBuilder<List<ReporteReunion>>(
      stream: _firestoreService.getReportesReuniones(),
      builder: (context, snapshot) {
        final todos = snapshot.data ?? [];
        final pendientes = todos.where((r) {
          if (nivel == 4) {
            return r.esPendienteLinea;
          } else {
            return r.esVerificadoLinea || r.esPendienteLinea;
          }
        }).length;

        if (pendientes == 0) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(top: 16),
          child: GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ReportesReunionesScreen(),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.acento.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.acento.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.acento.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.playlist_add_check_rounded,
                      color: AppColors.acento,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nivel == 4
                              ? 'Reportes de Célula por Verificar'
                              : 'Reportes de Asistencia por Aprobar',
                          style: const TextStyle(
                            color: AppColors.acento,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Hay $pendientes ${pendientes == 1 ? "reporte pendiente" : "reportes pendientes"} de tu revisión',
                          style: const TextStyle(
                            color: AppColors.textoPrimario,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    color: AppColors.acento,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _kpiDiscipulado() {
    return StreamBuilder<List<Miembro>>(
      stream: _firestoreService.getMiembros(),
      builder: (context, snapshot) {
        final miembros = snapshot.data ?? [];
        if (miembros.isEmpty) return const SizedBox.shrink();

        final totalLideres = miembros.where((m) => m.esLider).length;
        final totalCreyentes = miembros.where((m) => !m.esLider).length;
        final double ratio = totalLideres > 0
            ? (totalCreyentes / totalLideres)
            : totalCreyentes.toDouble();

        final Color colorEstado;
        final String textoEstado;
        final IconData iconoEstado;

        if (totalLideres == 0) {
          colorEstado = AppColors.info;
          textoEstado = 'Sin líderes asignados aún';
          iconoEstado = Icons.info_outline;
        } else if (ratio >= 2.0) {
          colorEstado = AppColors.exito;
          textoEstado = 'Meta óptima: ≥ 2 creyentes por líder';
          iconoEstado = Icons.check_circle_outline;
        } else if (ratio >= 1.0) {
          colorEstado = const Color(0xFFFBBF24);
          textoEstado = 'En equilibrio: se recomienda sumar creyentes';
          iconoEstado = Icons.warning_amber_rounded;
        } else {
          colorEstado = AppColors.error;
          textoEstado = 'Déficit: más líderes que creyentes';
          iconoEstado = Icons.error_outline;
        }

        return Container(
          width: double.infinity,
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.auto_graph_rounded,
                          color: AppColors.textoPrimario, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'KPI de Discipulado',
                        style: TextStyle(
                          color: AppColors.textoPrimario,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: colorEstado.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: colorEstado.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      '${ratio.toStringAsFixed(1)} por líder',
                      style: TextStyle(
                        color: colorEstado,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 8, horizontal: 10),
                      decoration: BoxDecoration(
                        color: AppColors.fondoInput,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Líderes Totales',
                              style: TextStyle(
                                  color: AppColors.textoSecundario,
                                  fontSize: 10)),
                          const SizedBox(height: 2),
                          Text('$totalLideres',
                              style: const TextStyle(
                                  color: AppColors.textoPrimario,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 8, horizontal: 10),
                      decoration: BoxDecoration(
                        color: AppColors.fondoInput,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Creyentes',
                              style: TextStyle(
                                  color: AppColors.textoSecundario,
                                  fontSize: 10)),
                          const SizedBox(height: 2),
                          Text('$totalCreyentes',
                              style: const TextStyle(
                                  color: AppColors.textoPrimario,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(iconoEstado, color: colorEstado, size: 14),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      textoEstado,
                      style: TextStyle(
                        color: colorEstado,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _tituloSeccion(String titulo) {
    return Text(titulo,
        style: const TextStyle(
            color: AppColors.textoTerciario,
            fontSize: 10,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w600));
  }

  Widget _modulosGrid() {
    final modulos = [
      {
        'nombre': 'Redes Ministeriales',
        'subtitulo': 'Sinaí Kids, Jóvenes...',
        'icono': Icons.hub_rounded,
        'color': const Color(0xFFFBBF24),
        'screen': const RedesScreen(),
      },
      {
        'nombre': 'Academia de Líderes',
        'subtitulo': 'Niveles I-IV y Notas',
        'icono': Icons.school_rounded,
        'color': const Color(0xFF6B5EFF),
        'screen': const AcademiaScreen(),
      },
      {
        'nombre': 'Eventos y Encuentros',
        'subtitulo': 'Postulación Celular & Aforo',
        'icono': Icons.festival_rounded,
        'color': const Color(0xFFEC4899),
        'screen': const EventosScreen(),
      },
      {
        'nombre': 'Control Asistencias',
        'subtitulo': 'Células, Cultos y Niños',
        'icono': Icons.playlist_add_check_rounded,
        'color': const Color(0xFF34D399),
        'screen': const ReportesReunionesScreen(),
      },
      {
        'nombre': 'Mapa de Células',
        'subtitulo': 'Ubicación y Cobertura',
        'icono': Icons.map_rounded,
        'color': const Color(0xFF38BDF8),
        'screen': const MapaGruposScreen(),
      },
      {
        'nombre': 'Equipo de Liderazgo',
        'subtitulo': 'Jerarquía N1 al N5',
        'icono': Icons.admin_panel_settings_rounded,
        'color': const Color(0xFFF97316),
        'screen': const RolesScreen(),
      },
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.45,
      children: modulos.map((m) {
        final color = m['color'] as Color;
        return GestureDetector(
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => m['screen'] as Widget)),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.fondoTarjeta,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borde),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: color.withValues(alpha: 0.3)),
                  ),
                  child: Icon(m['icono'] as IconData,
                      color: color, size: 20),
                ),
                const Spacer(),
                Text(m['nombre'] as String,
                    style: const TextStyle(
                        color: AppColors.textoPrimario,
                        fontSize: 13,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(m['subtitulo'] as String,
                    style: const TextStyle(
                        color: AppColors.textoTerciario,
                        fontSize: 10)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _accionesRapidas() {
    final acciones = [
      {
        'texto': 'Eventos y encuentros (Postulación celular)',
        'icono': Icons.festival_outlined,
        'screen': const EventosScreen(),
      },
      {
        'texto': 'Registrar nuevo miembro en padrón',
        'icono': Icons.person_add_outlined,
        'screen': const MiembrosScreen(),
      },
      {
        'texto': 'Crear grupo pequeño / célula',
        'icono': Icons.home_work_outlined,
        'screen': const GruposScreen(),
      },
      {
        'texto': 'Reportes y cruce de asistencia',
        'icono': Icons.bar_chart_rounded,
        'screen': const ReportesScreen(),
      },
      if (_puedeAccederRoles)
        {
          'texto': 'Equipo de liderazgo y roles',
          'icono': Icons.manage_accounts_outlined,
          'screen': const RolesScreen(),
        },
    ];

    return Column(
      children: acciones.map((a) {
        return GestureDetector(
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => a['screen'] as Widget)),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.fondoTarjeta,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borde),
            ),
            child: Row(
              children: [
                Icon(a['icono'] as IconData,
                    color: AppColors.textoSecundario, size: 18),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(a['texto'] as String,
                      style: const TextStyle(
                          color: AppColors.textoPrimario,
                          fontSize: 13)),
                ),
                const Icon(Icons.chevron_right,
                    color: AppColors.textoTerciario, size: 18),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _bottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.fondoSecundario,
        border: Border(
            top: BorderSide(color: AppColors.borde)),
      ),
      child: BottomNavigationBar(
        currentIndex: _paginaActual,
        onTap: (i) => setState(() => _paginaActual = i),
        backgroundColor: Colors.transparent,
        elevation: 0,
        selectedItemColor: AppColors.textoPrimario,
        unselectedItemColor: AppColors.textoTerciario,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.grid_view_rounded),
              label: 'Inicio'),
          BottomNavigationBarItem(
              icon: Icon(Icons.people_outline),
              label: 'Miembros'),
          BottomNavigationBarItem(
              icon: Icon(Icons.home_work_outlined),
              label: 'Grupos'),
          BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart),
              label: 'Reportes'),
        ],
      ),
    );
  }
}