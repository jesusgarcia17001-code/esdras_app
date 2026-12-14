import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/grupo_model.dart';
import '../models/asistencia_model.dart';
import '../models/miembro_model.dart';
import 'miembros/perfil_miembro_screen.dart';

import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

class ReportesScreen extends StatefulWidget {
  const ReportesScreen({super.key});

  @override
  State<ReportesScreen> createState() => _ReportesScreenState();
}

class _ReportesScreenState extends State<ReportesScreen> {
  final _service = FirestoreService();
  int _diasPeriodo = 30; // 30 días, 0 = este mes, 90 = 90 días


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondoPrincipal,
      appBar: AppBar(
        backgroundColor: AppColors.fondoPrincipal,
        title: const Text('Reportes'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _tituloSeccion('RESUMEN GENERAL'),
            const SizedBox(height: 12),
            _resumenGeneral(),
            const SizedBox(height: 28),
            _tituloSeccion('CRUCE PASTORAL: SINAÍ EN CASA VS. CULTO DOMINICAL'),
            const SizedBox(height: 12),
            _seccionCruceAsistencia(),
            const SizedBox(height: 28),
            _tituloSeccion('MIEMBROS POR RED'),
            const SizedBox(height: 12),
            _graficaMiembrosPorRed(),
            const SizedBox(height: 28),
            _tituloSeccion('GRUPOS POR RED'),
            const SizedBox(height: 12),
            _graficaGruposPorRed(),
            const SizedBox(height: 28),
            _tituloSeccion('GRUPOS POR ESTADO'),
            const SizedBox(height: 12),
            _graficaGruposPorEstado(),
            const SizedBox(height: 28),
            _tituloSeccion('ACADEMIA'),
            const SizedBox(height: 12),
            _resumenAcademia(),
            const SizedBox(height: 32),
          ],
        ),
      ),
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

  Widget _resumenGeneral() {
    return StreamBuilder(
      stream: _service.contarMiembros(),
      builder: (context, snapMiembros) {
        return StreamBuilder(
          stream: _service.contarGrupos(),
          builder: (context, snapGrupos) {
            return StreamBuilder(
              stream: _service.contarLideres(),
              builder: (context, snapLideres) {
                return StreamBuilder(
                  stream: _service.getRedes(),
                  builder: (context, snapRedes) {
                    return GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics:
                          const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 1.3,
                      children: [
                        _cardReporte('Total miembros',
                            '${snapMiembros.data ?? 0}',
                            Icons.people),
                        _cardReporte('Grupos activos',
                            '${snapGrupos.data ?? 0}',
                            Icons.home_work),
                        _cardReporte('Líderes',
                            '${snapLideres.data ?? 0}',
                            Icons.star),
                        _cardReporte('Redes',
                            '${snapRedes.data?.length ?? 0}',
                            Icons.hub),
                      ],
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _cardReporte(
      String titulo, String valor, IconData icono) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.fondoTarjeta,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borde),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28, height: 28,
            decoration: BoxDecoration(
              color: AppColors.acentoSuave,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AppColors.borde),
            ),
            child: Icon(icono,
                color: AppColors.textoPrimario, size: 14),
          ),
          const SizedBox(height: 8),
          Text(valor,
              style: const TextStyle(
                  color: AppColors.textoPrimario,
                  fontSize: 22,
                  fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          Text(titulo,
              style: const TextStyle(
                  color: AppColors.textoSecundario,
                  fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  Widget _graficaMiembrosPorRed() {
    return StreamBuilder(
      stream: _service.getRedes(),
      builder: (context, snapRedes) {
        if (!snapRedes.hasData) {
          return _sinDatos('Cargando...');
        }
        final todasLasRedes = snapRedes.data!;
        if (todasLasRedes.isEmpty) {
          return _sinDatos('Aún no has creado redes');
        }
        return StreamBuilder(
          stream: _service.getMiembros(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return _sinDatos('Cargando...');
            }
            final miembros = snapshot.data!;
            final Map<String, int> redes = {
              for (final r in todasLasRedes) r.nombre: 0,
            };
            for (final m in miembros) {
              for (final nombreRed in m.redesNombres) {
                if (redes.containsKey(nombreRed)) {
                  redes[nombreRed] = redes[nombreRed]! + 1;
                }
              }
            }
            final total =
                redes.values.fold(0, (a, b) => a + b);
            if (total == 0) {
              return _sinDatos(
                  'Ningún miembro tiene una red asignada aún');
            }

            final colores = [
              AppColors.acento,
              AppColors.exito,
              AppColors.advertencia,
              AppColors.error,
              AppColors.textoSecundario,
              AppColors.bordeActivo,
            ];

            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.fondoTarjeta,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borde),
              ),
              child: Column(
                children: [
                  if (miembros.any((m) => m.redesNombres.length > 1))
                    Padding(
                      padding:
                          const EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Un miembro puede pertenecer a varias redes, '
                        'por eso la suma puede superar el total de miembros',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: AppColors.textoTerciario,
                            fontSize: 10),
                      ),
                    ),
                  SizedBox(
                    height: 180,
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 45,
                        sections: redes.entries
                            .toList()
                            .asMap()
                            .entries
                            .where((e) => e.value.value > 0)
                            .map((e) {
                          final color = colores[
                              e.key % colores.length];
                          final pct =
                              e.value.value / total * 100;
                          return PieChartSectionData(
                            color: color,
                            value: e.value.value.toDouble(),
                            title: '${pct.round()}%',
                            radius: 50,
                            titleStyle: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: redes.entries
                        .toList()
                        .asMap()
                        .entries
                        .where((e) => e.value.value > 0)
                        .map((e) {
                      final color =
                          colores[e.key % colores.length];
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                              width: 10, height: 10,
                              decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle)),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                                '${e.value.key}: ${e.value.value}',
                                overflow:
                                    TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: AppColors
                                        .textoSecundario,
                                    fontSize: 11)),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _graficaGruposPorRed() {
    return StreamBuilder(
      stream: _service.getGrupos(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return _sinDatos('Cargando...');
        }
        final grupos = (snapshot.data as List<Grupo>);

        // Solo redes que tienen al menos una célula asignada
        // (las mismas que se seleccionan al crear un grupo en el mapa).
        final Map<String, String> nombresRed = {};
        final Map<String, int> conteoRed = {};
        for (final g in grupos) {
          if (g.redId != null && g.redId!.isNotEmpty) {
            nombresRed[g.redId!] = g.redNombre ?? g.redId!;
            conteoRed[g.redId!] = (conteoRed[g.redId!] ?? 0) + 1;
          }
        }

        if (conteoRed.isEmpty) {
          return _sinDatos(
              'Ningún grupo tiene una red asignada aún');
        }

        final entradas = conteoRed.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final maximo = entradas.first.value;

        final colores = [
          AppColors.acento,
          AppColors.exito,
          AppColors.advertencia,
          AppColors.error,
          AppColors.textoSecundario,
          AppColors.bordeActivo,
        ];

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.fondoTarjeta,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borde),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: entradas.asMap().entries.map((e) {
              final color = colores[e.key % colores.length];
              final nombre = nombresRed[e.value.key] ?? e.value.key;
              final cantidad = e.value.value;
              final proporcion = maximo == 0
                  ? 0.0
                  : cantidad / maximo;
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(nombre,
                              style: const TextStyle(
                                  color:
                                      AppColors.textoPrimario,
                                  fontSize: 13),
                              maxLines: 1,
                              overflow:
                                  TextOverflow.ellipsis),
                        ),
                        Text('$cantidad',
                            style: TextStyle(
                                color: color,
                                fontSize: 13,
                                fontWeight:
                                    FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: proporcion.clamp(0.05, 1.0),
                        minHeight: 8,
                        backgroundColor: AppColors.fondoInput,
                        valueColor:
                            AlwaysStoppedAnimation(color),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _graficaGruposPorEstado() {
    return StreamBuilder(
      stream: _service.getGrupos(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return _sinDatos('Cargando...');
        }
        final grupos = snapshot.data!;
        final estados = {
          'Activo': 0, 'En formación': 0, 'Inactivo': 0,
        };
        for (final g in grupos) {
          if (estados.containsKey(g.estado)) {
            estados[g.estado] = estados[g.estado]! + 1;
          }
        }
        if (grupos.isEmpty) {
          return _sinDatos('Sin grupos registrados aún');
        }

        final colores = {
          'Activo': AppColors.exito,
          'En formación': AppColors.advertencia,
          'Inactivo': AppColors.error,
        };

        final maxVal = estados.values
            .fold(0, (a, b) => a > b ? a : b)
            .toDouble();

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.fondoTarjeta,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borde),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 160,
                child: BarChart(
                  BarChartData(
                    alignment:
                        BarChartAlignment.spaceAround,
                    maxY: maxVal + 1,
                    barTouchData:
                        BarTouchData(enabled: false),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                              showTitles: false)),
                      topTitles: AxisTitles(
                          sideTitles: SideTitles(
                              showTitles: false)),
                      rightTitles: AxisTitles(
                          sideTitles: SideTitles(
                              showTitles: false)),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (val, _) {
                            final labels = [
                              'Activo', 'En form.',
                              'Inactivo'
                            ];
                            return Padding(
                              padding:
                                  const EdgeInsets.only(
                                      top: 6),
                              child: Text(
                                  labels[val.toInt()],
                                  style: const TextStyle(
                                      color: AppColors
                                          .textoSecundario,
                                      fontSize: 10)),
                            );
                          },
                        ),
                      ),
                    ),
                    gridData: FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    barGroups: estados.entries
                        .toList()
                        .asMap()
                        .entries
                        .map((e) => BarChartGroupData(
                              x: e.key,
                              barRods: [
                                BarChartRodData(
                                  toY: e.value.value
                                      .toDouble(),
                                  color: colores[
                                      e.value.key],
                                  width: 40,
                                  borderRadius:
                                      BorderRadius
                                          .circular(6),
                                ),
                              ],
                            ))
                        .toList(),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment:
                    MainAxisAlignment.spaceAround,
                children: estados.entries.map((e) {
                  final color = colores[e.key]!;
                  return Column(
                    children: [
                      Text('${e.value}',
                          style: TextStyle(
                              color: color,
                              fontSize: 22,
                              fontWeight: FontWeight.bold)),
                      Text(e.key,
                          style: const TextStyle(
                              color:
                                  AppColors.textoSecundario,
                              fontSize: 11)),
                    ],
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _resumenAcademia() {
    return StreamBuilder(
      stream: _service.getNiveles(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return _sinDatos('Cargando...');
        }
        final niveles = snapshot.data!;
        final totalAlumnos = niveles.fold(
            0, (a, n) => a + n.alumnosIds.length);
        final totalProfesores = niveles.fold(
            0, (a, n) => a + n.profesoresIds.length);

        return Column(
          children: [
            Row(
              children: [
                Expanded(child: _cardReporte(
                    'Niveles', '${niveles.length}',
                    Icons.layers)),
                const SizedBox(width: 8),
                Expanded(child: _cardReporte(
                    'Alumnos', '$totalAlumnos',
                    Icons.school)),
                const SizedBox(width: 8),
                Expanded(child: _cardReporte(
                    'Profesores', '$totalProfesores',
                    Icons.person)),
              ],
            ),
            if (niveles.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.fondoTarjeta,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borde),
                ),
                child: Column(
                  children: niveles.map((n) {
                    return Padding(
                      padding:
                          const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Container(
                            width: 32, height: 32,
                            decoration: BoxDecoration(
                              color: AppColors.acentoSuave,
                              borderRadius:
                                  BorderRadius.circular(8),
                              border: Border.all(
                                  color: AppColors.borde),
                            ),
                            child: const Icon(Icons.school,
                                color: AppColors.textoPrimario,
                                size: 16),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(n.nombre,
                                style: const TextStyle(
                                    color: AppColors
                                        .textoPrimario,
                                    fontSize: 13)),
                          ),
                          Text(
                              '${n.alumnosIds.length} alumnos',
                              style: const TextStyle(
                                  color: AppColors
                                      .textoSecundario,
                                  fontSize: 12)),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _sinDatos(String texto) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.fondoTarjeta,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borde),
      ),
      child: Center(
        child: Text(texto,
            style: const TextStyle(
                color: AppColors.textoTerciario,
                fontSize: 13)),
      ),
    );
  }

  Widget _seccionCruceAsistencia() {
    final now = DateTime.now();
    final DateTime desde;
    if (_diasPeriodo == 0) {
      desde = DateTime(now.year, now.month, 1);
    } else {
      desde = now.subtract(Duration(days: _diasPeriodo));
    }
    final hasta = now;

    return StreamBuilder<List<Miembro>>(
      stream: _service.getMiembros(),
      builder: (context, snapMiembros) {
        return StreamBuilder<List<ReporteReunion>>(
          stream: _service.getReportesReuniones(),
          builder: (context, snapReportes) {
            if (!snapMiembros.hasData || !snapReportes.hasData) {
              return _sinDatos('Calculando analítica cruzada...');
            }

            final analitica = AnaliticaCruceAsistencia.calcular(
              miembros: snapMiembros.data!,
              reportes: snapReportes.data!,
              desde: desde,
              hasta: hasta,
            );

            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.fondoTarjeta,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borde),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Selector de Período
                  Row(
                    children: [
                      const Text(
                        'PERÍODO:',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textoTerciario,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _chipPeriodo('30 Días', 30),
                      const SizedBox(width: 6),
                      _chipPeriodo('Este Mes', 0),
                      const SizedBox(width: 6),
                      _chipPeriodo('90 Días', 90),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Tarjeta KPI Principal de Correlación
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.acento.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.acento.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Fidelidad Cruzada (Célula ➔ Culto)',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textoPrimario,
                              ),
                            ),
                            Text(
                              '${analitica.porcentajeSinaiQueVaACulto.round()}%',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppColors.acento,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: analitica.porcentajeSinaiQueVaACulto / 100.0,
                            minHeight: 6,
                            backgroundColor: AppColors.borde,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              analitica.porcentajeSinaiQueVaACulto >= 75.0
                                  ? AppColors.exito
                                  : analitica.porcentajeSinaiQueVaACulto >= 40.0
                                      ? AppColors.advertencia
                                      : AppColors.error,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${analitica.fielesEnAmbos.length} de ${analitica.fielesEnAmbos.length + analitica.soloEnSinai.length} creyentes que van a célula también asisten al culto dominical.',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textoSecundario,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Cuadrantes Pastorales (2 x 2)
                  const Text(
                    'SEGMENTACIÓN NOMINAL DE CREYENTES',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textoTerciario,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 10),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1.25,
                    children: [
                      _cardCuadrante(
                        titulo: 'Fieles en Ambos',
                        subtitulo: 'Célula y Culto',
                        conteo: analitica.fielesEnAmbos.length,
                        icono: Icons.verified_rounded,
                        color: AppColors.exito,
                        onTap: () => _mostrarListaNominalModal(
                          titulo: 'Creyentes Fieles en Célula y Culto',
                          personas: analitica.fielesEnAmbos,
                          color: AppColors.exito,
                        ),
                      ),
                      _cardCuadrante(
                        titulo: 'Solo en Célula',
                        subtitulo: 'Ausentes de Culto ⚠️',
                        conteo: analitica.soloEnSinai.length,
                        icono: Icons.home_work_rounded,
                        color: AppColors.advertencia,
                        onTap: () => _mostrarListaNominalModal(
                          titulo: 'En Célula pero ausentes del Culto',
                          personas: analitica.soloEnSinai,
                          color: AppColors.advertencia,
                        ),
                      ),
                      _cardCuadrante(
                        titulo: 'Solo en Culto',
                        subtitulo: 'Sin Célula activa ℹ️',
                        conteo: analitica.soloEnCulto.length,
                        icono: Icons.church_rounded,
                        color: AppColors.info,
                        onTap: () => _mostrarListaNominalModal(
                          titulo: 'En Culto sin Célula activa',
                          personas: analitica.soloEnCulto,
                          color: AppColors.info,
                        ),
                      ),
                      _cardCuadrante(
                        titulo: 'Inactivos',
                        subtitulo: 'Sin registro en período',
                        conteo: analitica.ausentesEnAmbos.length,
                        icono: Icons.person_off_rounded,
                        color: AppColors.textoTerciario,
                        onTap: () => _mostrarListaNominalModal(
                          titulo: 'Creyentes Inactivos en el período',
                          personas: analitica.ausentesEnAmbos,
                          color: AppColors.textoTerciario,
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

  Widget _chipPeriodo(String label, int dias) {
    final seleccionado = _diasPeriodo == dias;
    return GestureDetector(
      onTap: () => setState(() => _diasPeriodo = dias),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: seleccionado ? AppColors.acento : AppColors.fondoInput,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: seleccionado ? Colors.white : AppColors.textoSecundario,
          ),
        ),
      ),
    );
  }

  Widget _cardCuadrante({
    required String titulo,
    required String subtitulo,
    required int conteo,
    required IconData icono,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icono, color: color, size: 20),
                Text(
                  '$conteo',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textoPrimario,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitulo,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textoSecundario,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _mostrarListaNominalModal({
    required String titulo,
    required List<PersonaCruceAsistencia> personas,
    required Color color,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.fondoTarjeta,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.75,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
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
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: color.withValues(alpha: 0.2),
                      child: Text('${personas.length}',
                          style: TextStyle(
                              color: color,
                              fontSize: 11,
                              fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        titulo,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textoPrimario,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Toca a cualquier persona para abrir su expediente y ver su gráfica.',
                  style: TextStyle(fontSize: 12, color: AppColors.textoSecundario),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: personas.isEmpty
                      ? const Center(
                          child: Text(
                            'No hay personas en este cuadrante',
                            style: TextStyle(
                              color: AppColors.textoTerciario,
                              fontSize: 13,
                            ),
                          ),
                        )
                      : ListView.separated(
                          itemCount: personas.length,
                          separatorBuilder: (_, _) => const Divider(
                            height: 1,
                            color: AppColors.borde,
                          ),
                          itemBuilder: (context, i) {
                            final p = personas[i];
                            final m = p.miembro;

                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor: AppColors.fondoInput,
                                child: Text(
                                  m.nombreCompleto.isNotEmpty
                                      ? m.nombreCompleto[0].toUpperCase()
                                      : '?',
                                  style: const TextStyle(
                                    color: AppColors.textoPrimario,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              title: Text(
                                m.nombreCompleto,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textoPrimario,
                                ),
                              ),
                              subtitle: Text(
                                '🏠 ${p.asistenciasSinai} Células • ⛪ ${p.asistenciasCulto} Cultos',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textoSecundario,
                                ),
                              ),
                              trailing: const Icon(
                                Icons.chevron_right,
                                color: AppColors.textoTerciario,
                                size: 18,
                              ),
                              onTap: () {
                                Navigator.pop(ctx);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        PerfilMiembroScreen(miembro: m),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

}
