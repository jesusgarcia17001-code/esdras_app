import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/academia_model.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';
import 'formulario_sesion_screen.dart';
import 'formulario_evaluacion_screen.dart';
import 'calificar_evaluacion_screen.dart';

class DetalleNivelScreen extends StatefulWidget {
  final NivelAcademia nivel;
  const DetalleNivelScreen({super.key, required this.nivel});

  @override
  State<DetalleNivelScreen> createState() => _DetalleNivelScreenState();
}

class _DetalleNivelScreenState extends State<DetalleNivelScreen>
    with SingleTickerProviderStateMixin {
  final _service = FirestoreService();
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondoPrincipal,
      appBar: AppBar(
        backgroundColor: AppColors.fondoPrincipal,
        iconTheme: const IconThemeData(color: AppColors.textoPrimario),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.nivel.nombre,
              style: const TextStyle(
                color: AppColors.textoPrimario,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            Text(
              'Aprobatoria: ≥ ${widget.nivel.notaMinimaAprobatoria.toStringAsFixed(0)} pts · Asist: ≥ ${widget.nivel.porcentajeAsistenciaMinimo}%',
              style: const TextStyle(
                color: Color(0xFFFBBF24),
                fontSize: 11,
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: const Color(0xFFFBBF24),
          labelColor: const Color(0xFFFBBF24),
          unselectedLabelColor: AppColors.textoTerciario,
          isScrollable: false,
          tabs: const [
            Tab(text: 'Alumnos'),
            Tab(text: 'Sesiones'),
            Tab(text: 'Evaluaciones'),
            Tab(text: 'Profesores'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _tabAlumnos(),
          _tabSesiones(),
          _tabEvaluaciones(),
          _tabProfesores(),
        ],
      ),
      floatingActionButton: _construirFAB(),
    );
  }

  String _formatearFecha(DateTime dt) {
    try {
      return DateFormat('dd MMM yyyy', 'es').format(dt);
    } catch (_) {
      return DateFormat('dd/MM/yyyy').format(dt);
    }
  }

  Widget? _construirFAB() {
    return AnimatedBuilder(
      animation: _tabCtrl,
      builder: (context, _) {
        if (_tabCtrl.index == 1) {
          return FloatingActionButton.extended(
            backgroundColor: const Color(0xFFFBBF24),
            onPressed: _abrirFormularioSesion,
            icon: const Icon(Icons.add, color: Colors.black),
            label: const Text('Nueva sesión',
                style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          );
        } else if (_tabCtrl.index == 2) {
          return FloatingActionButton.extended(
            backgroundColor: const Color(0xFFFBBF24),
            onPressed: _abrirFormularioEvaluacion,
            icon: const Icon(Icons.add, color: Colors.black),
            label: const Text('Nueva evaluación',
                style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  // ==========================================
  // TAB 1: ALUMNOS, RENDIMIENTO Y PROMOCIÓN
  // ==========================================
  Widget _tabAlumnos() {
    if (widget.nivel.alumnosIds.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.school_outlined, color: AppColors.borde, size: 54),
            const SizedBox(height: 12),
            const Text(
              'No hay alumnos inscritos en este nivel',
              style: TextStyle(color: AppColors.textoTerciario, fontSize: 14),
            ),
          ],
        ),
      );
    }

    return StreamBuilder<List<Sesion>>(
      stream: _service.getSesiones(widget.nivel.id!),
      builder: (context, sesSnapshot) {
        final sesiones = sesSnapshot.data ?? [];

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: widget.nivel.alumnosIds.length,
          itemBuilder: (context, index) {
            final aId = widget.nivel.alumnosIds[index];
            final aNombre = index < widget.nivel.alumnosNombres.length
                ? widget.nivel.alumnosNombres[index]
                : 'Alumno';

            // Cálculo de asistencia para este alumno
            final presentes = sesiones.where((s) => s.presentesIds.contains(aId)).length;
            final totalSes = sesiones.length;
            final pctAsist = totalSes > 0 ? (presentes / totalSes * 100).round() : 100;
            final asistOk = pctAsist >= widget.nivel.porcentajeAsistenciaMinimo;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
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
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor:
                            const Color(0xFFFBBF24).withValues(alpha: 0.15),
                        child: Text(
                          aNombre.isNotEmpty ? aNombre[0].toUpperCase() : 'A',
                          style: const TextStyle(
                            color: Color(0xFFFBBF24),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              aNombre,
                              style: const TextStyle(
                                color: AppColors.textoPrimario,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Asistencia: $presentes de $totalSes sesiones ($pctAsist%)',
                              style: TextStyle(
                                color: asistOk
                                    ? const Color(0xFF10B981)
                                    : Colors.redAccent,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Promover de Nivel',
                        icon: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF3B82F6).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.upgrade,
                            color: Color(0xFF60A5FA),
                            size: 20,
                          ),
                        ),
                        onPressed: () => _abrirDialogoPromocion(
                          alumnoId: aId,
                          alumnoNombre: aNombre,
                          porcentajeAsistencia: pctAsist.toDouble(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _miniChip(
                        asistOk ? Icons.check_circle : Icons.warning,
                        asistOk ? 'Asistencia OK' : 'Faltan asistencias',
                        asistOk ? const Color(0xFF10B981) : Colors.redAccent,
                      ),
                      const SizedBox(width: 8),
                      _miniChip(
                        Icons.military_tech_outlined,
                        widget.nivel.nombre,
                        const Color(0xFFFBBF24),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () => _abrirDialogoPromocion(
                          alumnoId: aId,
                          alumnoNombre: aNombre,
                          porcentajeAsistencia: pctAsist.toDouble(),
                        ),
                        child: const Text(
                          'Promover ➔',
                          style: TextStyle(
                            color: Color(0xFF60A5FA),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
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
      },
    );
  }

  // ==========================================
  // TAB 2: SESIONES Y ASISTENCIAS
  // ==========================================
  Widget _tabSesiones() {
    return StreamBuilder<List<Sesion>>(
      stream: _service.getSesiones(widget.nivel.id!),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFFFBBF24)),
          );
        }
        final sesiones = snapshot.data ?? [];
        if (sesiones.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.calendar_today_outlined,
                    color: AppColors.borde, size: 48),
                const SizedBox(height: 12),
                const Text('No hay sesiones registradas',
                    style:
                        TextStyle(color: AppColors.textoTerciario, fontSize: 14)),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _abrirFormularioSesion,
                  child: const Text('Registrar primera sesión',
                      style: TextStyle(color: Color(0xFFFBBF24))),
                ),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: sesiones.length,
          itemBuilder: (_, i) => _tarjetaSesion(sesiones[i]),
        );
      },
    );
  }

  Widget _tarjetaSesion(Sesion s) {
    final fecha = _formatearFecha(s.fecha);
    final total = s.presentesIds.length + s.ausentesIds.length;
    final pct = total > 0 ? (s.presentesIds.length / total * 100).round() : 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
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
            children: [
              Expanded(
                child: Text(s.tema,
                    style: const TextStyle(
                        color: AppColors.textoPrimario,
                        fontSize: 14,
                        fontWeight: FontWeight.w600)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF34D399).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('$pct% asist.',
                    style: const TextStyle(
                        color: Color(0xFF34D399), fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(fecha,
              style: const TextStyle(
                  color: AppColors.textoTerciario, fontSize: 12)),
          const SizedBox(height: 8),
          Row(
            children: [
              _miniChip(Icons.check_circle_outline,
                  '${s.presentesIds.length} presentes',
                  const Color(0xFF34D399)),
              const SizedBox(width: 8),
              _miniChip(Icons.cancel_outlined,
                  '${s.ausentesIds.length} ausentes', Colors.redAccent),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TAB 3: EVALUACIONES (ESCALA 0 A 20 PTS)
  // ==========================================
  Widget _tabEvaluaciones() {
    return StreamBuilder<List<EvaluacionAcademia>>(
      stream: _service.getEvaluaciones(widget.nivel.id!),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFFFBBF24)),
          );
        }
        final evaluaciones = snapshot.data ?? [];
        if (evaluaciones.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.assignment_outlined,
                    color: AppColors.borde, size: 48),
                const SizedBox(height: 12),
                const Text(
                  'No hay evaluaciones creadas',
                  style: TextStyle(color: AppColors.textoTerciario, fontSize: 14),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _abrirFormularioEvaluacion,
                  child: const Text('Crear primera evaluación',
                      style: TextStyle(color: Color(0xFFFBBF24))),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: evaluaciones.length,
          itemBuilder: (_, i) => _tarjetaEvaluacion(evaluaciones[i]),
        );
      },
    );
  }

  Widget _tarjetaEvaluacion(EvaluacionAcademia ev) {
    final fecha = _formatearFecha(ev.fechaEntrega);

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CalificarEvaluacionScreen(
              nivel: widget.nivel,
              evaluacion: ev,
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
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
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBBF24).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    ev.tipo.etiqueta.toUpperCase(),
                    style: const TextStyle(
                      color: Color(0xFFFBBF24),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ev.titulo,
                    style: const TextStyle(
                      color: AppColors.textoPrimario,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.borde),
              ],
            ),
            if (ev.descripcion.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                ev.descripcion,
                style: const TextStyle(
                  color: AppColors.textoTerciario,
                  fontSize: 12,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                _miniChip(
                  Icons.calendar_today,
                  'Entrega: $fecha',
                  AppColors.textoSecundario,
                ),
                const SizedBox(width: 8),
                _miniChip(
                  Icons.score,
                  'Máx: ${ev.ponderacionPuntos.toStringAsFixed(0)} pts',
                  const Color(0xFF60A5FA),
                ),
                const SizedBox(width: 8),
                _miniChip(
                  Icons.verified,
                  'Min: ${ev.notaMinima.toStringAsFixed(0)} pts',
                  const Color(0xFF10B981),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // TAB 4: PROFESORES
  // ==========================================
  Widget _tabProfesores() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _seccion('EQUIPO DOCENTE', const Color(0xFF60A5FA)),
          if (widget.nivel.profesoresNombres.isEmpty)
            _sinDatos('Sin profesores asignados')
          else
            ...widget.nivel.profesoresNombres.map(
              (n) => _chipPersona(n, const Color(0xFF60A5FA), Icons.person),
            ),
        ],
      ),
    );
  }

  // ==========================================
  // MODAL DE PROMOCIÓN DE NIVEL
  // ==========================================
  void _abrirDialogoPromocion({
    required String alumnoId,
    required String alumnoNombre,
    required double porcentajeAsistencia,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.fondoTarjeta,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StreamBuilder<List<NivelAcademia>>(
          stream: _service.getNiveles(),
          builder: (context, snapshot) {
            final todosNiveles = snapshot.data ?? [];
            // Niveles destino disponibles: otros niveles activos
            final otrosNiveles =
                todosNiveles.where((n) => n.id != widget.nivel.id).toList();

            String? nivelDestinoSeleccionado = otrosNiveles.isNotEmpty
                ? otrosNiveles.first.id
                : null;
            final notaFinalCtrl = TextEditingController(text: '16');
            final notasCtrl = TextEditingController();
            bool esGraduacionFinal = widget.nivel.numeroNivel == 4;

            return StatefulBuilder(
              builder: (context, setModalState) {
                return Padding(
                  padding: EdgeInsets.only(
                    left: 20,
                    right: 20,
                    top: 20,
                    bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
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
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF60A5FA)
                                    .withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.upgrade,
                                  color: Color(0xFF60A5FA), size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Promoción de Nivel',
                                    style: const TextStyle(
                                      color: AppColors.textoPrimario,
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    alumnoNombre,
                                    style: const TextStyle(
                                      color: Color(0xFFFBBF24),
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Métricas del alumno
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.fondoPrincipal,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.borde),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Column(
                                children: [
                                  const Text('NIVEL ACTUAL',
                                      style: TextStyle(
                                          color: AppColors.textoTerciario,
                                          fontSize: 11)),
                                  const SizedBox(height: 4),
                                  Text(widget.nivel.nombre,
                                      style: const TextStyle(
                                          color: AppColors.textoPrimario,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13)),
                                ],
                              ),
                              Container(
                                  width: 1,
                                  height: 28,
                                  color: AppColors.borde),
                              Column(
                                children: [
                                  const Text('ASISTENCIA',
                                      style: TextStyle(
                                          color: AppColors.textoTerciario,
                                          fontSize: 11)),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${porcentajeAsistencia.round()}%',
                                    style: TextStyle(
                                      color: porcentajeAsistencia >=
                                              widget.nivel
                                                  .porcentajeAsistenciaMinimo
                                          ? const Color(0xFF10B981)
                                          : Colors.redAccent,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Selección de Destino
                        const Text(
                          'DESTINO DEL ALUMNO',
                          style: TextStyle(
                            color: AppColors.textoTerciario,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            ChoiceChip(
                              label: const Text('Siguiente Nivel'),
                              selected: !esGraduacionFinal,
                              onSelected: (s) => setModalState(
                                  () => esGraduacionFinal = !s),
                              selectedColor: const Color(0xFFFBBF24),
                              backgroundColor: AppColors.fondoPrincipal,
                              labelStyle: TextStyle(
                                color: !esGraduacionFinal
                                    ? Colors.black
                                    : AppColors.textoSecundario,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: const Text('Graduación Final 🎓'),
                              selected: esGraduacionFinal,
                              onSelected: (s) =>
                                  setModalState(() => esGraduacionFinal = s),
                              selectedColor: const Color(0xFF10B981),
                              backgroundColor: AppColors.fondoPrincipal,
                              labelStyle: TextStyle(
                                color: esGraduacionFinal
                                    ? Colors.black
                                    : AppColors.textoSecundario,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),

                        if (!esGraduacionFinal && otrosNiveles.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: nivelDestinoSeleccionado,
                            dropdownColor: AppColors.fondoTarjeta,
                            style: const TextStyle(
                                color: AppColors.textoPrimario),
                            decoration: InputDecoration(
                              labelText: 'Seleccionar nivel de destino',
                              labelStyle: const TextStyle(
                                  color: AppColors.textoTerciario),
                              filled: true,
                              fillColor: AppColors.fondoPrincipal,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    const BorderSide(color: AppColors.borde),
                              ),
                            ),
                            items: otrosNiveles.map((n) {
                              return DropdownMenuItem<String>(
                                value: n.id,
                                child: Text(n.nombre),
                              );
                            }).toList(),
                            onChanged: (v) => setModalState(
                                () => nivelDestinoSeleccionado = v),
                          ),
                        ],
                        const SizedBox(height: 14),

                        // Promedio Final
                        const Text(
                          'PROMEDIO FINAL OBTENIDO (0 A 20 PTS)',
                          style: TextStyle(
                            color: AppColors.textoTerciario,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: notaFinalCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          style:
                              const TextStyle(color: AppColors.textoPrimario),
                          decoration: InputDecoration(
                            hintText: 'Ej: 16.5',
                            hintStyle: const TextStyle(
                                color: AppColors.textoTerciario),
                            filled: true,
                            fillColor: AppColors.fondoPrincipal,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                                  const BorderSide(color: AppColors.borde),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Observaciones
                        TextField(
                          controller: notasCtrl,
                          style:
                              const TextStyle(color: AppColors.textoPrimario),
                          maxLines: 2,
                          decoration: InputDecoration(
                            hintText:
                                'Observaciones pastorales / académicas...',
                            hintStyle: const TextStyle(
                                color: AppColors.textoTerciario),
                            filled: true,
                            fillColor: AppColors.fondoPrincipal,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                                  const BorderSide(color: AppColors.borde),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Botón de Confirmación
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: esGraduacionFinal
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFFFBBF24),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () async {
                              final notaFinal =
                                  double.tryParse(notaFinalCtrl.text.trim()) ??
                                      16.0;
                              final destNombre = !esGraduacionFinal &&
                                      nivelDestinoSeleccionado != null
                                  ? otrosNiveles
                                      .firstWhere(
                                          (n) =>
                                              n.id ==
                                              nivelDestinoSeleccionado,
                                          orElse: () => otrosNiveles.first)
                                      .nombre
                                  : null;

                              final messenger = ScaffoldMessenger.of(context);
                              Navigator.pop(ctx);

                              await _service.promoverAlumnoNivel(
                                nivelOrigenId: widget.nivel.id!,
                                nivelOrigenNombre: widget.nivel.nombre,
                                nivelDestinoId: esGraduacionFinal
                                    ? null
                                    : nivelDestinoSeleccionado,
                                nivelDestinoNombre: destNombre,
                                alumnoId: alumnoId,
                                alumnoNombre: alumnoNombre,
                                promedioFinal: notaFinal,
                                porcentajeAsistencia: porcentajeAsistencia,
                                promovidoPorId: 'profesor',
                                promovidoPorNombre: 'Coordinador Académico',
                                notas: notasCtrl.text.trim(),
                              );

                              if (!mounted) return;
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    esGraduacionFinal
                                        ? '🎓 ¡$alumnoNombre graduado con éxito de la Academia!'
                                        : '✓ $alumnoNombre promovido a $destNombre',
                                  ),
                                  backgroundColor: const Color(0xFF10B981),
                                ),
                              );
                            },
                            child: Text(
                              esGraduacionFinal
                                  ? 'Graduar Alumno 🎓'
                                  : 'Confirmar Promoción ➔',
                              style: const TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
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
  }

  // ==========================================
  // HELPERS VISUALES
  // ==========================================
  Widget _miniChip(IconData icono, String texto, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, color: color, size: 12),
          const SizedBox(width: 4),
          Text(texto, style: TextStyle(color: color, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _seccion(String titulo, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 14,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            titulo,
            style: TextStyle(
              color: color,
              fontSize: 11,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _chipPersona(String nombre, Color color, IconData icono) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.fondoTarjeta,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icono, color: color, size: 16),
          ),
          const SizedBox(width: 10),
          Text(
            nombre,
            style: const TextStyle(
              color: AppColors.textoPrimario,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sinDatos(String texto) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        texto,
        style: const TextStyle(color: AppColors.borde, fontSize: 12),
      ),
    );
  }

  void _abrirFormularioSesion() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.fondoTarjeta,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FormularioSesion(
        nivel: widget.nivel,
        onGuardar: (s) async {
          await _service.agregarSesion(widget.nivel.id!, s);
          if (!mounted) return;
          Navigator.pop(context);
        },
      ),
    );
  }

  void _abrirFormularioEvaluacion() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.fondoTarjeta,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FormularioEvaluacionScreen(
        nivelId: widget.nivel.id!,
        onGuardar: (ev) async {
          await _service.agregarEvaluacion(widget.nivel.id!, ev);
          if (!mounted) return;
          Navigator.pop(context);
        },
      ),
    );
  }
}
