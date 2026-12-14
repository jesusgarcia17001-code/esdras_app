import 'package:flutter/material.dart';
import '../../models/academia_model.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';

class CalificarEvaluacionScreen extends StatefulWidget {
  final NivelAcademia nivel;
  final EvaluacionAcademia evaluacion;

  const CalificarEvaluacionScreen({
    super.key,
    required this.nivel,
    required this.evaluacion,
  });

  @override
  State<CalificarEvaluacionScreen> createState() =>
      _CalificarEvaluacionScreenState();
}

class _CalificarEvaluacionScreenState extends State<CalificarEvaluacionScreen> {
  final _service = FirestoreService();

  // Mapa de notas y observaciones por alumnoId
  final Map<String, TextEditingController> _notasControllers = {};
  final Map<String, TextEditingController> _obsControllers = {};
  bool _inicializado = false;
  bool _guardando = false;

  @override
  void dispose() {
    for (final c in _notasControllers.values) {
      c.dispose();
    }
    for (final c in _obsControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _prepararControladores(List<CalificacionAlumno> existentes) {
    if (_inicializado) return;
    final mapExistentes = {for (var c in existentes) c.alumnoId: c};

    for (int i = 0; i < widget.nivel.alumnosIds.length; i++) {
      final aId = widget.nivel.alumnosIds[i];
      final calif = mapExistentes[aId];
      final notaTexto = calif != null
          ? (calif.nota % 1 == 0
              ? calif.nota.toInt().toString()
              : calif.nota.toStringAsFixed(1))
          : '';
      _notasControllers[aId] = TextEditingController(text: notaTexto);
      _obsControllers[aId] =
          TextEditingController(text: calif?.observaciones ?? '');
    }
    _inicializado = true;
  }

  Future<void> _guardar() async {
    setState(() => _guardando = true);
    try {
      final List<CalificacionAlumno> listaParaGuardar = [];

      for (int i = 0; i < widget.nivel.alumnosIds.length; i++) {
        final aId = widget.nivel.alumnosIds[i];
        final aNombre = i < widget.nivel.alumnosNombres.length
            ? widget.nivel.alumnosNombres[i]
            : 'Alumno';

        final notaTxt = _notasControllers[aId]?.text.trim() ?? '';
        final obsTxt = _obsControllers[aId]?.text.trim() ?? '';

        if (notaTxt.isNotEmpty) {
          final notaNum = double.tryParse(notaTxt) ?? 0.0;
          // Clampeado seguro a 0..20
          final notaValida = notaNum.clamp(0.0, 20.0);

          listaParaGuardar.add(
            CalificacionAlumno(
              evaluacionId: widget.evaluacion.id!,
              nivelId: widget.nivel.id!,
              alumnoId: aId,
              alumnoNombre: aNombre,
              nota: notaValida,
              observaciones: obsTxt,
              fechaCalificacion: DateTime.now(),
            ),
          );
        }
      }

      await _service.guardarCalificacionesLote(
        widget.nivel.id!,
        widget.evaluacion.id!,
        listaParaGuardar,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ Calificaciones guardadas exitosamente'),
          backgroundColor: Color(0xFF10B981),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al guardar: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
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
              widget.evaluacion.titulo,
              style: const TextStyle(
                color: AppColors.textoPrimario,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${widget.nivel.nombre} · Escala 0 a 20 pts',
              style: const TextStyle(
                color: Color(0xFFFBBF24),
                fontSize: 12,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Guardar calificaciones',
            icon: _guardando
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFFFBBF24),
                    ),
                  )
                : const Icon(Icons.check, color: Color(0xFFFBBF24)),
            onPressed: _guardando ? null : _guardar,
          ),
        ],
      ),
      body: StreamBuilder<List<CalificacionAlumno>>(
        stream: _service.getCalificacionesEvaluacion(
          widget.nivel.id!,
          widget.evaluacion.id!,
        ),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !_inicializado) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFFFBBF24)),
            );
          }

          final existentes = snapshot.data ?? [];
          _prepararControladores(existentes);

          if (widget.nivel.alumnosIds.isEmpty) {
            return const Center(
              child: Text(
                'No hay alumnos inscritos en este nivel.',
                style: TextStyle(color: AppColors.textoTerciario),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: widget.nivel.alumnosIds.length,
            itemBuilder: (context, index) {
              final aId = widget.nivel.alumnosIds[index];
              final aNombre = index < widget.nivel.alumnosNombres.length
                  ? widget.nivel.alumnosNombres[index]
                  : 'Alumno';

              return _tarjetaAlumno(aId, aNombre);
            },
          );
        },
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          color: AppColors.fondoTarjeta,
          border: Border(top: BorderSide(color: AppColors.borde)),
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${widget.nivel.alumnosIds.length} Alumnos inscritos\nAprobatoria: ≥ ${widget.evaluacion.notaMinima.toStringAsFixed(0)} pts',
                  style: const TextStyle(
                    color: AppColors.textoTerciario,
                    fontSize: 12,
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: _guardando ? null : _guardar,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFBBF24),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.save, color: Colors.black, size: 18),
                label: const Text(
                  'Guardar Todo',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tarjetaAlumno(String alumnoId, String alumnoNombre) {
    final notaCtrl = _notasControllers[alumnoId]!;
    final obsCtrl = _obsControllers[alumnoId]!;

    final notaVal = double.tryParse(notaCtrl.text.trim());
    final bool calificado = notaVal != null;
    final bool aprobado = calificado && notaVal >= widget.evaluacion.notaMinima;

    Color estadoColor;
    String estadoTexto;

    if (!calificado) {
      estadoColor = AppColors.textoTerciario;
      estadoTexto = 'Sin calificar';
    } else if (aprobado) {
      estadoColor = const Color(0xFF10B981); // Verde
      estadoTexto = 'Aprobado (${notaVal.toStringAsFixed(1)} / 20)';
    } else {
      estadoColor = Colors.redAccent; // Rojo
      estadoTexto = 'Reprobado (${notaVal.toStringAsFixed(1)} / 20)';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.fondoTarjeta,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: calificado
              ? estadoColor.withValues(alpha: 0.3)
              : AppColors.borde.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: const Color(0xFFFBBF24).withValues(alpha: 0.15),
                child: Text(
                  alumnoNombre.isNotEmpty
                      ? alumnoNombre[0].toUpperCase()
                      : 'A',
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
                      alumnoNombre,
                      style: const TextStyle(
                        color: AppColors.textoPrimario,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      estadoTexto,
                      style: TextStyle(
                        color: estadoColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              // Campo numérico de calificación (0 - 20)
              Container(
                width: 72,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.fondoPrincipal,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: calificado
                        ? estadoColor
                        : AppColors.borde,
                  ),
                ),
                child: TextField(
                  controller: notaCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: estadoColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: const InputDecoration(
                    hintText: '0-20',
                    hintStyle: TextStyle(
                      color: AppColors.textoTerciario,
                      fontSize: 12,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 10),
                  ),
                  onChanged: (v) {
                    final val = double.tryParse(v);
                    if (val != null && val > 20) {
                      notaCtrl.text = '20';
                    }
                    setState(() {});
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Botones de acceso rápido para notas comunes
          Row(
            children: [
              const Text(
                'Nota rápida:',
                style: TextStyle(
                  color: AppColors.textoTerciario,
                  fontSize: 11,
                ),
              ),
              const SizedBox(width: 6),
              _chipNotaRapida(notaCtrl, '14'),
              const SizedBox(width: 4),
              _chipNotaRapida(notaCtrl, '16'),
              const SizedBox(width: 4),
              _chipNotaRapida(notaCtrl, '18'),
              const SizedBox(width: 4),
              _chipNotaRapida(notaCtrl, '20'),
              const Spacer(),
              // Botón borrar nota
              if (calificado)
                GestureDetector(
                  onTap: () {
                    notaCtrl.clear();
                    setState(() {});
                  },
                  child: const Text(
                    'Limpiar',
                    style: TextStyle(
                      color: AppColors.textoTerciario,
                      fontSize: 11,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),

          // Observaciones opcionales
          TextField(
            controller: obsCtrl,
            style: const TextStyle(
              color: AppColors.textoPrimario,
              fontSize: 12,
            ),
            decoration: InputDecoration(
              hintText: 'Observación (opcional)...',
              hintStyle: const TextStyle(
                color: AppColors.textoTerciario,
                fontSize: 12,
              ),
              isDense: true,
              filled: true,
              fillColor: AppColors.fondoPrincipal.withValues(alpha: 0.5),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chipNotaRapida(TextEditingController ctrl, String valor) {
    return InkWell(
      onTap: () {
        ctrl.text = valor;
        setState(() {});
      },
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.fondoPrincipal,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.borde),
        ),
        child: Text(
          valor,
          style: const TextStyle(
            color: Color(0xFFFBBF24),
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
