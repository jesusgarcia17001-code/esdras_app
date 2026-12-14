import 'package:flutter/material.dart';
import '../../models/evento_model.dart';
import '../../models/red_model.dart';
import '../../services/firestore_service.dart';
import '../../services/permisos_eventos.dart';
import '../../theme/app_theme.dart';
import 'package:intl/intl.dart';

class FormularioEventoScreen extends StatefulWidget {
  final Evento? eventoExistente;

  const FormularioEventoScreen({super.key, this.eventoExistente});

  @override
  State<FormularioEventoScreen> createState() => _FormularioEventoScreenState();
}

class _FormularioEventoScreenState extends State<FormularioEventoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = FirestoreService();

  late TextEditingController _tituloController;
  late TextEditingController _descripcionController;
  late TextEditingController _lugarController;
  late TextEditingController _aforoController;
  late TextEditingController _costoController;

  late String _tipoSeleccionado;
  late String _modalidadSeleccionada;
  late String _estadoSeleccionado;
  late DateTime _fechaInicio;
  DateTime? _fechaFin;
  DateTime? _fechaLimiteInscripcion;
  List<String> _redesSeleccionadas = [];
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final ev = widget.eventoExistente;
    _tituloController = TextEditingController(text: ev?.titulo ?? '');
    _descripcionController = TextEditingController(text: ev?.descripcion ?? '');
    _lugarController = TextEditingController(text: ev?.lugar ?? '');
    _aforoController = TextEditingController(
        text: ev?.aforoMaximo != null ? ev!.aforoMaximo.toString() : '');
    _costoController = TextEditingController(
        text: ev != null && ev.costo > 0 ? ev.costo.toStringAsFixed(0) : '');

    _tipoSeleccionado = ev?.tipo ?? TipoEvento.encuentro;
    _modalidadSeleccionada =
        ev?.modalidad ?? ModalidadAdmision.postulacionCelular;
    _estadoSeleccionado = ev?.estado ?? EstadoEvento.publicado;
    _fechaInicio = ev?.fechaInicio ?? DateTime.now().add(const Duration(days: 14));
    _fechaFin = ev?.fechaFin;
    _fechaLimiteInscripcion = ev?.fechaLimiteInscripcion;
    _redesSeleccionadas = List.from(ev?.redesObjetivoIds ?? []);
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _descripcionController.dispose();
    _lugarController.dispose();
    _aforoController.dispose();
    _costoController.dispose();
    super.dispose();
  }

  Future<void> _seleccionarFecha(
      BuildContext context, DateTime inicial, Function(DateTime) onSelected) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.acento,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textoPrimario,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      onSelected(picked);
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _guardando = true);

    try {
      final permisos = await PermisosEventos.cargar();
      final permitido = widget.eventoExistente == null
          ? permisos.puedeCrearEvento()
          : permisos.puedeEditarEvento(widget.eventoExistente!);
      if (!permitido) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No tienes permisos para administrar este evento'),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }

      final aforo = int.tryParse(_aforoController.text.trim());
      final costo = double.tryParse(_costoController.text.trim()) ?? 0.0;
      final creadorId = permisos.uidActual;

      final evento = Evento(
        id: widget.eventoExistente?.id,
        iglesiaId: _service.iglesiaId,
        titulo: _tituloController.text.trim(),
        descripcion: _descripcionController.text.trim().isEmpty
            ? null
            : _descripcionController.text.trim(),
        tipo: _tipoSeleccionado,
        modalidad: _modalidadSeleccionada,
        estado: _estadoSeleccionado,
        fechaInicio: _fechaInicio,
        fechaFin: _fechaFin,
        fechaLimiteInscripcion: _fechaLimiteInscripcion,
        lugar: _lugarController.text.trim().isEmpty
            ? null
            : _lugarController.text.trim(),
        aforoMaximo: aforo,
        costo: costo,
        redesObjetivoIds: _redesSeleccionadas,
        creadoPorId: widget.eventoExistente?.creadoPorId ?? creadorId,
        fechaCreacion: widget.eventoExistente?.fechaCreacion ?? DateTime.now(),
        totalInscritos: widget.eventoExistente?.totalInscritos ?? 0,
        totalConfirmados: widget.eventoExistente?.totalConfirmados ?? 0,
        totalPagados: widget.eventoExistente?.totalPagados ?? 0,
        recaudacionTotal: widget.eventoExistente?.recaudacionTotal ?? 0.0,
      );

      if (widget.eventoExistente == null) {
        await _service.crearEvento(evento);
      } else {
        await _service.actualizarEvento(evento);
      }

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.eventoExistente == null
                ? 'Evento creado exitosamente'
                : 'Evento actualizado correctamente'),
            backgroundColor: AppColors.exito,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al guardar evento: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Scaffold(
      backgroundColor: AppColors.fondoPrincipal,
      appBar: AppBar(
        title: Text(
          widget.eventoExistente == null ? 'Nuevo Evento o Encuentro' : 'Editar Evento',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Tipo de Evento
            const Text('TIPO DE EVENTO',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textoSecundario,
                    letterSpacing: 0.5)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppColors.fondoTarjeta,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borde),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _tipoSeleccionado,
                  items: TipoEvento.todos.map((tipo) {
                    return DropdownMenuItem<String>(
                      value: tipo,
                      child: Row(
                        children: [
                          Text(TipoEvento.icono(tipo),
                              style: const TextStyle(fontSize: 20)),
                          const SizedBox(width: 12),
                          Text(TipoEvento.nombre(tipo),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textoPrimario)),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _tipoSeleccionado = val);
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Título
            const Text('TÍTULO DEL EVENTO *',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textoSecundario,
                    letterSpacing: 0.5)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _tituloController,
              decoration: InputDecoration(
                hintText: 'Ej. Encuentro de Mujeres "Peniel" 2026',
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
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Ingresa el título del evento' : null,
            ),
            const SizedBox(height: 16),

            // Modalidad de Admisión
            const Text('MODALIDAD DE INSCRIPCIÓN',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textoSecundario,
                    letterSpacing: 0.5)),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: AppColors.fondoTarjeta,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borde),
              ),
              child: Column(
                children: [
                  RadioListTile<String>(
                    title: const Text('Por Postulación Celular (Recomendado para Encuentros)',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text(
                        'Los líderes de célula postulan e invitan a sus discípulos y confirman su asistencia.',
                        style: TextStyle(fontSize: 12, color: AppColors.textoSecundario)),
                    value: ModalidadAdmision.postulacionCelular,
                    groupValue: _modalidadSeleccionada,
                    activeColor: AppColors.acento,
                    onChanged: (v) => setState(() => _modalidadSeleccionada = v!),
                  ),
                  const Divider(height: 1),
                  RadioListTile<String>(
                    title: const Text('Abierta a la Congregación',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text(
                        'Cualquier miembro o creyente puede postularse directamente desde su app.',
                        style: TextStyle(fontSize: 12, color: AppColors.textoSecundario)),
                    value: ModalidadAdmision.abierta,
                    groupValue: _modalidadSeleccionada,
                    activeColor: AppColors.acento,
                    onChanged: (v) => setState(() => _modalidadSeleccionada = v!),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Fechas
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('FECHA DE INICIO *',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textoSecundario)),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: () => _seleccionarFecha(
                            context, _fechaInicio, (d) => setState(() => _fechaInicio = d)),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                          decoration: BoxDecoration(
                            color: AppColors.fondoTarjeta,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.borde),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_month,
                                  size: 18, color: AppColors.acento),
                              const SizedBox(width: 8),
                              Text(dateFormat.format(_fechaInicio),
                                  style: const TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('FECHA FIN (OPCIONAL)',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textoSecundario)),
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: () => _seleccionarFecha(
                            context,
                            _fechaFin ?? _fechaInicio.add(const Duration(days: 2)),
                            (d) => setState(() => _fechaFin = d)),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                          decoration: BoxDecoration(
                            color: AppColors.fondoTarjeta,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.borde),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today,
                                  size: 18, color: AppColors.textoSecundario),
                              const SizedBox(width: 8),
                              Text(
                                  _fechaFin != null
                                      ? dateFormat.format(_fechaFin!)
                                      : 'Mismo día',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: _fechaFin != null
                                          ? AppColors.textoPrimario
                                          : AppColors.textoSecundario)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Lugar
            const Text('LUGAR O SEDE',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textoSecundario,
                    letterSpacing: 0.5)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _lugarController,
              decoration: InputDecoration(
                hintText: 'Ej. Campamento Sinaí / Templo Central',
                prefixIcon: const Icon(Icons.place_outlined, color: AppColors.acento),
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
              ),
            ),
            const SizedBox(height: 16),

            // Aforo y Costo
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('CUPO MÁXIMO',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textoSecundario)),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _aforoController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          hintText: 'Ilimitado',
                          prefixIcon: const Icon(Icons.people_outline,
                              color: AppColors.textoSecundario),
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
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('COSTO / APORTE (\$)',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textoSecundario)),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _costoController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          hintText: '0 (Gratuito)',
                          prefixIcon: const Icon(Icons.attach_money,
                              color: AppColors.exito),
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
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Descripción
            const Text('DESCRIPCIÓN O INSTRUCCIONES',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textoSecundario,
                    letterSpacing: 0.5)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _descripcionController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Detalles sobre transporte, qué llevar, horario de salida...',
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
              ),
            ),
            const SizedBox(height: 16),

            // Filtro por Redes
            StreamBuilder<List<Red>>(
              stream: _service.getRedes(),
              builder: (context, snapshot) {
                final redes = snapshot.data ?? [];
                if (redes.isEmpty) return const SizedBox.shrink();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('DIRIGIDO A REDES ESPECÍFICAS (OPCIONAL)',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textoSecundario,
                            letterSpacing: 0.5)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: redes.map((r) {
                        final sel = _redesSeleccionadas.contains(r.id);
                        return FilterChip(
                          label: Text('${r.icono} ${r.nombre}'),
                          selected: sel,
                          selectedColor: AppColors.acento.withValues(alpha: 0.15),
                          checkmarkColor: AppColors.acento,
                          labelStyle: TextStyle(
                            color: sel ? AppColors.acento : AppColors.textoPrimario,
                            fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                          ),
                          onSelected: (val) {
                            setState(() {
                              if (val) {
                                _redesSeleccionadas.add(r.id!);
                              } else {
                                _redesSeleccionadas.remove(r.id);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                  ],
                );
              },
            ),

            // Estado del Evento
            const Text('ESTADO',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textoSecundario,
                    letterSpacing: 0.5)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppColors.fondoTarjeta,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borde),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _estadoSeleccionado,
                  items: [
                    EstadoEvento.publicado,
                    EstadoEvento.enCurso,
                    EstadoEvento.borrador,
                    EstadoEvento.finalizado,
                    EstadoEvento.cancelado,
                  ].map((st) {
                    return DropdownMenuItem<String>(
                      value: st,
                      child: Text(EstadoEvento.nombre(st),
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _estadoSeleccionado = val);
                  },
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Botón Guardar
            ElevatedButton(
              onPressed: _guardando ? null : _guardar,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.acento,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: _guardando
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : Text(
                      widget.eventoExistente == null
                          ? 'CREAR Y ABRIR INSCRIPCIONES'
                          : 'GUARDAR CAMBIOS',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                    ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
