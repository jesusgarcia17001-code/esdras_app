import 'package:cloud_firestore/cloud_firestore.dart';

class SolicitudEliminacion {
  final String? id;
  final String tipoElemento; // 'miembro' | 'grupo'
  final String elementoId;
  final String elementoNombre;
  final String? elementoDetalle; // e.g. Cédula del miembro o Red del grupo
  final String solicitanteId;
  final String solicitanteNombre;
  final String solicitanteRol;
  final String motivo;
  final String estado; // 'pendiente' | 'aprobada' | 'rechazada'
  final DateTime fechaSolicitud;
  final String? resolutorId;
  final String? resolutorNombre;
  final DateTime? fechaResolucion;
  final String? motivoRechazo;

  SolicitudEliminacion({
    this.id,
    required this.tipoElemento,
    required this.elementoId,
    required this.elementoNombre,
    this.elementoDetalle,
    required this.solicitanteId,
    required this.solicitanteNombre,
    required this.solicitanteRol,
    required this.motivo,
    this.estado = 'pendiente',
    required this.fechaSolicitud,
    this.resolutorId,
    this.resolutorNombre,
    this.fechaResolucion,
    this.motivoRechazo,
  });

  bool get esPendiente => estado == 'pendiente';
  bool get esAprobada => estado == 'aprobada';
  bool get esRechazada => estado == 'rechazada';

  Map<String, dynamic> toMap() => {
        'tipoElemento': tipoElemento,
        'elementoId': elementoId,
        'elementoNombre': elementoNombre,
        'elementoDetalle': elementoDetalle,
        'solicitanteId': solicitanteId,
        'solicitanteNombre': solicitanteNombre,
        'solicitanteRol': solicitanteRol,
        'motivo': motivo,
        'estado': estado,
        'fechaSolicitud': Timestamp.fromDate(fechaSolicitud),
        'resolutorId': resolutorId,
        'resolutorNombre': resolutorNombre,
        'fechaResolucion': fechaResolucion != null
            ? Timestamp.fromDate(fechaResolucion!)
            : null,
        'motivoRechazo': motivoRechazo,
      };

  factory SolicitudEliminacion.fromMap(
      String id, Map<String, dynamic> map) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is DateTime) return val;
      return DateTime.now();
    }

    return SolicitudEliminacion(
      id: id,
      tipoElemento: map['tipoElemento'] ?? 'miembro',
      elementoId: map['elementoId'] ?? '',
      elementoNombre: map['elementoNombre'] ?? '',
      elementoDetalle: map['elementoDetalle'],
      solicitanteId: map['solicitanteId'] ?? '',
      solicitanteNombre: map['solicitanteNombre'] ?? '',
      solicitanteRol: map['solicitanteRol'] ?? 'Líder de Línea',
      motivo: map['motivo'] ?? '',
      estado: map['estado'] ?? 'pendiente',
      fechaSolicitud: parseDate(map['fechaSolicitud']),
      resolutorId: map['resolutorId'],
      resolutorNombre: map['resolutorNombre'],
      fechaResolucion: map['fechaResolucion'] != null
          ? parseDate(map['fechaResolucion'])
          : null,
      motivoRechazo: map['motivoRechazo'],
    );
  }
}
