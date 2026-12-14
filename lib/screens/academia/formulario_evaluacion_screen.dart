import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/academia_model.dart';
import '../../theme/app_theme.dart';

class FormularioEvaluacionScreen extends StatefulWidget {
  final String nivelId;
  final EvaluacionAcademia? evaluacion;
  final Function(EvaluacionAcademia) onGuardar;

  const FormularioEvaluacionScreen({
    super.key,
    required this.nivelId,
    this.evaluacion,
    required this.onGuardar,
  });

  @override
  State<FormularioEvaluacionScreen> createState() =>
      _FormularioEvaluacionScreenState();
}

class _FormularioEvaluacionScreenState
    extends State<FormularioEvaluacionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloCtrl = TextEditingController();
  final _descripcionCtrl = TextEditingController();
  final _puntosCtrl = TextEditingController(text: '20');
  final _notaMinimaCtrl = TextEditingController(text: '14');

  late TipoEvaluacion _tipo;
  late DateTime _fechaEntrega;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    if (widget.evaluacion != null) {
      _tituloCtrl.text = widget.evaluacion!.titulo;
      _descripcionCtrl.text = widget.evaluacion!.descripcion;
      _puntosCtrl.text = widget.evaluacion!.ponderacionPuntos.toStringAsFixed(0);
      _notaMinimaCtrl.text = widget.evaluacion!.notaMinima.toStringAsFixed(0);
      _tipo = widget.evaluacion!.tipo;
      _fechaEntrega = widget.evaluacion!.fechaEntrega;
    } else {
      _tipo = TipoEvaluacion.tarea;
      _fechaEntrega = DateTime.now().add(const Duration(days: 7));
    }
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _descripcionCtrl.dispose();
    _puntosCtrl.dispose();
    _notaMinimaCtrl.dispose();
    super.dispose();
  }

  Future<void> _seleccionarFecha() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _fechaEntrega,
      firstDate: DateTime.now().subtract(const Duration(days: 90)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFFFBBF24),
              onPrimary: Colors.black,
              surface: AppColors.fondoTarjeta,
              onSurface: AppColors.textoPrimario,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _fechaEntrega = picked);
    }
  }

  void _guardar() {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _guardando = true);

    final puntos = double.tryParse(_puntosCtrl.text.trim()) ?? 20.0;
    final notaMin = double.tryParse(_notaMinimaCtrl.text.trim()) ?? 14.0;

    final eval = EvaluacionAcademia(
      id: widget.evaluacion?.id,
      nivelId: widget.nivelId,
      titulo: _tituloCtrl.text.trim(),
      descripcion: _descripcionCtrl.text.trim(),
      tipo: _tipo,
      fechaEntrega: _fechaEntrega,
      ponderacionPuntos: puntos,
      notaMinima: notaMin,
      creadoPorId: widget.evaluacion?.creadoPorId,
      creadoPorNombre: widget.evaluacion?.creadoPorNombre,
      fechaCreacion: widget.evaluacion?.fechaCreacion ?? DateTime.now(),
    );

    widget.onGuardar(eval);
  }

  @override
  Widget build(BuildContext context) {
    final esEdicion = widget.evaluacion != null;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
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
                      color: const Color(0xFFFBBF24).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.assignment,
                        color: Color(0xFFFBBF24), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    esEdicion ? 'Editar Evaluación' : 'Nueva Evaluación',
                    style: const TextStyle(
                      color: AppColors.textoPrimario,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Título
              const Text(
                'TÍTULO DE LA ACTIVIDAD',
                style: TextStyle(
                  color: AppColors.textoTerciario,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _tituloCtrl,
                style: const TextStyle(color: AppColors.textoPrimario),
                decoration: _inputDecoration('Ej: Examen Parcial de Doctrina'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Ingresa un título' : null,
              ),
              const SizedBox(height: 14),

              // Tipo de Evaluación
              const Text(
                'TIPO DE EVALUACIÓN',
                style: TextStyle(
                  color: AppColors.textoTerciario,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: TipoEvaluacion.values.map((t) {
                  final seleccionada = _tipo == t;
                  return ChoiceChip(
                    label: Text(t.etiqueta),
                    selected: seleccionada,
                    onSelected: (_) => setState(() => _tipo = t),
                    selectedColor: const Color(0xFFFBBF24),
                    backgroundColor: AppColors.fondoPrincipal,
                    labelStyle: TextStyle(
                      color: seleccionada ? Colors.black : AppColors.textoSecundario,
                      fontWeight:
                          seleccionada ? FontWeight.bold : FontWeight.normal,
                      fontSize: 12,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              // Descripción
              const Text(
                'INSTRUCCIONES / DETALLES',
                style: TextStyle(
                  color: AppColors.textoTerciario,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _descripcionCtrl,
                style: const TextStyle(color: AppColors.textoPrimario),
                maxLines: 2,
                decoration:
                    _inputDecoration('Temas a evaluar o pautas para los alumnos'),
              ),
              const SizedBox(height: 14),

              // Fecha de Entrega
              const Text(
                'FECHA LÍMITE / REALIZACIÓN',
                style: TextStyle(
                  color: AppColors.textoTerciario,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: _seleccionarFecha,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.fondoPrincipal,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.borde),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today,
                          color: Color(0xFFFBBF24), size: 18),
                      const SizedBox(width: 10),
                      Text(
                        () {
                          try {
                            return DateFormat("EEEE d 'de' MMMM, yyyy", 'es')
                                .format(_fechaEntrega);
                          } catch (_) {
                            return DateFormat('dd/MM/yyyy').format(_fechaEntrega);
                          }
                        }(),
                        style: const TextStyle(
                          color: AppColors.textoPrimario,
                          fontSize: 14,
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.edit,
                          color: AppColors.textoTerciario, size: 16),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Ponderación y Nota Mínima (Escala 0 a 20 pts)
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'MÁXIMO (0-20 PTS)',
                          style: TextStyle(
                            color: AppColors.textoTerciario,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _puntosCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          style:
                              const TextStyle(color: AppColors.textoPrimario),
                          decoration: _inputDecoration('20'),
                          validator: (v) {
                            final val = double.tryParse(v ?? '');
                            if (val == null || val <= 0 || val > 20) {
                              return '1 a 20';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'MÍNIMO APROBATORIO',
                          style: TextStyle(
                            color: AppColors.textoTerciario,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _notaMinimaCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          style:
                              const TextStyle(color: AppColors.textoPrimario),
                          decoration: _inputDecoration('14'),
                          validator: (v) {
                            final val = double.tryParse(v ?? '');
                            if (val == null || val <= 0 || val > 20) {
                              return '1 a 20';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Botón Guardar
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _guardando ? null : _guardar,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFBBF24),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _guardando
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                      : Text(
                          esEdicion ? 'Actualizar Evaluación' : 'Crear Evaluación',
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
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.textoTerciario, fontSize: 13),
      filled: true,
      fillColor: AppColors.fondoPrincipal,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.borde),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.borde),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFFBBF24)),
      ),
    );
  }
}
