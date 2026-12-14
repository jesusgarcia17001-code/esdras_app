import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/asistencia_model.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

class TarjetaAsistenciaMiembro extends StatefulWidget {
  final String miembroId;

  const TarjetaAsistenciaMiembro({super.key, required this.miembroId});

  @override
  State<TarjetaAsistenciaMiembro> createState() =>
      _TarjetaAsistenciaMiembroState();
}

class _TarjetaAsistenciaMiembroState extends State<TarjetaAsistenciaMiembro> {
  final _firestoreService = FirestoreService();
  bool _mostrarHistorialCompleto = false;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<ResumenAsistenciaMiembro>(
      stream: _firestoreService.getResumenAsistenciaMiembro(widget.miembroId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            height: 120,
            decoration: BoxDecoration(
              color: AppColors.fondoTarjeta,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borde),
            ),
            child: const Center(
              child: CircularProgressIndicator(color: AppColors.acento),
            ),
          );
        }

        final resumen = snapshot.data;
        if (resumen == null || resumen.totalReuniones == 0) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.fondoTarjeta,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borde),
            ),
            child: Column(
              children: [
                Icon(Icons.calendar_today_outlined,
                    size: 36, color: AppColors.textoTerciario),
                const SizedBox(height: 8),
                const Text(
                  'Sin registros de asistencia aún',
                  style: TextStyle(
                    color: AppColors.textoPrimario,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Los registros de las células y cultos aparecerán aquí automáticamente.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textoSecundario,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          );
        }

        return Container(
          decoration: BoxDecoration(
            color: AppColors.fondoTarjeta,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borde),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Encabezado: Semáforo y Métricas Generales
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _badgeSemaforo(resumen),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${resumen.porcentajeGeneral.round()}%',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: _colorPorcentaje(resumen.porcentajeGeneral),
                        ),
                      ),
                      Text(
                        '${resumen.presentes} de ${resumen.totalReuniones} asistencias',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textoSecundario,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Alerta Preventiva de Deserción
              if (resumen.esEnRiesgo) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded,
                          color: AppColors.error, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          resumen.ausenciasConsecutivasRecientes >= 3
                              ? 'Atención pastoral: ${resumen.ausenciasConsecutivasRecientes} semanas ausente de forma consecutiva. Requiere visita o contacto.'
                              : 'Atención pastoral: Nivel de asistencia crítico (${resumen.porcentajeGeneral.round()}%). Se sugiere acompañamiento.',
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Desglose Célula vs. Culto
              Row(
                children: [
                  Expanded(
                    child: _tarjetaDesglose(
                      titulo: 'Sinaí en Casa',
                      icono: '🏠',
                      porcentaje: resumen.porcentajeSinai,
                      presentes: resumen.presentesSinai,
                      total: resumen.totalSinai,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _tarjetaDesglose(
                      titulo: 'Culto Dominical',
                      icono: '⛪',
                      porcentaje: resumen.porcentajeCulto,
                      presentes: resumen.presentesCulto,
                      total: resumen.totalCulto,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Gráfica Mensual (fl_chart)
              if (resumen.puntosGrafica.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'CONSTANCIA MENSUAL (% ASISTENCIA)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textoSecundario,
                        letterSpacing: 1.1,
                      ),
                    ),
                    Text(
                      'Últimos ${resumen.puntosGrafica.length} meses',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textoTerciario,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 140,
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: 100,
                      minY: 0,
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            final punto = resumen.puntosGrafica[groupIndex];
                            return BarTooltipItem(
                              '${punto.mesEtiqueta} ${punto.ano}\n${punto.porcentaje.round()}% (${punto.presentes}/${punto.totalReuniones})',
                              const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            );
                          },
                        ),
                      ),
                      titlesData: FlTitlesData(
                        show: true,
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            interval: 50,
                            getTitlesWidget: (val, meta) {
                              if (val == 0 || val == 50 || val == 100) {
                                return Text(
                                  '${val.toInt()}%',
                                  style: const TextStyle(
                                    color: AppColors.textoTerciario,
                                    fontSize: 9,
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            },
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (val, meta) {
                              final idx = val.toInt();
                              if (idx >= 0 &&
                                  idx < resumen.puntosGrafica.length) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    resumen.puntosGrafica[idx].mesEtiqueta,
                                    style: const TextStyle(
                                      color: AppColors.textoSecundario,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            },
                          ),
                        ),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: 50,
                        getDrawingHorizontalLine: (value) => FlLine(
                          color: AppColors.borde.withValues(alpha: 0.7),
                          strokeWidth: 1,
                          dashArray: [4, 4],
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      barGroups: resumen.puntosGrafica.asMap().entries.map((e) {
                        final i = e.key;
                        final p = e.value;
                        return BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: p.porcentaje,
                              color: _colorPorcentaje(p.porcentaje),
                              width: 16,
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(6)),
                              backDrawRodData: BackgroundBarChartRodData(
                                show: true,
                                toY: 100,
                                color: AppColors.fondoInput,
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Historial Reciente de Asistencias
              InkWell(
                onTap: () => setState(() =>
                    _mostrarHistorialCompleto = !_mostrarHistorialCompleto),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      const Text(
                        'HISTORIAL DE REUNIONES RECIENTES',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textoSecundario,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        _mostrarHistorialCompleto
                            ? Icons.expand_less
                            : Icons.expand_more,
                        color: AppColors.acento,
                        size: 20,
                      ),
                      Text(
                        _mostrarHistorialCompleto ? 'Ocultar' : 'Ver detalle',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.acento,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (_mostrarHistorialCompleto) ...[
                const SizedBox(height: 8),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: resumen.ultimosRegistros.length,
                  separatorBuilder: (_, _) => const Divider(
                    height: 1,
                    color: AppColors.borde,
                  ),
                  itemBuilder: (context, i) {
                    final reg = resumen.ultimosRegistros[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Text(
                            TipoReunion.icono(reg.tipoReunion),
                            style: const TextStyle(fontSize: 18),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  TipoReunion.nombre(reg.tipoReunion),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textoPrimario,
                                  ),
                                ),
                                Text(
                                  () {
                                    try {
                                      return DateFormat('EEEE dd MMMM, yyyy', 'es')
                                          .format(reg.fecha);
                                    } catch (_) {
                                      return DateFormat('dd/MM/yyyy').format(reg.fecha);
                                    }
                                  }(),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textoSecundario,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _badgeEstadoAsistencia(reg.estado),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _tarjetaDesglose({
    required String titulo,
    required String icono,
    required double porcentaje,
    required int presentes,
    required int total,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.fondoInput,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(icono, style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  titulo,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textoSecundario,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            total > 0 ? '${porcentaje.round()}%' : 'N/A',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: total > 0
                  ? _colorPorcentaje(porcentaje)
                  : AppColors.textoTerciario,
            ),
          ),
          Text(
            total > 0 ? '$presentes de $total' : 'Sin eventos',
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textoTerciario,
            ),
          ),
        ],
      ),
    );
  }

  Widget _badgeSemaforo(ResumenAsistenciaMiembro resumen) {
    Color color;
    String texto;
    IconData icono;

    if (resumen.esEnRiesgo) {
      color = AppColors.error;
      texto = 'En Riesgo';
      icono = Icons.error_outline_rounded;
    } else if (resumen.esFiel) {
      color = AppColors.exito;
      texto = 'Fiel / Constante';
      icono = Icons.check_circle_outline_rounded;
    } else {
      color = AppColors.advertencia;
      texto = 'Irregular';
      icono = Icons.help_outline_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            texto,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _badgeEstadoAsistencia(String estado) {
    Color color;
    String texto;

    switch (estado) {
      case EstadoAsistencia.presente:
        color = AppColors.exito;
        texto = '✓ Presente';
        break;
      case EstadoAsistencia.justificado:
        color = AppColors.advertencia;
        texto = 'Justificado';
        break;
      default:
        color = AppColors.error;
        texto = '✗ Ausente';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Color _colorPorcentaje(double pct) {
    if (pct >= 75.0) return AppColors.exito;
    if (pct >= 40.0) return AppColors.advertencia;
    return AppColors.error;
  }
}
