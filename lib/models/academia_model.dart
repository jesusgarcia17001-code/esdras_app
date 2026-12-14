import 'package:cloud_firestore/cloud_firestore.dart';

class NivelAcademia {
  final String? id;
  final String nombre; // Nivel 1, Nivel 2, etc.
  final String descripcion;
  final List<String> profesoresIds;
  final List<String> profesoresNombres;
  final List<String> alumnosIds;
  final List<String> alumnosNombres;
  final DateTime fechaCreacion;
  final int numeroNivel; // 1: Nivel I, 2: Nivel II, 3: Nivel III, 4: Nivel IV
  final double notaMinimaAprobatoria; // Escala 0 a 20 pts (default 14.0)
  final int porcentajeAsistenciaMinimo; // % mínimo para aprobar (default 75%)
  final String estado; // activo, cerrado, graduado

  NivelAcademia({
    this.id,
    required this.nombre,
    required this.descripcion,
    required this.profesoresIds,
    required this.profesoresNombres,
    required this.alumnosIds,
    required this.alumnosNombres,
    required this.fechaCreacion,
    this.numeroNivel = 1,
    this.notaMinimaAprobatoria = 14.0,
    this.porcentajeAsistenciaMinimo = 75,
    this.estado = 'activo',
  });

  Map<String, dynamic> toMap() => {
    'nombre': nombre,
    'descripcion': descripcion,
    'profesoresIds': profesoresIds,
    'profesoresNombres': profesoresNombres,
    'alumnosIds': alumnosIds,
    'alumnosNombres': alumnosNombres,
    'fechaCreacion': fechaCreacion,
    'numeroNivel': numeroNivel,
    'notaMinimaAprobatoria': notaMinimaAprobatoria,
    'porcentajeAsistenciaMinimo': porcentajeAsistenciaMinimo,
    'estado': estado,
  };

  factory NivelAcademia.fromMap(String id, Map<String, dynamic> m) {
    int numNivel = m['numeroNivel'] is int ? m['numeroNivel'] : 1;
    if (m['numeroNivel'] == null) {
      final nStr = (m['nombre'] ?? '').toString();
      final lower = nStr.toLowerCase();
      if (RegExp(r'\b(4|iv)\b').hasMatch(lower) || lower.contains('nivel 4')) {
        numNivel = 4;
      } else if (RegExp(r'\b(3|iii)\b').hasMatch(lower) || lower.contains('nivel 3')) {
        numNivel = 3;
      } else if (RegExp(r'\b(2|ii)\b').hasMatch(lower) || lower.contains('nivel 2')) {
        numNivel = 2;
      } else {
        numNivel = 1;
      }
    }

    return NivelAcademia(
      id: id,
      nombre: m['nombre'] ?? '',
      descripcion: m['descripcion'] ?? '',
      profesoresIds: List<String>.from(m['profesoresIds'] ?? []),
      profesoresNombres: List<String>.from(m['profesoresNombres'] ?? []),
      alumnosIds: List<String>.from(m['alumnosIds'] ?? []),
      alumnosNombres: List<String>.from(m['alumnosNombres'] ?? []),
      fechaCreacion: m['fechaCreacion'] is Timestamp
          ? (m['fechaCreacion'] as Timestamp).toDate()
          : (m['fechaCreacion'] is DateTime
              ? m['fechaCreacion'] as DateTime
              : DateTime.now()),
      numeroNivel: numNivel,
      notaMinimaAprobatoria: (m['notaMinimaAprobatoria'] is num)
          ? (m['notaMinimaAprobatoria'] as num).toDouble()
          : 14.0,
      porcentajeAsistenciaMinimo: m['porcentajeAsistenciaMinimo'] is int
          ? m['porcentajeAsistenciaMinimo']
          : 75,
      estado: m['estado'] ?? 'activo',
    );
  }
}

class Sesion {
  final String? id;
  final String nivelId;
  final String nivelNombre;
  final DateTime fecha;
  final String tema;
  final List<String> presentesIds;
  final List<String> presentesNombres;
  final List<String> ausentesIds;
  final List<String> ausentesNombres;

  Sesion({
    this.id,
    required this.nivelId,
    required this.nivelNombre,
    required this.fecha,
    required this.tema,
    required this.presentesIds,
    required this.presentesNombres,
    required this.ausentesIds,
    required this.ausentesNombres,
  });

  Map<String, dynamic> toMap() => {
    'nivelId': nivelId,
    'nivelNombre': nivelNombre,
    'fecha': fecha,
    'tema': tema,
    'presentesIds': presentesIds,
    'presentesNombres': presentesNombres,
    'ausentesIds': ausentesIds,
    'ausentesNombres': ausentesNombres,
  };

  factory Sesion.fromMap(String id, Map<String, dynamic> m) => Sesion(
    id: id,
    nivelId: m['nivelId'] ?? '',
    nivelNombre: m['nivelNombre'] ?? '',
    fecha: m['fecha'] is Timestamp
        ? (m['fecha'] as Timestamp).toDate()
        : (m['fecha'] is DateTime
            ? m['fecha'] as DateTime
            : DateTime.now()),
    tema: m['tema'] ?? '',
    presentesIds: List<String>.from(m['presentesIds'] ?? []),
    presentesNombres: List<String>.from(m['presentesNombres'] ?? []),
    ausentesIds: List<String>.from(m['ausentesIds'] ?? []),
    ausentesNombres: List<String>.from(m['ausentesNombres'] ?? []),
  );
}

/// Tipos de evaluación académica en la Academia de Líderes
enum TipoEvaluacion {
  examen,
  tarea,
  taller,
  exposicion,
  proyecto,
}

extension TipoEvaluacionExtension on TipoEvaluacion {
  String get etiqueta {
    switch (this) {
      case TipoEvaluacion.examen:
        return 'Examen';
      case TipoEvaluacion.tarea:
        return 'Tarea';
      case TipoEvaluacion.taller:
        return 'Taller';
      case TipoEvaluacion.exposicion:
        return 'Exposición';
      case TipoEvaluacion.proyecto:
        return 'Proyecto';
    }
  }

  static TipoEvaluacion desdeTexto(String? valor) {
    switch (valor?.toLowerCase()) {
      case 'examen':
        return TipoEvaluacion.examen;
      case 'tarea':
        return TipoEvaluacion.tarea;
      case 'taller':
        return TipoEvaluacion.taller;
      case 'exposicion':
      case 'exposición':
        return TipoEvaluacion.exposicion;
      case 'proyecto':
        return TipoEvaluacion.proyecto;
      default:
        return TipoEvaluacion.tarea;
    }
  }
}

/// Representa una tarea, examen o evaluación asignada a un nivel
class EvaluacionAcademia {
  final String? id;
  final String nivelId;
  final String titulo;
  final String descripcion;
  final TipoEvaluacion tipo;
  final DateTime fechaEntrega;
  final double ponderacionPuntos; // Escala vigesimal (0 a 20 pts, default 20)
  final double notaMinima; // Nota aprobatoria (default 14 pts)
  final String? creadoPorId;
  final String? creadoPorNombre;
  final DateTime fechaCreacion;

  EvaluacionAcademia({
    this.id,
    required this.nivelId,
    required this.titulo,
    required this.descripcion,
    required this.tipo,
    required this.fechaEntrega,
    this.ponderacionPuntos = 20.0,
    this.notaMinima = 14.0,
    this.creadoPorId,
    this.creadoPorNombre,
    required this.fechaCreacion,
  });

  Map<String, dynamic> toMap() => {
    'nivelId': nivelId,
    'titulo': titulo,
    'descripcion': descripcion,
    'tipo': tipo.name,
    'fechaEntrega': Timestamp.fromDate(fechaEntrega),
    'ponderacionPuntos': ponderacionPuntos,
    'notaMinima': notaMinima,
    'creadoPorId': creadoPorId,
    'creadoPorNombre': creadoPorNombre,
    'fechaCreacion': Timestamp.fromDate(fechaCreacion),
  };

  factory EvaluacionAcademia.fromMap(String id, Map<String, dynamic> m) {
    DateTime parseFecha(dynamic v) {
      if (v is Timestamp) return v.toDate();
      if (v is DateTime) return v;
      return DateTime.now();
    }

    return EvaluacionAcademia(
      id: id,
      nivelId: m['nivelId'] ?? '',
      titulo: m['titulo'] ?? '',
      descripcion: m['descripcion'] ?? '',
      tipo: TipoEvaluacionExtension.desdeTexto(m['tipo']),
      fechaEntrega: parseFecha(m['fechaEntrega']),
      ponderacionPuntos: (m['ponderacionPuntos'] is num)
          ? (m['ponderacionPuntos'] as num).toDouble()
          : 20.0,
      notaMinima: (m['notaMinima'] is num)
          ? (m['notaMinima'] as num).toDouble()
          : 14.0,
      creadoPorId: m['creadoPorId'],
      creadoPorNombre: m['creadoPorNombre'],
      fechaCreacion: parseFecha(m['fechaCreacion']),
    );
  }
}

/// Representa la nota obtenida por un alumno en una evaluación (escala de 0 a 20 pts)
class CalificacionAlumno {
  final String? id;
  final String evaluacionId;
  final String nivelId;
  final String alumnoId;
  final String alumnoNombre;
  final double nota; // Escala vigesimal: 0 a 20 puntos
  final String observaciones;
  final DateTime fechaCalificacion;
  final String? calificadoPorId;
  final String? calificadoPorNombre;

  CalificacionAlumno({
    this.id,
    required this.evaluacionId,
    required this.nivelId,
    required this.alumnoId,
    required this.alumnoNombre,
    required this.nota,
    this.observaciones = '',
    required this.fechaCalificacion,
    this.calificadoPorId,
    this.calificadoPorNombre,
  });

  bool get aprobada => nota >= 14.0;

  Map<String, dynamic> toMap() => {
    'evaluacionId': evaluacionId,
    'nivelId': nivelId,
    'alumnoId': alumnoId,
    'alumnoNombre': alumnoNombre,
    'nota': nota,
    'observaciones': observaciones,
    'fechaCalificacion': Timestamp.fromDate(fechaCalificacion),
    'calificadoPorId': calificadoPorId,
    'calificadoPorNombre': calificadoPorNombre,
  };

  factory CalificacionAlumno.fromMap(String id, Map<String, dynamic> m) {
    DateTime parseFecha(dynamic v) {
      if (v is Timestamp) return v.toDate();
      if (v is DateTime) return v;
      return DateTime.now();
    }

    return CalificacionAlumno(
      id: id,
      evaluacionId: m['evaluacionId'] ?? '',
      nivelId: m['nivelId'] ?? '',
      alumnoId: m['alumnoId'] ?? '',
      alumnoNombre: m['alumnoNombre'] ?? '',
      nota: (m['nota'] is num) ? (m['nota'] as num).toDouble() : 0.0,
      observaciones: m['observaciones'] ?? '',
      fechaCalificacion: parseFecha(m['fechaCalificacion']),
      calificadoPorId: m['calificadoPorId'],
      calificadoPorNombre: m['calificadoPorNombre'],
    );
  }
}

/// Histórico inmutable del avance/promoción de nivel de un alumno
class RegistroAvanceAlumno {
  final String? id;
  final String alumnoId;
  final String alumnoNombre;
  final String nivelOrigenId;
  final String nivelOrigenNombre;
  final String? nivelDestinoId; // null si completó Nivel IV (Graduación)
  final String? nivelDestinoNombre;
  final double promedioFinal; // Escala 0 a 20
  final double porcentajeAsistencia; // 0% a 100%
  final bool aprobado;
  final DateTime fechaPromocion;
  final String? promovidoPorId;
  final String? promovidoPorNombre;
  final String notas;

  RegistroAvanceAlumno({
    this.id,
    required this.alumnoId,
    required this.alumnoNombre,
    required this.nivelOrigenId,
    required this.nivelOrigenNombre,
    this.nivelDestinoId,
    this.nivelDestinoNombre,
    required this.promedioFinal,
    required this.porcentajeAsistencia,
    required this.aprobado,
    required this.fechaPromocion,
    this.promovidoPorId,
    this.promovidoPorNombre,
    this.notas = '',
  });

  bool get esGraduacion => nivelDestinoId == null;

  Map<String, dynamic> toMap() => {
    'alumnoId': alumnoId,
    'alumnoNombre': alumnoNombre,
    'nivelOrigenId': nivelOrigenId,
    'nivelOrigenNombre': nivelOrigenNombre,
    'nivelDestinoId': nivelDestinoId,
    'nivelDestinoNombre': nivelDestinoNombre,
    'promedioFinal': promedioFinal,
    'porcentajeAsistencia': porcentajeAsistencia,
    'aprobado': aprobado,
    'fechaPromocion': Timestamp.fromDate(fechaPromocion),
    'promovidoPorId': promovidoPorId,
    'promovidoPorNombre': promovidoPorNombre,
    'notas': notas,
  };

  factory RegistroAvanceAlumno.fromMap(String id, Map<String, dynamic> m) {
    DateTime parseFecha(dynamic v) {
      if (v is Timestamp) return v.toDate();
      if (v is DateTime) return v;
      return DateTime.now();
    }

    return RegistroAvanceAlumno(
      id: id,
      alumnoId: m['alumnoId'] ?? '',
      alumnoNombre: m['alumnoNombre'] ?? '',
      nivelOrigenId: m['nivelOrigenId'] ?? '',
      nivelOrigenNombre: m['nivelOrigenNombre'] ?? '',
      nivelDestinoId: m['nivelDestinoId'],
      nivelDestinoNombre: m['nivelDestinoNombre'],
      promedioFinal: (m['promedioFinal'] is num)
          ? (m['promedioFinal'] as num).toDouble()
          : 0.0,
      porcentajeAsistencia: (m['porcentajeAsistencia'] is num)
          ? (m['porcentajeAsistencia'] as num).toDouble()
          : 0.0,
      aprobado: m['aprobado'] ?? true,
      fechaPromocion: parseFecha(m['fechaPromocion']),
      promovidoPorId: m['promovidoPorId'],
      promovidoPorNombre: m['promovidoPorNombre'],
      notas: m['notas'] ?? '',
    );
  }
}

/// Cálculo sintético de rendimiento del alumno en un nivel para determinar aptitud de promoción
class RendimientoAlumnoNivel {
  final String alumnoId;
  final String alumnoNombre;
  final String nivelId;
  final int totalSesiones;
  final int sesionesPresentes;
  final List<CalificacionAlumno> calificaciones;
  final double notaMinimaAprobatoria;
  final int porcentajeAsistenciaMinimo;

  RendimientoAlumnoNivel({
    required this.alumnoId,
    required this.alumnoNombre,
    required this.nivelId,
    required this.totalSesiones,
    required this.sesionesPresentes,
    required this.calificaciones,
    this.notaMinimaAprobatoria = 14.0,
    this.porcentajeAsistenciaMinimo = 75,
  });

  double get porcentajeAsistencia =>
      totalSesiones > 0 ? (sesionesPresentes / totalSesiones * 100) : 100.0;

  double get promedioNotas {
    if (calificaciones.isEmpty) return 0.0;
    final suma = calificaciones.fold<double>(0.0, (acc, c) => acc + c.nota);
    return double.parse((suma / calificaciones.length).toStringAsFixed(1));
  }

  bool get asistenciaAprobada =>
      porcentajeAsistencia >= porcentajeAsistenciaMinimo;

  bool get calificacionAprobada =>
      calificaciones.isNotEmpty && promedioNotas >= notaMinimaAprobatoria;

  bool get aptoParaPromocion => asistenciaAprobada && calificacionAprobada;
}
