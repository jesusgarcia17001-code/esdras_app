import 'package:flutter/material.dart';
import '../../models/miembro_model.dart';
import '../../models/academia_model.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';

class FormularioNivel extends StatefulWidget {
  final NivelAcademia? nivel;
  final Function(NivelAcademia) onGuardar;
  const FormularioNivel(
      {super.key, this.nivel, required this.onGuardar});

  @override
  State<FormularioNivel> createState() => _FormularioNivelState();
}

class _FormularioNivelState extends State<FormularioNivel> {
  final _service = FirestoreService();
  final _nombre = TextEditingController();
  final _descripcion = TextEditingController();
  List<Miembro> _todosMiembros = [];
  List<Miembro> _profesores = [];
  List<Miembro> _alumnos = [];
  bool _cargando = false;

  @override
  void initState() {
    super.initState();
    _service.getMiembros().listen((l) {
      if (!mounted) return;
      setState(() => _todosMiembros = l);
    });
    if (widget.nivel != null) {
      _nombre.text = widget.nivel!.nombre;
      _descripcion.text = widget.nivel!.descripcion;
    }
  }

  void _seleccionar({
    required String titulo,
    required Color color,
    required List<Miembro> seleccionados,
    required Function(List<Miembro>) onConfirmar,
  }) {
    final temp = List<Miembro>.from(seleccionados);
    var busqueda = '';
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) {
          final filtrados = busqueda.isEmpty
              ? _todosMiembros
              : _todosMiembros
                  .where((m) => m.nombreCompleto
                      .toLowerCase()
                      .contains(busqueda.toLowerCase()))
                  .toList();
          return AlertDialog(
            backgroundColor: AppColors.fondoTarjeta,
            title: Text(titulo,
                style: const TextStyle(color: AppColors.textoPrimario)),
            content: SizedBox(
              width: double.maxFinite,
              height: 360,
              child: Column(
                children: [
                  if (_todosMiembros.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TextField(
                        style: const TextStyle(
                            color: AppColors.textoPrimario, fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Buscar por nombre...',
                          hintStyle: const TextStyle(
                              color: AppColors.textoTerciario, fontSize: 13),
                          prefixIcon: const Icon(Icons.search,
                              color: AppColors.textoTerciario, size: 18),
                          isDense: true,
                          filled: true,
                          fillColor: AppColors.textoPrimario.withValues(alpha: 0.05),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onChanged: (v) => setS(() => busqueda = v),
                      ),
                    ),
                  Expanded(
                    child: _todosMiembros.isEmpty
                        ? const Center(
                            child: Text('No hay miembros registrados',
                                style: TextStyle(color: AppColors.textoTerciario)))
                        : filtrados.isEmpty
                            ? const Center(
                                child: Text('Sin resultados',
                                    style:
                                        TextStyle(color: AppColors.textoTerciario)))
                            : ListView.builder(
                                itemCount: filtrados.length,
                                itemBuilder: (_, i) {
                                  final m = filtrados[i];
                                  final sel =
                                      temp.any((s) => s.id == m.id);
                                  return CheckboxListTile(
                                    value: sel,
                                    activeColor: color,
                                    checkColor: AppColors.textoPrimario,
                                    title: Text(m.nombreCompleto,
                                        style: const TextStyle(
                                            color: AppColors.textoPrimario,
                                            fontSize: 13)),
                                    subtitle: Text(m.redesTexto,
                                        style: const TextStyle(
                                            color: AppColors.textoTerciario,
                                            fontSize: 11)),
                                    onChanged: (v) => setS(() {
                                      if (v == true) {
                                        temp.add(m);
                                      } else {
                                        temp.removeWhere(
                                            (s) => s.id == m.id);
                                      }
                                    }),
                                  );
                                },
                              ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancelar',
                      style: TextStyle(color: AppColors.textoTerciario))),
              TextButton(
                  onPressed: () {
                    onConfirmar(temp);
                    Navigator.pop(ctx);
                  },
                  child: Text('Confirmar',
                      style: TextStyle(color: color))),
            ],
          );
        },
      ),
    );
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
            Text(
              widget.nivel == null ? 'Nuevo nivel' : 'Editar nivel',
              style: const TextStyle(
                  color: AppColors.textoPrimario,
                  fontSize: 18,
                  fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            _campo('NOMBRE DEL NIVEL (ej: Nivel 1)', _nombre),
            _campo('DESCRIPCIÓN', _descripcion),

            _botonSeleccion(
              titulo: 'PROFESORES',
              color: const Color(0xFF60A5FA),
              seleccionados: _profesores,
              icono: Icons.person,
              onTap: () => _seleccionar(
                titulo: 'Seleccionar profesores',
                color: const Color(0xFF60A5FA),
                seleccionados: _profesores,
                onConfirmar: (l) =>
                    setState(() => _profesores = l),
              ),
            ),
            const SizedBox(height: 12),
            _botonSeleccion(
              titulo: 'ALUMNOS',
              color: const Color(0xFFFBBF24),
              seleccionados: _alumnos,
              icono: Icons.school,
              onTap: () => _seleccionar(
                titulo: 'Seleccionar alumnos',
                color: const Color(0xFFFBBF24),
                seleccionados: _alumnos,
                onConfirmar: (l) =>
                    setState(() => _alumnos = l),
              ),
            ),
            const SizedBox(height: 24),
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
                    : Text(
                        widget.nivel == null
                            ? 'Guardar nivel'
                            : 'Actualizar',
                        style: const TextStyle(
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

  Widget _botonSeleccion({
    required String titulo,
    required Color color,
    required List<Miembro> seleccionados,
    required IconData icono,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(titulo,
                style: const TextStyle(
                    color: AppColors.textoTerciario,
                    fontSize: 11,
                    letterSpacing: 0.8)),
            TextButton.icon(
              onPressed: onTap,
              icon: Icon(Icons.add, size: 14, color: color),
              label: Text('Seleccionar',
                  style: TextStyle(color: color, fontSize: 12)),
            ),
          ],
        ),
        if (seleccionados.isEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.fondoPrincipal,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.fondoInput),
            ),
            child: const Center(
              child: Text('Ninguno seleccionado',
                  style: TextStyle(
                      color: AppColors.borde, fontSize: 12)),
            ),
          )
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: seleccionados
                .map((m) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: color.withValues(alpha: 0.3)),
                      ),
                      child: Text(m.nombreCompleto,
                          style: TextStyle(
                              color: color, fontSize: 12)),
                    ))
                .toList(),
          ),
      ],
    );
  }

  Widget _campo(String label, TextEditingController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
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
            controller: ctrl,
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
      ],
    );
  }

  Future<void> _guardar() async {
    if (_nombre.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El nombre del nivel es obligatorio'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() => _cargando = true);
    final nivel = NivelAcademia(
      nombre: _nombre.text.trim(),
      descripcion: _descripcion.text.trim(),
      profesoresIds: _profesores.map((m) => m.id!).toList(),
      profesoresNombres:
          _profesores.map((m) => m.nombreCompleto).toList(),
      alumnosIds: _alumnos.map((m) => m.id!).toList(),
      alumnosNombres:
          _alumnos.map((m) => m.nombreCompleto).toList(),
      fechaCreacion: DateTime.now(),
    );
    await widget.onGuardar(nivel);
    if (!mounted) return;
    setState(() => _cargando = false);
  }
}
