import 'package:cloud_firestore/cloud_firestore.dart';

class TipoEvento {
  static const String encuentro = 'encuentro';
  static const String conferencia = 'conferencia';
  static const String retiro = 'retiro';
  static const String campamento = 'campamento';
  static const String taller = 'taller';
  static const String actividadAbierta = 'actividad_abierta';
  static const String otro = 'otro';

  static const List<String> todos = [
    encuentro,
    conferencia,
    retiro,
    campamento,
    taller,
    actividadAbierta,
    otro,
  ];

  static String nombre(String tipo) {
    switch (tipo) {
      case encuentro:
        return 'Encuentro Espiritual';
      case conferencia:
        return 'Conferencia / Congreso';
      case retiro:
        return 'Retiro Espiritual';
      case campamento:
        return 'Campamento';
      case taller:
        return 'Taller / Capacitación';
      case actividadAbierta:
        return 'Actividad Abierta / Vigilia';
      case otro:
      default:
        return 'Otro Evento';
    }
  }

  static String icono(String tipo) {
    switch (tipo) {
      case encuentro:
        return '⛺';
      case conferencia:
        return '🎤';
      case retiro:
        return '⛰️';
      case campamento:
        return '🔥';
      case taller:
        return '📖';
      case actividadAbierta:
        return '🎉';
      case otro:
      default:
        return '📅';
    }
  }
}

class ModalidadAdmision {
  static const String postulacionCelular = 'postulacion_celular';
  static const String abierta = 'abierta';

  static String nombre(String modalidad) {
    switch (modalidad) {
      case postulacionCelular:
        return 'Por Postulación Celular (Líderes invitan)';
      case abierta:
        return 'Abierta a la Congregación';
      default:
        return modalidad;
    }
  }
}

class EstadoEvento {
  static const String borrador = 'borrador';
  static const String publicado = 'publicado';
  static const String enCurso = 'en_curso';
  static const String finalizado = 'finalizado';
  static const String cancelado = 'cancelado';

  static String nombre(String estado) {
    switch (estado) {
      case borrador:
        return 'Borrador';
      case publicado:
        return 'Inscripciones Abiertas';
      case enCurso:
        return 'En Curso';
      case finalizado:
        return 'Finalizado';
      case cancelado:
        return 'Cancelado';
      default:
        return estado;
    }
  }
}

class EstadoInscripcion {
  static const String postulado = 'postulado';
  static const String confirmado = 'confirmado'; // Sí va
  static const String noVa = 'no_va'; // Descartado / Cancelado
  static const String asistio = 'asistio'; // Check-in día del evento

  static const List<String> todos = [postulado, confirmado, noVa, asistio];

  static String nombre(String estado) {
    switch (estado) {
      case postulado:
        return 'Postulado / En Espera';
      case confirmado:
        return 'Confirmado (Sí va)';
      case noVa:
        return 'Cancelado (No va)';
      case asistio:
        return 'Asistió (Check-in)';
      default:
        return estado;
    }
  }

  static String badgeIcon(String estado) {
    switch (estado) {
      case postulado:
        return '⏳';
      case confirmado:
        return '✅';
      case noVa:
        return '❌';
      case asistio:
        return '🎟️';
      default:
        return '•';
    }
  }
}

class EstadoPago {
  static const String gratuito = 'gratuito';
  static const String pendiente = 'pendiente';
  static const String abono = 'abono';
  static const String pagado = 'pagado';

  static String nombre(String estado) {
    switch (estado) {
      case gratuito:
        return 'Gratuito';
      case pendiente:
        return 'Pendiente';
      case abono:
        return 'Abono Parcial';
      case pagado:
        return 'Pagado Completo';
      default:
        return estado;
    }
  }
}

class Evento {
  final String? id;
  final String iglesiaId;
  final String titulo;
  final String? descripcion;
  final String tipo; // TipoEvento
  final String modalidad; // ModalidadAdmision
  final String estado; // EstadoEvento
  final DateTime fechaInicio;
  final DateTime? fechaFin;
  final DateTime? fechaLimiteInscripcion;
  final String? lugar;
  final int? aforoMaximo;
  final double costo;
  final List<String> lideresEncargadosIds;
  final List<String> lideresEncargadosNombres;
  final List<String> redesObjetivoIds;
  final String? creadoPorId;
  final DateTime fechaCreacion;
  final int totalInscritos;
  final int totalConfirmados;
  final int totalPagados;
  final double recaudacionTotal;

  Evento({
    this.id,
    required this.iglesiaId,
    required this.titulo,
    this.descripcion,
    required this.tipo,
    this.modalidad = ModalidadAdmision.postulacionCelular,
    this.estado = EstadoEvento.publicado,
    required this.fechaInicio,
    this.fechaFin,
    this.fechaLimiteInscripcion,
    this.lugar,
    this.aforoMaximo,
    this.costo = 0.0,
    this.lideresEncargadosIds = const [],
    this.lideresEncargadosNombres = const [],
    this.redesObjetivoIds = const [],
    this.creadoPorId,
    required this.fechaCreacion,
    this.totalInscritos = 0,
    this.totalConfirmados = 0,
    this.totalPagados = 0,
    this.recaudacionTotal = 0.0,
  });

  bool get esGratuito => costo <= 0;
  bool get tieneCupoLimite => aforoMaximo != null && aforoMaximo! > 0;
  int get cuposDisponibles =>
      tieneCupoLimite ? (aforoMaximo! - totalConfirmados).clamp(0, aforoMaximo!) : 999999;
  bool get cupoLleno => tieneCupoLimite && totalConfirmados >= aforoMaximo!;

  Map<String, dynamic> toMap() => {
    'iglesiaId': iglesiaId,
    'titulo': titulo,
    'descripcion': descripcion,
    'tipo': tipo,
    'modalidad': modalidad,
    'estado': estado,
    'fechaInicio': fechaInicio,
    'fechaFin': fechaFin,
    'fechaLimiteInscripcion': fechaLimiteInscripcion,
    'lugar': lugar,
    'aforoMaximo': aforoMaximo,
    'costo': costo,
    'lideresEncargadosIds': lideresEncargadosIds,
    'lideresEncargadosNombres': lideresEncargadosNombres,
    'redesObjetivoIds': redesObjetivoIds,
    'creadoPorId': creadoPorId,
    'fechaCreacion': fechaCreacion,
    'totalInscritos': totalInscritos,
    'totalConfirmados': totalConfirmados,
    'totalPagados': totalPagados,
    'recaudacionTotal': recaudacionTotal,
  };

  factory Evento.fromMap(String id, Map<String, dynamic> m) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is DateTime) return val;
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return Evento(
      id: id,
      iglesiaId: m['iglesiaId'] ?? '',
      titulo: m['titulo'] ?? '',
      descripcion: m['descripcion'],
      tipo: m['tipo'] ?? TipoEvento.otro,
      modalidad: m['modalidad'] ?? ModalidadAdmision.postulacionCelular,
      estado: m['estado'] ?? EstadoEvento.publicado,
      fechaInicio: parseDate(m['fechaInicio']),
      fechaFin: m['fechaFin'] != null ? parseDate(m['fechaFin']) : null,
      fechaLimiteInscripcion: m['fechaLimiteInscripcion'] != null
          ? parseDate(m['fechaLimiteInscripcion'])
          : null,
      lugar: m['lugar'],
      aforoMaximo: m['aforoMaximo'],
      costo: (m['costo'] as num?)?.toDouble() ?? 0.0,
      lideresEncargadosIds: List<String>.from(m['lideresEncargadosIds'] ?? []),
      lideresEncargadosNombres:
          List<String>.from(m['lideresEncargadosNombres'] ?? []),
      redesObjetivoIds: List<String>.from(m['redesObjetivoIds'] ?? []),
      creadoPorId: m['creadoPorId'],
      fechaCreacion: parseDate(m['fechaCreacion']),
      totalInscritos: (m['totalInscritos'] as num?)?.toInt() ?? 0,
      totalConfirmados: (m['totalConfirmados'] as num?)?.toInt() ?? 0,
      totalPagados: (m['totalPagados'] as num?)?.toInt() ?? 0,
      recaudacionTotal: (m['recaudacionTotal'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Evento copyWith({
    String? id,
    String? iglesiaId,
    String? titulo,
    String? descripcion,
    String? tipo,
    String? modalidad,
    String? estado,
    DateTime? fechaInicio,
    DateTime? fechaFin,
    DateTime? fechaLimiteInscripcion,
    String? lugar,
    int? aforoMaximo,
    double? costo,
    List<String>? lideresEncargadosIds,
    List<String>? lideresEncargadosNombres,
    List<String>? redesObjetivoIds,
    String? creadoPorId,
    DateTime? fechaCreacion,
    int? totalInscritos,
    int? totalConfirmados,
    int? totalPagados,
    double? recaudacionTotal,
  }) {
    return Evento(
      id: id ?? this.id,
      iglesiaId: iglesiaId ?? this.iglesiaId,
      titulo: titulo ?? this.titulo,
      descripcion: descripcion ?? this.descripcion,
      tipo: tipo ?? this.tipo,
      modalidad: modalidad ?? this.modalidad,
      estado: estado ?? this.estado,
      fechaInicio: fechaInicio ?? this.fechaInicio,
      fechaFin: fechaFin ?? this.fechaFin,
      fechaLimiteInscripcion:
          fechaLimiteInscripcion ?? this.fechaLimiteInscripcion,
      lugar: lugar ?? this.lugar,
      aforoMaximo: aforoMaximo ?? this.aforoMaximo,
      costo: costo ?? this.costo,
      lideresEncargadosIds: lideresEncargadosIds ?? this.lideresEncargadosIds,
      lideresEncargadosNombres:
          lideresEncargadosNombres ?? this.lideresEncargadosNombres,
      redesObjetivoIds: redesObjetivoIds ?? this.redesObjetivoIds,
      creadoPorId: creadoPorId ?? this.creadoPorId,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      totalInscritos: totalInscritos ?? this.totalInscritos,
      totalConfirmados: totalConfirmados ?? this.totalConfirmados,
      totalPagados: totalPagados ?? this.totalPagados,
      recaudacionTotal: recaudacionTotal ?? this.recaudacionTotal,
    );
  }
}

class InscripcionEvento {
  final String? id;
  final String eventoId;
  final String iglesiaId;
  final String? personaId; // id del miembro si ya está en la congregación
  final String nombreCompleto;
  final String? cedula;
  final String? telefono;
  final bool esInvitadoExterno;
  final String? grupoId; // Célula de origen
  final String? grupoNombre;
  final String? redId;
  final String? redNombre;
  final String? liderResponsableId; // Líder que lo postula (ej. Fanny)
  final String? liderResponsableNombre;
  final String estado; // EstadoInscripcion
  final String estadoPago; // EstadoPago
  final double montoAbonado;
  final String? notas;
  final DateTime fechaInscripcion;
  final DateTime? fechaConfirmacion;
  final DateTime? fechaCheckIn;
  final String? registradoPorUid;

  InscripcionEvento({
    this.id,
    required this.eventoId,
    required this.iglesiaId,
    this.personaId,
    required this.nombreCompleto,
    this.cedula,
    this.telefono,
    this.esInvitadoExterno = false,
    this.grupoId,
    this.grupoNombre,
    this.redId,
    this.redNombre,
    this.liderResponsableId,
    this.liderResponsableNombre,
    this.estado = EstadoInscripcion.postulado,
    this.estadoPago = EstadoPago.pendiente,
    this.montoAbonado = 0.0,
    this.notas,
    required this.fechaInscripcion,
    this.fechaConfirmacion,
    this.fechaCheckIn,
    this.registradoPorUid,
  });

  bool get estaConfirmado => estado == EstadoInscripcion.confirmado || estado == EstadoInscripcion.asistio;
  bool get estaCancelado => estado == EstadoInscripcion.noVa;
  bool get yaCheckIn => estado == EstadoInscripcion.asistio;

  Map<String, dynamic> toMap() => {
    'eventoId': eventoId,
    'iglesiaId': iglesiaId,
    'personaId': personaId,
    'nombreCompleto': nombreCompleto,
    'cedula': cedula,
    'telefono': telefono,
    'esInvitadoExterno': esInvitadoExterno,
    'grupoId': grupoId,
    'grupoNombre': grupoNombre,
    'redId': redId,
    'redNombre': redNombre,
    'liderResponsableId': liderResponsableId,
    'liderResponsableNombre': liderResponsableNombre,
    'estado': estado,
    'estadoPago': estadoPago,
    'montoAbonado': montoAbonado,
    'notas': notas,
    'fechaInscripcion': fechaInscripcion,
    'fechaConfirmacion': fechaConfirmacion,
    'fechaCheckIn': fechaCheckIn,
    'registradoPorUid': registradoPorUid,
  };

  factory InscripcionEvento.fromMap(String id, Map<String, dynamic> m) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is DateTime) return val;
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return InscripcionEvento(
      id: id,
      eventoId: m['eventoId'] ?? '',
      iglesiaId: m['iglesiaId'] ?? '',
      personaId: m['personaId'],
      nombreCompleto: m['nombreCompleto'] ?? '',
      cedula: m['cedula'],
      telefono: m['telefono'],
      esInvitadoExterno: m['esInvitadoExterno'] ?? false,
      grupoId: m['grupoId'],
      grupoNombre: m['grupoNombre'],
      redId: m['redId'],
      redNombre: m['redNombre'],
      liderResponsableId: m['liderResponsableId'],
      liderResponsableNombre: m['liderResponsableNombre'],
      estado: m['estado'] ?? EstadoInscripcion.postulado,
      estadoPago: m['estadoPago'] ?? EstadoPago.pendiente,
      montoAbonado: (m['montoAbonado'] as num?)?.toDouble() ?? 0.0,
      notas: m['notas'],
      fechaInscripcion: parseDate(m['fechaInscripcion']),
      fechaConfirmacion: m['fechaConfirmacion'] != null
          ? parseDate(m['fechaConfirmacion'])
          : null,
      fechaCheckIn:
          m['fechaCheckIn'] != null ? parseDate(m['fechaCheckIn']) : null,
      registradoPorUid: m['registradoPorUid'],
    );
  }

  InscripcionEvento copyWith({
    String? id,
    String? eventoId,
    String? iglesiaId,
    String? personaId,
    String? nombreCompleto,
    String? cedula,
    String? telefono,
    bool? esInvitadoExterno,
    String? grupoId,
    String? grupoNombre,
    String? redId,
    String? redNombre,
    String? liderResponsableId,
    String? liderResponsableNombre,
    String? estado,
    String? estadoPago,
    double? montoAbonado,
    String? notas,
    DateTime? fechaInscripcion,
    DateTime? fechaConfirmacion,
    DateTime? fechaCheckIn,
    String? registradoPorUid,
  }) {
    return InscripcionEvento(
      id: id ?? this.id,
      eventoId: eventoId ?? this.eventoId,
      iglesiaId: iglesiaId ?? this.iglesiaId,
      personaId: personaId ?? this.personaId,
      nombreCompleto: nombreCompleto ?? this.nombreCompleto,
      cedula: cedula ?? this.cedula,
      telefono: telefono ?? this.telefono,
      esInvitadoExterno: esInvitadoExterno ?? this.esInvitadoExterno,
      grupoId: grupoId ?? this.grupoId,
      grupoNombre: grupoNombre ?? this.grupoNombre,
      redId: redId ?? this.redId,
      redNombre: redNombre ?? this.redNombre,
      liderResponsableId: liderResponsableId ?? this.liderResponsableId,
      liderResponsableNombre:
          liderResponsableNombre ?? this.liderResponsableNombre,
      estado: estado ?? this.estado,
      estadoPago: estadoPago ?? this.estadoPago,
      montoAbonado: montoAbonado ?? this.montoAbonado,
      notas: notas ?? this.notas,
      fechaInscripcion: fechaInscripcion ?? this.fechaInscripcion,
      fechaConfirmacion: fechaConfirmacion ?? this.fechaConfirmacion,
      fechaCheckIn: fechaCheckIn ?? this.fechaCheckIn,
      registradoPorUid: registradoPorUid ?? this.registradoPorUid,
    );
  }
}

/// Estructura analítica para el Tablero Pastoral que consolida
/// las postulaciones agrupadas por célula y líder (ej. "Célula Fanny").
class ResumenConsolidadoCelula {
  final String grupoId;
  final String grupoNombre;
  final String redNombre;
  final String liderResponsableNombre;
  final List<InscripcionEvento> inscripciones;

  ResumenConsolidadoCelula({
    required this.grupoId,
    required this.grupoNombre,
    required this.redNombre,
    required this.liderResponsableNombre,
    required this.inscripciones,
  });

  int get totalInscritos => inscripciones.length;
  int get totalConfirmados =>
      inscripciones.where((i) => i.estaConfirmado).length;
  int get totalNoVa =>
      inscripciones.where((i) => i.estado == EstadoInscripcion.noVa).length;
  int get totalAsistieron =>
      inscripciones.where((i) => i.estado == EstadoInscripcion.asistio).length;
  int get totalPagados =>
      inscripciones.where((i) => i.estadoPago == EstadoPago.pagado).length;
  int get totalPendientes => inscripciones
      .where((i) => i.estadoPago == EstadoPago.pendiente && !i.estaCancelado)
      .length;
  double get totalRecaudado =>
      inscripciones.fold(0.0, (acc, i) => acc + i.montoAbonado);

  /// Genera la lista de resúmenes consolidados a partir de una lista general de inscripciones
  static List<ResumenConsolidadoCelula> agrupar(
      List<InscripcionEvento> todas) {
    final Map<String, List<InscripcionEvento>> porGrupo = {};

    for (final ins in todas) {
      final key = ins.grupoId ?? (ins.liderResponsableNombre ?? 'Sin Asignar');
      porGrupo.putIfAbsent(key, () => []).add(ins);
    }

    final List<ResumenConsolidadoCelula> resultado = [];

    porGrupo.forEach((key, lista) {
      final primerItem = lista.first;
      resultado.add(ResumenConsolidadoCelula(
        grupoId: primerItem.grupoId ?? key,
        grupoNombre: primerItem.grupoNombre ?? 'Invitados Generales',
        redNombre: primerItem.redNombre ?? 'Sin Red',
        liderResponsableNombre:
            primerItem.liderResponsableNombre ?? 'Responsable General',
        inscripciones: List.unmodifiable(lista),
      ));
    });

    // Ordenar de mayor a menor confirmados
    resultado.sort((a, b) => b.totalConfirmados.compareTo(a.totalConfirmados));
    return resultado;
  }
}
