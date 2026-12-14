import 'miembro_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TipoReunion {
  static const String sinaiEnCasa = 'sinai_en_casa';
  static const String servicioDominical = 'servicio_dominical';
  static const String sinaiKids = 'sinai_kids';
  static const String discipuladoMartes = 'discipulado_martes';
  static const String academiaLideres = 'academia_lideres';
  static const String redJovenes = 'red_jovenes';
  static const String redHombres = 'red_hombres';
  static const String redMujeres = 'red_mujeres';
  static const String redMatrimonios = 'red_matrimonios';
  static const String eventoEspecial = 'evento_especial';

  static const List<String> todos = [
    sinaiEnCasa,
    servicioDominical,
    sinaiKids,
    discipuladoMartes,
    academiaLideres,
    redJovenes,
    redHombres,
    redMujeres,
    redMatrimonios,
    eventoEspecial,
  ];

  static String nombre(String tipo) {
    switch (tipo) {
      case sinaiEnCasa:
        return 'Sinaí en Casa (Célula)';
      case servicioDominical:
        return 'Culto Dominical';
      case sinaiKids:
        return 'Sinaí Kids (Escuela Infantil)';
      case discipuladoMartes:
        return 'Discipulado General (Martes)';
      case academiaLideres:
        return 'Academia de Líderes (Viernes)';
      case redJovenes:
        return 'Red Juvenil';
      case redHombres:
        return 'Red de Hombres';
      case redMujeres:
        return 'Red de Mujeres';
      case redMatrimonios:
        return 'Red Matrimonial';
      case eventoEspecial:
        return 'Evento Especial';
      default:
        return tipo;
    }
  }

  static String icono(String tipo) {
    switch (tipo) {
      case sinaiEnCasa:
        return '🏠';
      case servicioDominical:
        return '⛪';
      case sinaiKids:
        return '🧒';
      case discipuladoMartes:
        return '📖';
      case academiaLideres:
        return '🎓';
      case redJovenes:
        return '⚡';
      case redHombres:
        return '🛡️';
      case redMujeres:
        return '🌸';
      case redMatrimonios:
        return '💍';
      default:
        return '📅';
    }
  }
}

class EstadoReporte {
  static const String borrador = 'borrador';
  static const String enviadoALinea = 'enviado_a_linea';
  static const String verificadoPorLinea = 'verificado_por_linea';
  static const String aprobadoPastoral = 'aprobado_pastoral';
  static const String observado = 'observado';

  static String nombre(String estado) {
    switch (estado) {
      case borrador:
        return 'Borrador';
      case enviadoALinea:
        return 'Enviado a Líder de Línea';
      case verificadoPorLinea:
        return 'Verificado por Línea';
      case aprobadoPastoral:
        return 'Aprobado / Recibido';
      case observado:
        return 'Devuelto con Observaciones';
      default:
        return estado;
    }
  }
}

class EstadoAsistencia {
  static const String presente = 'presente';
  static const String ausente = 'ausente';
  static const String justificado = 'justificado';

  static String nombre(String estado) {
    switch (estado) {
      case presente:
        return 'Presente';
      case ausente:
        return 'Ausente';
      case justificado:
        return 'Justificado';
      default:
        return estado;
    }
  }
}

class ItemAsistencia {
  final String miembroId;
  final String nombreCompleto;
  final String estado; // EstadoAsistencia: presente, ausente, justificado
  final String? nota;

  ItemAsistencia({
    required this.miembroId,
    required this.nombreCompleto,
    required this.estado,
    this.nota,
  });

  bool get esPresente => estado == EstadoAsistencia.presente;
  bool get esAusente => estado == EstadoAsistencia.ausente;
  bool get esJustificado => estado == EstadoAsistencia.justificado;

  Map<String, dynamic> toMap() => {
        'miembroId': miembroId,
        'nombreCompleto': nombreCompleto,
        'estado': estado,
        'nota': nota,
      };

  factory ItemAsistencia.fromMap(Map<String, dynamic> m) => ItemAsistencia(
        miembroId: m['miembroId'] ?? '',
        nombreCompleto: m['nombreCompleto'] ?? '',
        estado: m['estado'] ?? EstadoAsistencia.ausente,
        nota: m['nota'],
      );
}

class ReporteReunion {
  final String? id;
  final String tipo; // TipoReunion
  final String titulo;
  final DateTime fecha;
  final String? grupoId;
  final String? grupoNombre;
  final String? redId;
  final String? redNombre;
  final String? liderLineaId;
  final String? liderLineaNombre;
  final String creadoPorId;
  final String creadoPorNombre;
  final String estado; // EstadoReporte
  final List<ItemAsistencia> asistencias;
  final int totalPresentes;
  final int totalAusentes;
  final int totalVisitantes;
  final String? notasVisitantes;
  final String? observaciones;
  final String? verificadoPorId;
  final String? verificadoPorNombre;
  final DateTime? fechaVerificacion;
  final String? aprobadoPorId;
  final String? aprobadoPorNombre;
  final DateTime? fechaAprobacion;
  final String? notaRevision;
  final DateTime fechaCreacion;
  final DateTime? fechaUltimaModificacion;

  ReporteReunion({
    this.id,
    required this.tipo,
    required this.titulo,
    required this.fecha,
    this.grupoId,
    this.grupoNombre,
    this.redId,
    this.redNombre,
    this.liderLineaId,
    this.liderLineaNombre,
    required this.creadoPorId,
    required this.creadoPorNombre,
    required this.estado,
    required this.asistencias,
    required this.totalPresentes,
    required this.totalAusentes,
    this.totalVisitantes = 0,
    this.notasVisitantes,
    this.observaciones,
    this.verificadoPorId,
    this.verificadoPorNombre,
    this.fechaVerificacion,
    this.aprobadoPorId,
    this.aprobadoPorNombre,
    this.fechaAprobacion,
    this.notaRevision,
    required this.fechaCreacion,
    this.fechaUltimaModificacion,
  });

  bool get esBorrador => estado == EstadoReporte.borrador;
  bool get esPendienteLinea => estado == EstadoReporte.enviadoALinea;
  bool get esVerificadoLinea => estado == EstadoReporte.verificadoPorLinea;
  bool get esAprobadoPastoral => estado == EstadoReporte.aprobadoPastoral;
  bool get esObservado => estado == EstadoReporte.observado;

  int get totalAsistentes => totalPresentes + totalVisitantes;

  Map<String, dynamic> toMap() => {
        'tipo': tipo,
        'titulo': titulo,
        'fecha': Timestamp.fromDate(fecha),
        'grupoId': grupoId,
        'grupoNombre': grupoNombre,
        'redId': redId,
        'redNombre': redNombre,
        'liderLineaId': liderLineaId,
        'liderLineaNombre': liderLineaNombre,
        'creadoPorId': creadoPorId,
        'creadoPorNombre': creadoPorNombre,
        'estado': estado,
        'asistencias': asistencias.map((a) => a.toMap()).toList(),
        'totalPresentes': totalPresentes,
        'totalAusentes': totalAusentes,
        'totalVisitantes': totalVisitantes,
        'notasVisitantes': notasVisitantes,
        'observaciones': observaciones,
        'verificadoPorId': verificadoPorId,
        'verificadoPorNombre': verificadoPorNombre,
        'fechaVerificacion': fechaVerificacion != null
            ? Timestamp.fromDate(fechaVerificacion!)
            : null,
        'aprobadoPorId': aprobadoPorId,
        'aprobadoPorNombre': aprobadoPorNombre,
        'fechaAprobacion': fechaAprobacion != null
            ? Timestamp.fromDate(fechaAprobacion!)
            : null,
        'notaRevision': notaRevision,
        'fechaCreacion': Timestamp.fromDate(fechaCreacion),
        'fechaUltimaModificacion': fechaUltimaModificacion != null
            ? Timestamp.fromDate(fechaUltimaModificacion!)
            : null,
      };

  factory ReporteReunion.fromMap(String id, Map<String, dynamic> m) {
    final rawAsistencias = m['asistencias'] as List<dynamic>? ?? [];
    final asistenciasList = rawAsistencias
        .map((a) => ItemAsistencia.fromMap(Map<String, dynamic>.from(a as Map)))
        .toList();

    return ReporteReunion(
      id: id,
      tipo: m['tipo'] ?? TipoReunion.sinaiEnCasa,
      titulo: m['titulo'] ?? '',
      fecha: (m['fecha'] as dynamic).toDate(),
      grupoId: m['grupoId'],
      grupoNombre: m['grupoNombre'],
      redId: m['redId'],
      redNombre: m['redNombre'],
      liderLineaId: m['liderLineaId'],
      liderLineaNombre: m['liderLineaNombre'],
      creadoPorId: m['creadoPorId'] ?? '',
      creadoPorNombre: m['creadoPorNombre'] ?? '',
      estado: m['estado'] ?? EstadoReporte.enviadoALinea,
      asistencias: asistenciasList,
      totalPresentes: m['totalPresentes'] ?? 0,
      totalAusentes: m['totalAusentes'] ?? 0,
      totalVisitantes: m['totalVisitantes'] ?? 0,
      notasVisitantes: m['notasVisitantes'],
      observaciones: m['observaciones'],
      verificadoPorId: m['verificadoPorId'],
      verificadoPorNombre: m['verificadoPorNombre'],
      fechaVerificacion: m['fechaVerificacion'] != null
          ? (m['fechaVerificacion'] as dynamic).toDate()
          : null,
      aprobadoPorId: m['aprobadoPorId'],
      aprobadoPorNombre: m['aprobadoPorNombre'],
      fechaAprobacion: m['fechaAprobacion'] != null
          ? (m['fechaAprobacion'] as dynamic).toDate()
          : null,
      notaRevision: m['notaRevision'],
      fechaCreacion: (m['fechaCreacion'] as dynamic).toDate(),
      fechaUltimaModificacion: m['fechaUltimaModificacion'] != null
          ? (m['fechaUltimaModificacion'] as dynamic).toDate()
          : null,
    );
  }
}

/// Registro indexado por persona para consultas de historial y analítica individual
class RegistroAsistenciaPersona {
  final String id;
  final String miembroId;
  final String reporteId;
  final String tipoReunion;
  final DateTime fecha;
  final String estado; // presente, ausente, justificado
  final String? grupoId;
  final String? grupoNombre;

  RegistroAsistenciaPersona({
    required this.id,
    required this.miembroId,
    required this.reporteId,
    required this.tipoReunion,
    required this.fecha,
    required this.estado,
    this.grupoId,
    this.grupoNombre,
  });

  bool get esPresente => estado == EstadoAsistencia.presente;
  bool get esAusente => estado == EstadoAsistencia.ausente;
  bool get esJustificado => estado == EstadoAsistencia.justificado;

  Map<String, dynamic> toMap() => {
        'miembroId': miembroId,
        'reporteId': reporteId,
        'tipoReunion': tipoReunion,
        'fecha': Timestamp.fromDate(fecha),
        'estado': estado,
        'grupoId': grupoId,
        'grupoNombre': grupoNombre,
      };

  factory RegistroAsistenciaPersona.fromMap(
          String id, Map<String, dynamic> m) =>
      RegistroAsistenciaPersona(
        id: id,
        miembroId: m['miembroId'] ?? '',
        reporteId: m['reporteId'] ?? '',
        tipoReunion: m['tipoReunion'] ?? TipoReunion.sinaiEnCasa,
        fecha: (m['fecha'] as dynamic).toDate(),
        estado: m['estado'] ?? EstadoAsistencia.ausente,
        grupoId: m['grupoId'],
        grupoNombre: m['grupoNombre'],
      );
}

/// Punto de datos para la gráfica mensual
class PuntoGraficaMes {
  final String mesEtiqueta; // e.g. "Ene", "Feb", "Mar"
  final int ano;
  final int mes;
  final int totalReuniones;
  final int presentes;
  final double porcentaje;

  PuntoGraficaMes({
    required this.mesEtiqueta,
    required this.ano,
    required this.mes,
    required this.totalReuniones,
    required this.presentes,
    required this.porcentaje,
  });
}

/// Resumen consolidado para la ficha visual del miembro
class ResumenAsistenciaMiembro {
  final int totalReuniones;
  final int presentes;
  final int ausentes;
  final int justificados;
  final double porcentajeGeneral; // 0.0 - 100.0
  final int presentesSinai;
  final int totalSinai;
  final double porcentajeSinai;
  final int presentesCulto;
  final int totalCulto;
  final double porcentajeCulto;
  final String semaforo; // 'fiel', 'irregular', 'en_riesgo'
  final int ausenciasConsecutivasRecientes;
  final List<PuntoGraficaMes> puntosGrafica;
  final List<RegistroAsistenciaPersona> ultimosRegistros;

  ResumenAsistenciaMiembro({
    required this.totalReuniones,
    required this.presentes,
    required this.ausentes,
    required this.justificados,
    required this.porcentajeGeneral,
    required this.presentesSinai,
    required this.totalSinai,
    required this.porcentajeSinai,
    required this.presentesCulto,
    required this.totalCulto,
    required this.porcentajeCulto,
    required this.semaforo,
    required this.ausenciasConsecutivasRecientes,
    required this.puntosGrafica,
    required this.ultimosRegistros,
  });

  bool get esFiel => semaforo == 'fiel';
  bool get esIrregular => semaforo == 'irregular';
  bool get esEnRiesgo => semaforo == 'en_riesgo';

  static ResumenAsistenciaMiembro calcular(List<RegistroAsistenciaPersona> registros) {
    if (registros.isEmpty) {
      return ResumenAsistenciaMiembro(
        totalReuniones: 0,
        presentes: 0,
        ausentes: 0,
        justificados: 0,
        porcentajeGeneral: 0.0,
        presentesSinai: 0,
        totalSinai: 0,
        porcentajeSinai: 0.0,
        presentesCulto: 0,
        totalCulto: 0,
        porcentajeCulto: 0.0,
        semaforo: 'irregular',
        ausenciasConsecutivasRecientes: 0,
        puntosGrafica: [],
        ultimosRegistros: [],
      );
    }

    // Ordenar cronológicamente (más recientes primero)
    final ordenados = List<RegistroAsistenciaPersona>.from(registros)
      ..sort((a, b) => b.fecha.compareTo(a.fecha));

    int total = ordenados.length;
    int pres = 0;
    int aus = 0;
    int just = 0;

    int totalSinai = 0;
    int presSinai = 0;
    int totalCulto = 0;
    int presCulto = 0;

    for (final r in ordenados) {
      if (r.esPresente) pres++;
      if (r.esAusente) aus++;
      if (r.esJustificado) just++;

      if (r.tipoReunion == TipoReunion.sinaiEnCasa) {
        totalSinai++;
        if (r.esPresente) presSinai++;
      } else if (r.tipoReunion == TipoReunion.servicioDominical) {
        totalCulto++;
        if (r.esPresente) presCulto++;
      }
    }

    final pctGeneral = total > 0 ? (pres / total) * 100.0 : 0.0;
    final pctSinai = totalSinai > 0 ? (presSinai / totalSinai) * 100.0 : 0.0;
    final pctCulto = totalCulto > 0 ? (presCulto / totalCulto) * 100.0 : 0.0;

    // Calcular ausencias consecutivas recientes
    int ausRecientes = 0;
    for (final r in ordenados) {
      if (r.esAusente) {
        ausRecientes++;
      } else {
        break; // Detenerse al encontrar la primera asistencia
      }
    }

    // Regla de semáforo:
    // Si tiene 3 o más ausencias seguidas -> en_riesgo
    // Si pctGeneral >= 75% -> fiel
    // Sino -> irregular
    String sem;
    if (ausRecientes >= 3 || (total >= 4 && pctGeneral < 40.0)) {
      sem = 'en_riesgo';
    } else if (pctGeneral >= 75.0) {
      sem = 'fiel';
    } else {
      sem = 'irregular';
    }

    // Agrupar por mes para la gráfica (últimos 6 meses)
    final Map<String, List<RegistroAsistenciaPersona>> porMes = {};
    const mesesNombres = [
      '', 'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'
    ];

    // Recorrer del más antiguo al más nuevo para la gráfica
    final invertidos = ordenados.reversed.toList();
    for (final r in invertidos) {
      final key = '${r.fecha.year}-${r.fecha.month.toString().padLeft(2, '0')}';
      porMes.putIfAbsent(key, () => []).add(r);
    }

    final List<PuntoGraficaMes> puntos = [];
    porMes.forEach((k, regs) {
      final partes = k.split('-');
      final y = int.parse(partes[0]);
      final m = int.parse(partes[1]);
      final presMes = regs.where((x) => x.esPresente).length;
      final pctMes = regs.isNotEmpty ? (presMes / regs.length) * 100.0 : 0.0;

      puntos.add(PuntoGraficaMes(
        mesEtiqueta: mesesNombres[m],
        ano: y,
        mes: m,
        totalReuniones: regs.length,
        presentes: presMes,
        porcentaje: pctMes,
      ));
    });

    return ResumenAsistenciaMiembro(
      totalReuniones: total,
      presentes: pres,
      ausentes: aus,
      justificados: just,
      porcentajeGeneral: pctGeneral,
      presentesSinai: presSinai,
      totalSinai: totalSinai,
      porcentajeSinai: pctSinai,
      presentesCulto: presCulto,
      totalCulto: totalCulto,
      porcentajeCulto: pctCulto,
      semaforo: sem,
      ausenciasConsecutivasRecientes: ausRecientes,
      puntosGrafica: puntos,
      ultimosRegistros: ordenados.take(15).toList(),
    );
  }
}


/// Persona analizada en el cruce de asistencia Célula vs. Culto
class PersonaCruceAsistencia {
  final Miembro miembro;
  final int asistenciasSinai;
  final int asistenciasCulto;
  final int totalSinai;
  final int totalCulto;

  PersonaCruceAsistencia({
    required this.miembro,
    required this.asistenciasSinai,
    required this.asistenciasCulto,
    required this.totalSinai,
    required this.totalCulto,
  });

  bool get asisteSinai => asistenciasSinai > 0;
  bool get asisteCulto => asistenciasCulto > 0;
  bool get esFielEnAmbos => asisteSinai && asisteCulto;
  bool get soloEnSinai => asisteSinai && !asisteCulto;
  bool get soloEnCulto => asisteCulto && !asisteSinai;
  bool get ausenteEnAmbos => !asisteSinai && !asisteCulto;
}

/// Motor de analítica pastoral para cruzar Sinaí en Casa vs. Culto Dominical
class AnaliticaCruceAsistencia {
  final DateTime desde;
  final DateTime hasta;
  final int totalPersonasAnalizadas;
  final int totalReunionesSinai;
  final int totalCultosDominicales;
  final List<PersonaCruceAsistencia> fielesEnAmbos;
  final List<PersonaCruceAsistencia> soloEnSinai;
  final List<PersonaCruceAsistencia> soloEnCulto;
  final List<PersonaCruceAsistencia> ausentesEnAmbos;

  AnaliticaCruceAsistencia({
    required this.desde,
    required this.hasta,
    required this.totalPersonasAnalizadas,
    required this.totalReunionesSinai,
    required this.totalCultosDominicales,
    required this.fielesEnAmbos,
    required this.soloEnSinai,
    required this.soloEnCulto,
    required this.ausentesEnAmbos,
  });

  /// % de los creyentes que asisten a célula que también van al culto dominical
  double get porcentajeSinaiQueVaACulto {
    final totalEnSinai = fielesEnAmbos.length + soloEnSinai.length;
    if (totalEnSinai == 0) return 0.0;
    return (fielesEnAmbos.length / totalEnSinai) * 100.0;
  }

  /// % de los creyentes que van al culto que están activos en una célula
  double get porcentajeCultoQueVaASinai {
    final totalEnCulto = fielesEnAmbos.length + soloEnCulto.length;
    if (totalEnCulto == 0) return 0.0;
    return (fielesEnAmbos.length / totalEnCulto) * 100.0;
  }

  static AnaliticaCruceAsistencia calcular({
    required List<Miembro> miembros,
    required List<ReporteReunion> reportes,
    required DateTime desde,
    required DateTime hasta,
  }) {
    // 1. Filtrar reportes del período que no sean borradores
    final reportesPeriodo = reportes.where((r) {
      if (r.esBorrador) return false;
      return !r.fecha.isBefore(desde) && !r.fecha.isAfter(hasta);
    }).toList();

    int totalSinai = 0;
    int totalCulto = 0;

    // Conteo de reuniones por tipo
    for (final r in reportesPeriodo) {
      if (r.tipo == TipoReunion.sinaiEnCasa) totalSinai++;
      if (r.tipo == TipoReunion.servicioDominical) totalCulto++;
    }

    // Mapa: miembroId -> { 'sinai': count, 'culto': count }
    final Map<String, int> conteoSinai = {};
    final Map<String, int> conteoCulto = {};

    for (final r in reportesPeriodo) {
      final esSinai = r.tipo == TipoReunion.sinaiEnCasa;
      final esCulto = r.tipo == TipoReunion.servicioDominical;

      if (!esSinai && !esCulto) continue;

      for (final a in r.asistencias) {
        if (a.esPresente && a.miembroId.isNotEmpty) {
          if (esSinai) {
            conteoSinai[a.miembroId] = (conteoSinai[a.miembroId] ?? 0) + 1;
          } else if (esCulto) {
            conteoCulto[a.miembroId] = (conteoCulto[a.miembroId] ?? 0) + 1;
          }
        }
      }
    }

    final List<PersonaCruceAsistencia> fieles = [];
    final List<PersonaCruceAsistencia> soloSinai = [];
    final List<PersonaCruceAsistencia> soloCulto = [];
    final List<PersonaCruceAsistencia> ausentes = [];

    // Considerar miembros activos de la iglesia
    final activos = miembros.where((m) => m.estado == 'Activo' && m.id != null).toList();

    for (final m in activos) {
      final cSinai = conteoSinai[m.id!] ?? 0;
      final cCulto = conteoCulto[m.id!] ?? 0;

      final persona = PersonaCruceAsistencia(
        miembro: m,
        asistenciasSinai: cSinai,
        asistenciasCulto: cCulto,
        totalSinai: totalSinai,
        totalCulto: totalCulto,
      );

      if (persona.esFielEnAmbos) {
        fieles.add(persona);
      } else if (persona.soloEnSinai) {
        soloSinai.add(persona);
      } else if (persona.soloEnCulto) {
        soloCulto.add(persona);
      } else {
        ausentes.add(persona);
      }
    }

    // Ordenar listas alfabéticamente
    int comparar(PersonaCruceAsistencia a, PersonaCruceAsistencia b) =>
        a.miembro.nombreCompleto.compareTo(b.miembro.nombreCompleto);

    fieles.sort(comparar);
    soloSinai.sort(comparar);
    soloCulto.sort(comparar);
    ausentes.sort(comparar);

    return AnaliticaCruceAsistencia(
      desde: desde,
      hasta: hasta,
      totalPersonasAnalizadas: activos.length,
      totalReunionesSinai: totalSinai,
      totalCultosDominicales: totalCulto,
      fielesEnAmbos: fieles,
      soloEnSinai: soloSinai,
      soloEnCulto: soloCulto,
      ausentesEnAmbos: ausentes,
    );
  }
}
