import 'package:flutter/material.dart';
import '../models/grupo_model.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import 'grupos/formulario_grupo_screen.dart';
import 'grupos/grupos_de_red_screen.dart';
import 'mapa_grupos_screen.dart';

export 'grupos/formulario_grupo_screen.dart';
export 'grupos/grupos_de_red_screen.dart';

class GruposScreen extends StatefulWidget {
  const GruposScreen({super.key});

  @override
  State<GruposScreen> createState() => _GruposScreenState();
}

class _GruposScreenState extends State<GruposScreen> {
  final _service = FirestoreService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondoPrincipal,
      appBar: AppBar(
        backgroundColor: AppColors.fondoPrincipal,
        title: const Text('Grupos pequeños'),
        actions: [
          IconButton(
            icon: const Icon(Icons.map_outlined),
            tooltip: 'Ver mapa',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const MapaGruposScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _abrirFormulario(context),
          ),
        ],
      ),
      body: StreamBuilder<List<Grupo>>(
        stream: _service.getGrupos(),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(
                    color: AppColors.acento));
          }
          final grupos = snapshot.data ?? [];
          if (grupos.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 64, height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.fondoTarjeta,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.borde),
                    ),
                    child: const Icon(
                        Icons.home_work_outlined,
                        color: AppColors.textoSecundario,
                        size: 28),
                  ),
                  const SizedBox(height: 16),
                  const Text('No hay grupos registrados',
                      style: TextStyle(
                          color: AppColors.textoSecundario,
                          fontSize: 15)),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () =>
                        _abrirFormulario(context),
                    child: const Text('Crear primer grupo',
                        style: TextStyle(
                            color: AppColors.textoPrimario)),
                  ),
                ],
              ),
            );
          }

          // Se agrupan los grupos pequeños por la red a la que pertenecen,
          // en vez de mostrarlos todos sueltos en una sola lista larga.
          // La clave '__sin_red__' es solo para datos antiguos que se
          // hayan quedado sin red asignada; los grupos nuevos siempre
          // deben tener una red (se exige al guardar en FormularioGrupo).
          final Map<String, List<Grupo>> porRed = {};
          final Map<String, String> nombresPorRed = {};
          for (final g in grupos) {
            final clave = g.redId ?? '__sin_red__';
            porRed.putIfAbsent(clave, () => []).add(g);
            nombresPorRed[clave] =
                (g.redNombre != null && g.redNombre!.isNotEmpty)
                    ? g.redNombre!
                    : 'Sin red asignada';
          }
          final claves = porRed.keys.toList()
            ..sort((a, b) =>
                nombresPorRed[a]!.compareTo(nombresPorRed[b]!));

          // Misma base de cálculo que en el Mapa y las Estadísticas
          // (todos los redId presentes, ordenados alfabéticamente),
          // para que cada red tenga el mismo color en toda la app.
          final idsRedesOrdenados = porRed.keys
              .where((k) => k != '__sin_red__')
              .toList()
            ..sort();

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: claves.length,
            itemBuilder: (_, i) {
              final clave = claves[i];
              return _tarjetaRed(
                redId: clave == '__sin_red__' ? null : clave,
                redNombre: nombresPorRed[clave]!,
                gruposDeRed: porRed[clave]!,
                idsRedesOrdenados: idsRedesOrdenados,
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.fondoTarjeta,
        onPressed: () => _abrirFormulario(context),
        child: const Icon(Icons.add,
            color: AppColors.textoPrimario),
      ),
    );
  }

  Widget _tarjetaRed({
    required String? redId,
    required String redNombre,
    required List<Grupo> gruposDeRed,
    required List<String> idsRedesOrdenados,
  }) {
    final activos =
        gruposDeRed.where((g) => g.estado == 'Activo').length;
    final color = colorParaRed(redId ?? '', idsRedesOrdenados);

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => GruposDeRedScreen(
            redId: redId,
            redNombre: redNombre,
          ),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppColors.fondoTarjeta,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borde),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color),
                ),
                child: Icon(Icons.hub_outlined,
                    color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(redNombre,
                        style: const TextStyle(
                            color: AppColors.textoPrimario,
                            fontSize: 15,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 3),
                    Text(
                        '${gruposDeRed.length} grupo'
                        '${gruposDeRed.length == 1 ? '' : 's'} '
                        'pequeño${gruposDeRed.length == 1 ? '' : 's'}'
                        ' · $activos activo'
                        '${activos == 1 ? '' : 's'}',
                        style: const TextStyle(
                            color: AppColors.textoSecundario,
                            fontSize: 12)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right,
                  color: AppColors.textoTerciario, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  void _abrirFormulario(BuildContext context, {Grupo? grupo}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.fondoSecundario,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FormularioGrupo(
        grupo: grupo,
        onGuardar: (g) async {
          if (grupo == null) {
            await _service.agregarGrupo(g);
          } else {
            await _service.actualizarGrupo(grupo.id!, g);
          }
          if (!context.mounted) return;
          Navigator.pop(context);
        },
      ),
    );
  }
}