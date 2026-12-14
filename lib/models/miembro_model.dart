enum RolUsuario {
  superAdmin,
  administrador,
  liderPrincipal,
  liderLinea,
  liderCedula,
}

extension RolUsuarioExtension on RolUsuario {
  String get nombre {
    switch (this) {
      case RolUsuario.superAdmin:
        return 'Pastor / Super Admin';
      case RolUsuario.administrador:
        return 'Administrador';
      case RolUsuario.liderPrincipal:
        return 'Líder principal';
      case RolUsuario.liderLinea:
        return 'Líder de línea';
      case RolUsuario.liderCedula:
        return 'Líder de cédula';
    }
  }

  bool get puedeEditarTodo =>
      this == RolUsuario.superAdmin ||
      this == RolUsuario.administrador;

  bool get puedeVerTodo =>
      this == RolUsuario.superAdmin ||
      this == RolUsuario.administrador ||
      this == RolUsuario.liderPrincipal;

  bool get soloSuGrupo =>
      this == RolUsuario.liderLinea ||
      this == RolUsuario.liderCedula;

  /// Solo el Pastor / Super Admin puede eliminar personas del
  /// sistema de roles (quitarles el acceso a la iglesia).
  bool get puedeEliminarPersonas => this == RolUsuario.superAdmin;
}

class UsuarioApp {
  final String uid;
  final String nombreCompleto;
  final String email;
  final String? fotoUrl;
  final RolUsuario rol;
  final String? iglesiaId;
  final String? iglesiaNombre;
  final DateTime fechaRegistro;

  UsuarioApp({
    required this.uid,
    required this.nombreCompleto,
    required this.email,
    this.fotoUrl,
    required this.rol,
    this.iglesiaId,
    this.iglesiaNombre,
    required this.fechaRegistro,
  });

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'nombreCompleto': nombreCompleto,
    'email': email,
    'fotoUrl': fotoUrl,
    'rol': rol.name,
    'iglesiaId': iglesiaId,
    'iglesiaNombre': iglesiaNombre,
    'fechaRegistro': fechaRegistro,
  };

  factory UsuarioApp.fromMap(Map<String, dynamic> m) =>
      UsuarioApp(
        uid: m['uid'] ?? '',
        nombreCompleto: m['nombreCompleto'] ?? '',
        email: m['email'] ?? '',
        fotoUrl: m['fotoUrl'],
        rol: RolUsuario.values.firstWhere(
          (r) => r.name == m['rol'],
          orElse: () => RolUsuario.liderCedula,
        ),
        iglesiaId: m['iglesiaId'],
        iglesiaNombre: m['iglesiaNombre'],
        fechaRegistro:
            (m['fechaRegistro'] as dynamic).toDate(),
      );
}

class Miembro {
  final String? id;

  // Datos básicos
  final String nombreCompleto;
  final String cedula; // V-12345678 o E-12345678
  final String email;
  final String telefono;
  final String direccion;
  final String? fotoUrl;

  // Datos personales
  final DateTime? fechaNacimiento;
  final String genero; // Masculino, Femenino
  final String estadoCivil; // Soltero, Casado, Viudo, Divorciado

  // Datos espirituales
  final bool bautizado;
  final List<String> redesIds;
  final List<String> redesNombres;
  final List<String> ministerios;
  final String rolIglesia;

  // Datos laborales
  final bool trabaja;
  final String profesion;
  final String lugarTrabajo;

  // Datos de membresía
  final String estado; // Activo, Inactivo
  final DateTime fechaIngreso;
  final String? grupoId;
  final String? grupoNombre;
  final String? liderAsignadoId;
  final String? liderAsignadoNombre;
  final String notas;

  // Metadatos y Vinculación con Cuenta Digital
  final bool esLider;
  final String rolLider;
  final DateTime fechaRegistro;
  final String? usuarioUid; // ID de Firebase Auth si tiene cuenta de app vinculada
  final String? rolId; // ID del rol en la iglesia
  final String? rolNombre; // Nombre del rol si tiene acceso a la app
  final int? nivelRol; // Nivel jerárquico de rol (1 a 5)
  final String? estadoIntegracion; // nuevo_creyente, en_consolidacion, miembro_activo, lider, inactivo

  // Auditoría
  final String? ultimoEditorNombre;
  final String? ultimoEditorId;
  final DateTime? fechaUltimaModificacion;

  Miembro({
    this.id,
    required this.nombreCompleto,
    this.cedula = '',
    this.email = '',
    this.telefono = '',
    this.direccion = '',
    this.fotoUrl,
    this.fechaNacimiento,
    this.genero = 'Masculino',
    this.estadoCivil = 'Soltero',
    this.bautizado = false,
    this.redesIds = const [],
    this.redesNombres = const [],
    this.ministerios = const [],
    this.rolIglesia = '',
    this.trabaja = false,
    this.profesion = '',
    this.lugarTrabajo = '',
    this.estado = 'Activo',
    required this.fechaIngreso,
    this.grupoId,
    this.grupoNombre,
    this.liderAsignadoId,
    this.liderAsignadoNombre,
    this.notas = '',
    this.esLider = false,
    this.rolLider = '',
    required this.fechaRegistro,
    this.usuarioUid,
    this.rolId,
    this.rolNombre,
    this.nivelRol,
    this.estadoIntegracion,
    this.ultimoEditorNombre,
    this.ultimoEditorId,
    this.fechaUltimaModificacion,
  });

  /// Indica si la persona tiene una cuenta digital activa en la app
  bool get tieneAccesoApp => usuarioUid != null && usuarioUid!.isNotEmpty;

  int get edad {
    if (fechaNacimiento == null) return 0;
    final hoy = DateTime.now();
    int edad = hoy.year - fechaNacimiento!.year;
    if (hoy.month < fechaNacimiento!.month ||
        (hoy.month == fechaNacimiento!.month &&
            hoy.day < fechaNacimiento!.day)) {
      edad--;
    }
    return edad;
  }

  bool get esMayorDeEdad => edad >= 18;

  /// Días restantes para el próximo cumpleaños:
  /// 0 = hoy, 1 = mañana, 2 = en 2 días. Null si no tiene fecha.
  int? get diasParaCumpleanos {
    if (fechaNacimiento == null) return null;
    final hoy = DateTime.now();
    final hoySinHora = DateTime(hoy.year, hoy.month, hoy.day);
    var cumpleEsteAno =
        DateTime(hoy.year, fechaNacimiento!.month, fechaNacimiento!.day);
    if (cumpleEsteAno.isBefore(hoySinHora)) {
      cumpleEsteAno = DateTime(
          hoy.year + 1, fechaNacimiento!.month, fechaNacimiento!.day);
    }
    return cumpleEsteAno.difference(hoySinHora).inDays;
  }

  /// Edad que cumple (o cumplió hoy) en este ciclo de cumpleaños
  int get edadQueCumple {
    if (fechaNacimiento == null) return 0;
    final hoy = DateTime.now();
    final hoySinHora = DateTime(hoy.year, hoy.month, hoy.day);
    final cumpleEsteAno =
        DateTime(hoy.year, fechaNacimiento!.month, fechaNacimiento!.day);
    if (cumpleEsteAno.isBefore(hoySinHora)) {
      return (hoy.year + 1) - fechaNacimiento!.year;
    }
    return hoy.year - fechaNacimiento!.year;
  }

  /// Indica si cumple años hoy, mañana o en 2 días
  bool get tieneCumpleanosProximo {
    final dias = diasParaCumpleanos;
    return dias != null && dias >= 0 && dias <= 2;
  }

  String get redesTexto =>
      redesNombres.isEmpty ? 'Sin red' : redesNombres.join(', ');

  Map<String, dynamic> toMap() => {
    'nombreCompleto': nombreCompleto,
    'cedula': cedula,
    'email': email,
    'telefono': telefono,
    'direccion': direccion,
    'fotoUrl': fotoUrl,
    'fechaNacimiento': fechaNacimiento,
    'genero': genero,
    'estadoCivil': estadoCivil,
    'bautizado': bautizado,
    'redesIds': redesIds,
    'redesNombres': redesNombres,
    'ministerios': ministerios,
    'rolIglesia': rolIglesia,
    'trabaja': trabaja,
    'profesion': profesion,
    'lugarTrabajo': lugarTrabajo,
    'estado': estado,
    'fechaIngreso': fechaIngreso,
    'grupoId': grupoId,
    'grupoNombre': grupoNombre,
    'liderAsignadoId': liderAsignadoId,
    'liderAsignadoNombre': liderAsignadoNombre,
    'notas': notas,
    'esLider': esLider,
    'rolLider': rolLider,
    'fechaRegistro': fechaRegistro,
    'usuarioUid': usuarioUid,
    'rolId': rolId,
    'rolNombre': rolNombre,
    'nivelRol': nivelRol,
    'estadoIntegracion': estadoIntegracion,
    'ultimoEditorNombre': ultimoEditorNombre,
    'ultimoEditorId': ultimoEditorId,
    'fechaUltimaModificacion': fechaUltimaModificacion,
  };

  factory Miembro.fromMap(String id,
      Map<String, dynamic> m) =>
      Miembro(
        id: id,
        nombreCompleto: m['nombreCompleto'] ?? '',
        cedula: m['cedula'] ?? '',
        email: m['email'] ?? '',
        telefono: m['telefono'] ?? '',
        direccion: m['direccion'] ?? '',
        fotoUrl: m['fotoUrl'],
        fechaNacimiento: m['fechaNacimiento'] != null
            ? (m['fechaNacimiento'] as dynamic).toDate()
            : null,
        genero: m['genero'] ?? 'Masculino',
        estadoCivil: m['estadoCivil'] ?? 'Soltero',
        bautizado: m['bautizado'] ?? false,
        redesIds: List<String>.from(m['redesIds'] ?? []),
        redesNombres: m['redesNombres'] != null
            ? List<String>.from(m['redesNombres'])
            // Compatibilidad con registros antiguos que solo
            // tenían un campo 'red' de texto único.
            : (m['red'] != null && (m['red'] as String).isNotEmpty
                ? [m['red']]
                : []),
        ministerios:
            List<String>.from(m['ministerios'] ?? []),
        rolIglesia: m['rolIglesia'] ?? '',
        trabaja: m['trabaja'] ?? false,
        profesion: m['profesion'] ?? '',
        lugarTrabajo: m['lugarTrabajo'] ?? '',
        estado: m['estado'] ?? 'Activo',
        fechaIngreso: m['fechaIngreso'] != null
            ? (m['fechaIngreso'] as dynamic).toDate()
            : DateTime.now(),
        grupoId: m['grupoId'],
        grupoNombre: m['grupoNombre'],
        liderAsignadoId: m['liderAsignadoId'],
        liderAsignadoNombre: m['liderAsignadoNombre'],
        notas: m['notas'] ?? '',
        esLider: m['esLider'] ?? false,
        rolLider: m['rolLider'] ?? '',
        fechaRegistro: m['fechaRegistro'] != null
            ? (m['fechaRegistro'] as dynamic).toDate()
            : DateTime.now(),
        usuarioUid: m['usuarioUid'],
        rolId: m['rolId'],
        rolNombre: m['rolNombre'],
        nivelRol: m['nivelRol'],
        estadoIntegracion: m['estadoIntegracion'],
        ultimoEditorNombre: m['ultimoEditorNombre'],
        ultimoEditorId: m['ultimoEditorId'],
        fechaUltimaModificacion: m['fechaUltimaModificacion'] != null
            ? (m['fechaUltimaModificacion'] as dynamic).toDate()
            : null,
      );
}