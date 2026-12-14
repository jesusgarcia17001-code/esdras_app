import 'package:flutter/material.dart';
import '../../models/grupo_model.dart';
import '../../theme/app_theme.dart';
import '../../theme/red_colors.dart';

/// Panel modal de estadísticas de células y grupos pequeños por Red.
class PanelEstadisticasMapa extends StatelessWidget {
  final List<Grupo> grupos;
  const PanelEstadisticasMapa({super.key, required this.grupos});

  @override
  Widget build(BuildContext context) {
    // Conteo por Red (id -> {nombre, cantidad})
    final Map<String, String> nombresRed = {};
    final Map<String, int> conteoRed = {};

    var activas = 0;
    var inactivas = 0;

    for (final g in grupos) {
      if (g.estado.toLowerCase() == 'activo') {
        activas++;
      } else {
        inactivas++;
      }

      if (g.redId != null && g.redId!.isNotEmpty) {
        nombresRed[g.redId!] = g.redNombre ?? g.redId!;
        conteoRed[g.redId!] = (conteoRed[g.redId!] ?? 0) + 1;
      }
    }

    final entradasRed = conteoRed.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final maxRed =
        entradasRed.isEmpty ? 1 : entradasRed.first.value;

    final idsRedesOrdenados = nombresRed.keys.toList()..sort();

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.fondoTarjeta,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.borde,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Text(
                'Estadísticas por red',
                style: TextStyle(
                  color: AppColors.textoPrimario,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _tarjetaResumen(
                        'Total células', '${grupos.length}',
                        AppColors.info),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _tarjetaResumen(
                        'Activas', '$activas', AppColors.exito),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _tarjetaResumen(
                        'Inactivas', '$inactivas', AppColors.error),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'CÉLULAS POR RED',
                style: TextStyle(
                  color: AppColors.textoTerciario,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              if (entradasRed.isNotEmpty)
                const Text(
                  'Toca una red para ver sus células y miembros',
                  style: TextStyle(
                      color: AppColors.textoTerciario, fontSize: 11),
                ),
              const SizedBox(height: 10),
              if (entradasRed.isEmpty)
                const Text('Sin redes asignadas a células aún',
                    style: TextStyle(
                        color: AppColors.textoSecundario, fontSize: 13))
              else
                ...entradasRed.map((e) => _filaBarra(
                      nombre: nombresRed[e.key] ?? e.key,
                      cantidad: e.value,
                      maximo: maxRed,
                      color: colorParaRed(e.key, idsRedesOrdenados),
                      onTap: () {
                        final celulasDeRed = grupos
                            .where((g) => g.redId == e.key)
                            .toList();
                        showModalBottomSheet(
                          context: context,
                          backgroundColor: Colors.transparent,
                          isScrollControlled: true,
                          builder: (_) => DetalleRedSheet(
                            nombreRed: nombresRed[e.key] ?? e.key,
                            color: colorParaRed(e.key, idsRedesOrdenados),
                            celulas: celulasDeRed,
                          ),
                        );
                      },
                    )),
            ],
          ),
        );
      },
    );
  }

  Widget _tarjetaResumen(String etiqueta, String valor, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Text(valor,
              style: TextStyle(
                  color: color, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(etiqueta,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: AppColors.textoSecundario, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _filaBarra({
    required String nombre,
    required int cantidad,
    required int maximo,
    required Color color,
    VoidCallback? onTap,
  }) {
    final proporcion = maximo == 0 ? 0.0 : cantidad / maximo;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(nombre,
                        style: const TextStyle(
                            color: AppColors.textoPrimario, fontSize: 13)),
                  ),
                  Text('$cantidad',
                      style: TextStyle(
                          color: color,
                          fontSize: 13,
                          fontWeight: FontWeight.bold)),
                  if (onTap != null) ...[
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right,
                        size: 16, color: AppColors.textoTerciario),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: proporcion.clamp(0.05, 1.0),
                  minHeight: 6,
                  backgroundColor: AppColors.fondoInput,
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Detalle de una Red: lista sus células con sus miembros.
class DetalleRedSheet extends StatelessWidget {
  final String nombreRed;
  final Color color;
  final List<Grupo> celulas;

  const DetalleRedSheet({
    super.key,
    required this.nombreRed,
    required this.color,
    required this.celulas,
  });

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.fondoTarjeta,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.borde,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                        color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      nombreRed,
                      style: const TextStyle(
                        color: AppColors.textoPrimario,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                '${celulas.length} ${celulas.length == 1 ? 'célula' : 'células'}',
                style: const TextStyle(
                    color: AppColors.textoSecundario, fontSize: 12),
              ),
              const SizedBox(height: 16),
              if (celulas.isEmpty)
                const Text('Esta red no tiene células asignadas',
                    style: TextStyle(
                        color: AppColors.textoSecundario, fontSize: 13))
              else
                ...celulas.map((c) => Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.fondoInput,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.borde),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  c.nombre,
                                  style: const TextStyle(
                                    color: AppColors.textoPrimario,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: (c.estado.toLowerCase() ==
                                          'activo'
                                      ? AppColors.exito
                                      : AppColors.error)
                                      .withValues(alpha: 0.12),
                                  borderRadius:
                                      BorderRadius.circular(20),
                                ),
                                child: Text(
                                  c.estado,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: c.estado.toLowerCase() ==
                                            'activo'
                                        ? AppColors.exito
                                        : AppColors.error,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${c.direccion} · ${c.hora}',
                            style: const TextStyle(
                                color: AppColors.textoSecundario,
                                fontSize: 12),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'MIEMBROS (${c.miembrosNombres.length})',
                            style: const TextStyle(
                              color: AppColors.textoTerciario,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          if (c.miembrosNombres.isEmpty)
                            const Text('Sin miembros registrados',
                                style: TextStyle(
                                    color: AppColors.textoSecundario,
                                    fontSize: 12))
                          else
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: c.miembrosNombres
                                  .map((n) => Container(
                                        padding:
                                            const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 5),
                                        decoration: BoxDecoration(
                                          color:
                                              AppColors.fondoTarjeta,
                                          borderRadius:
                                              BorderRadius.circular(
                                                  20),
                                          border: Border.all(
                                              color: AppColors.borde),
                                        ),
                                        child: Text(n,
                                            style: const TextStyle(
                                                color: AppColors
                                                    .textoPrimario,
                                                fontSize: 11)),
                                      ))
                                  .toList(),
                            ),
                        ],
                      ),
                    )),
            ],
          ),
        );
      },
    );
  }
}
