import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/academia_model.dart';
import '../../theme/app_theme.dart';

class FormularioSesion extends StatefulWidget {
  final NivelAcademia nivel;
  final Function(Sesion) onGuardar;
  const FormularioSesion(
      {super.key, required this.nivel, required this.onGuardar});

  @override
  State<FormularioSesion> createState() => _FormularioSesionState();
}

class _FormularioSesionState extends State<FormularioSesion> {
  final _tema = TextEditingController();
  DateTime _fecha = DateTime.now();
  final Map<String, bool> _asistencia = {};
  bool _cargando = false;

  @override
  void initState() {
    super.initState();
    // Inicializar asistencia con todos los alumnos
    for (final id in widget.nivel.alumnosIds) {
      _asistencia[id] = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20, right: 20, top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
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
            const Text('Nueva sesión',
                style: TextStyle(
                    color: AppColors.textoPrimario,
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),

            // Tema
            const Text('TEMA DE LA CLASE',
                style: TextStyle(
                    color: AppColors.textoTerciario,
                    fontSize: 11,
                    letterSpacing: 0.8)),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: AppColors.fondoPrincipal,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.fondoInput),
              ),
              child: TextField(
                controller: _tema,
                style: const TextStyle(
                    color: AppColors.textoPrimario, fontSize: 14),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Fecha
            const Text('FECHA',
                style: TextStyle(
                    color: AppColors.textoTerciario,
                    fontSize: 11,
                    letterSpacing: 0.8)),
            const SizedBox(height: 6),
            GestureDetector(
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: _fecha,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                  builder: (_, child) => Theme(
                    data: ThemeData.dark().copyWith(
                      colorScheme: const ColorScheme.dark(
                          primary: Color(0xFFFBBF24)),
                    ),
                    child: child!,
                  ),
                );
                if (d != null) setState(() => _fecha = d);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.fondoPrincipal,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.fondoInput),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today,
                        color: Color(0xFFFBBF24), size: 16),
                    const SizedBox(width: 10),
                    Text(
                      DateFormat('dd/MM/yyyy').format(_fecha),
                      style: const TextStyle(
                          color: AppColors.textoPrimario, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Asistencia
            Row(
              children: [
                const Text('ASISTENCIA',
                    style: TextStyle(
                        color: AppColors.textoTerciario,
                        fontSize: 11,
                        letterSpacing: 0.8)),
                const Spacer(),
                TextButton(
                  onPressed: () => setState(() {
                    _asistencia.updateAll((key, val) => false);
                  }),
                  child: const Text('Todos ausentes',
                      style: TextStyle(
                          color: AppColors.error,
                          fontSize: 11)),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _asistencia.updateAll((key, val) => true);
                  }),
                  child: const Text('Todos presentes',
                      style: TextStyle(
                          color: Color(0xFF34D399),
                          fontSize: 11)),
                ),
              ],
            ),

            if (widget.nivel.alumnosIds.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('No hay alumnos en este nivel',
                    style: TextStyle(
                        color: AppColors.borde, fontSize: 12)),
              )
            else
              ...widget.nivel.alumnosIds
                  .asMap()
                  .entries
                  .map((e) {
                final i = e.key;
                final id = e.value;
                final nombre = widget.nivel.alumnosNombres[i];
                final presente = _asistencia[id] ?? false;
                return Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  decoration: BoxDecoration(
                    color: AppColors.fondoPrincipal,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: CheckboxListTile(
                    value: presente,
                    activeColor: const Color(0xFF34D399),
                    checkColor: AppColors.textoPrimario,
                    title: Text(nombre,
                        style: const TextStyle(
                            color: AppColors.textoPrimario, fontSize: 13)),
                    secondary: Icon(
                      presente
                          ? Icons.check_circle
                          : Icons.cancel_outlined,
                      color: presente
                          ? const Color(0xFF34D399)
                          : Colors.redAccent,
                      size: 20,
                    ),
                    onChanged: (v) => setState(
                        () => _asistencia[id] = v ?? false),
                  ),
                );
              }),

            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _cargando ? null : _guardar,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFBBF24),
                  padding:
                      const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: _cargando
                    ? const CircularProgressIndicator(
                        color: AppColors.textoPrimario)
                    : const Text('Guardar sesión',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textoPrimario)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _guardar() async {
    if (_tema.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El tema es obligatorio'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() => _cargando = true);
    final presentes = _asistencia.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toList();
    final ausentes = _asistencia.entries
        .where((e) => !e.value)
        .map((e) => e.key)
        .toList();

    final presentesNombres = widget.nivel.alumnosIds
        .asMap()
        .entries
        .where((e) => presentes.contains(e.value))
        .map((e) => widget.nivel.alumnosNombres[e.key])
        .toList();

    final ausentesNombres = widget.nivel.alumnosIds
        .asMap()
        .entries
        .where((e) => ausentes.contains(e.value))
        .map((e) => widget.nivel.alumnosNombres[e.key])
        .toList();

    final sesion = Sesion(
      nivelId: widget.nivel.id!,
      nivelNombre: widget.nivel.nombre,
      fecha: _fecha,
      tema: _tema.text.trim(),
      presentesIds: presentes,
      presentesNombres: presentesNombres,
      ausentesIds: ausentes,
      ausentesNombres: ausentesNombres,
    );
    await widget.onGuardar(sesion);
    if (!mounted) return;
    setState(() => _cargando = false);
  }
}
