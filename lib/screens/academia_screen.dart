import 'package:flutter/material.dart';
import '../models/academia_model.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import 'academia/detalle_nivel_screen.dart';
import 'academia/formulario_nivel_screen.dart';

export 'academia/detalle_nivel_screen.dart';
export 'academia/formulario_nivel_screen.dart';
export 'academia/formulario_sesion_screen.dart';
export 'academia/formulario_evaluacion_screen.dart';
export 'academia/calificar_evaluacion_screen.dart';

class AcademiaScreen extends StatefulWidget {
  const AcademiaScreen({super.key});

  @override
  State<AcademiaScreen> createState() => _AcademiaScreenState();
}

class _AcademiaScreenState extends State<AcademiaScreen> {
  final _service = FirestoreService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondoPrincipal,
      appBar: AppBar(
        backgroundColor: AppColors.fondoPrincipal,
        title: const Text('Academia de Líderes',
            style: TextStyle(
                color: AppColors.textoPrimario, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: AppColors.textoPrimario),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Color(0xFFFBBF24)),
            onPressed: () => _abrirFormularioNivel(context),
          ),
        ],
      ),
      body: StreamBuilder<List<NivelAcademia>>(
        stream: _service.getNiveles(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(
                    color: Color(0xFFFBBF24)));
          }
          final niveles = snapshot.data ?? [];
          if (niveles.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.school_outlined,
                      color: AppColors.borde, size: 64),
                  const SizedBox(height: 16),
                  const Text('No hay niveles creados',
                      style: TextStyle(
                          color: AppColors.textoTerciario, fontSize: 15)),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFBBF24),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.auto_awesome, color: Colors.black, size: 18),
                    label: const Text('Inicializar Niveles I al IV',
                        style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                    onPressed: () async {
                      await _service.inicializarNivelesCanonicos();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('✓ Niveles I al IV inicializados correctamente'),
                            backgroundColor: Color(0xFF10B981),
                          ),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => _abrirFormularioNivel(context),
                    child: const Text('Crear nivel personalizado',
                        style: TextStyle(color: AppColors.textoTerciario)),
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: niveles.length,
            itemBuilder: (_, i) => _tarjetaNivel(niveles[i]),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFFFBBF24),
        onPressed: () => _abrirFormularioNivel(context),
        child: const Icon(Icons.add, color: AppColors.textoPrimario),
      ),
    );
  }

  Widget _tarjetaNivel(NivelAcademia nivel) {
    return GestureDetector(
      onTap: () => _verDetalle(nivel),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppColors.fondoTarjeta,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBBF24).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.school,
                        color: Color(0xFFFBBF24), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(nivel.nombre,
                            style: const TextStyle(
                                color: AppColors.textoPrimario,
                                fontSize: 15,
                                fontWeight: FontWeight.w600)),
                        if (nivel.descripcion.isNotEmpty)
                          Text(nivel.descripcion,
                              style: const TextStyle(
                                  color: AppColors.textoTerciario,
                                  fontSize: 12),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right,
                      color: AppColors.borde),
                ],
              ),
            ),
            Container(
                height: 0.5,
                color: AppColors.fondoInput,
                margin:
                    const EdgeInsets.symmetric(horizontal: 14)),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  _miniChip(
                      Icons.person_outline,
                      '${nivel.profesoresNombres.length} Prof.',
                      const Color(0xFF60A5FA)),
                  const SizedBox(width: 8),
                  _miniChip(
                      Icons.people_outline,
                      '${nivel.alumnosNombres.length} Alumnos',
                      const Color(0xFFFBBF24)),
                  const SizedBox(width: 8),
                  _miniChip(
                      Icons.verified_outlined,
                      '≥ ${nivel.notaMinimaAprobatoria.toStringAsFixed(0)} pts',
                      const Color(0xFF10B981)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniChip(IconData icono, String texto, Color color) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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

  void _verDetalle(NivelAcademia nivel) {
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => DetalleNivelScreen(nivel: nivel)),
    );
  }

  void _abrirFormularioNivel(BuildContext context,
      {NivelAcademia? nivel}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.fondoTarjeta,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FormularioNivel(
        nivel: nivel,
        onGuardar: (n) async {
          if (nivel == null) {
            await _service.agregarNivel(n);
          } else {
            await _service.actualizarNivel(nivel.id!, n);
          }
          if (!context.mounted) return;
          Navigator.pop(context);
        },
      ),
    );
  }
}