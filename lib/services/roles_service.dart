import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/rol_model.dart';
import '../models/usuario_iglesia_model.dart';


class RolesService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get uid => _auth.currentUser!.uid;

  // Inicializar roles predeterminados al crear iglesia
Future<void> inicializarRoles(String iglesiaId) async {
    final roles = [
      RolPersonalizado.superAdmin(),
      RolPersonalizado.pastor(),
      RolPersonalizado.liderPrincipal(),
      RolPersonalizado.liderLinea(),
      RolPersonalizado.liderCedula(),
      RolPersonalizado.creyente(),
    ];

    for (final rol in roles) {
      await _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('roles')
          .add(rol.toMap());
    }
  }

  /// Asegura que el rol canónico Creyente (Nivel 6) exista en la iglesia
  Future<void> asegurarRolCreyente(String iglesiaId) async {
    try {
      final snap = await _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('roles')
          .where('nivel', isEqualTo: 6)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) {
        await _db
            .collection('iglesias')
            .doc(iglesiaId)
            .collection('roles')
            .add(RolPersonalizado.creyente().toMap());
      }
    } catch (_) {}
  }

  // Obtener todos los roles de la iglesia
  Stream<List<RolPersonalizado>> getRoles(String iglesiaId) {
    return _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('roles')
        .orderBy('nivel')
        .snapshots()
        .map((s) => s.docs
            .map((d) => RolPersonalizado.fromMap(d.id, d.data()))
            .toList());
  }

  // Crear rol personalizado
  Future<String?> crearRol(
      String iglesiaId, RolPersonalizado rol) async {
    try {
      await _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('roles')
          .add(rol.toMap());
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // Editar rol
  Future<void> editarRol(
      String iglesiaId, String rolId, RolPersonalizado rol) async {
    await _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('roles')
        .doc(rolId)
        .update(rol.toMap());
  }

  // Eliminar rol
  Future<void> eliminarRol(String iglesiaId, String rolId) async {
    await _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('roles')
        .doc(rolId)
        .delete();
  }

  // Obtener usuarios de la iglesia
  Stream<List<UsuarioIglesia>> getUsuariosIglesia(
      String iglesiaId) {
    return _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('usuarios')
        .orderBy('nivelRol')
        .snapshots()
        .map((s) => s.docs
            .map((d) => UsuarioIglesia.fromMap(d.data()))
            .toList());
  }

  // Obtener usuario actual de la iglesia
  Future<UsuarioIglesia?> getUsuarioActual(
      String iglesiaId) async {
    final doc = await _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('usuarios')
        .doc(uid)
        .get();
    if (!doc.exists) return null;
    return UsuarioIglesia.fromMap(doc.data()!);
  }

  // Stream del usuario actual
  Stream<UsuarioIglesia?> streamUsuarioActual(String iglesiaId) {
    return _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('usuarios')
        .doc(uid)
        .snapshots()
        .map((d) =>
            d.exists ? UsuarioIglesia.fromMap(d.data()!) : null);
  }

  // Cambiar rol de un usuario
  Future<String?> cambiarRol({
    required String iglesiaId,
    required String usuarioId,
    required RolPersonalizado nuevoRol,
    required UsuarioIglesia quienCambia,
    required UsuarioIglesia aQuien,
  }) async {
    // Verificar jerarquía
    if (!quienCambia.tienePermiso('cambiar_roles')) {
      return 'No tienes permiso para cambiar roles';
    }
    if (!quienCambia.puedeGestionarA(aQuien) &&
        !quienCambia.tienePermiso('control_total')) {
      return 'No puedes cambiar el rol de alguien de igual o mayor nivel';
    }
    if (nuevoRol.nivel <= quienCambia.nivelRol &&
        !quienCambia.tienePermiso('control_total')) {
      return 'No puedes asignar un rol igual o superior al tuyo';
    }

    try {
      await _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('usuarios')
          .doc(usuarioId)
          .update({
        'rolId': nuevoRol.id ?? '',
        'rolNombre': nuevoRol.nombre,
        'permisos': nuevoRol.permisos,
        'nivelRol': nuevoRol.nivel,
      });

      // Sincronización automática con la ficha de Miembro (Directorio Único)
      if (aQuien.miembroId != null && aQuien.miembroId!.isNotEmpty) {
        await _db
            .collection('iglesias')
            .doc(iglesiaId)
            .collection('miembros')
            .doc(aQuien.miembroId!)
            .update({
          'rolId': nuevoRol.id ?? '',
          'rolNombre': nuevoRol.nombre,
          'nivelRol': nuevoRol.nivel,
          'esLider': nuevoRol.nivel <= 5,
        });
      }

      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // Eliminar (quitar acceso a) un usuario de la iglesia.
  // Solo quien tiene control_total (Super Admin / Pastor principal)
  // puede hacerlo.
  Future<String?> eliminarUsuarioDeIglesia({
    required String iglesiaId,
    required String usuarioId,
    required UsuarioIglesia quienElimina,
  }) async {
    // Solo Super Admin (nivel 1), Pastor (nivel 2) o Líder Principal
    // (nivel 3) pueden eliminar administradores del sistema de roles.
    if (quienElimina.nivelRol > 3) {
      return 'Solo el Super Admin, Pastor o Líder Principal pueden '
          'eliminar administradores del sistema de roles';
    }
    if (usuarioId == quienElimina.uid) {
      return 'No puedes eliminarte a ti mismo';
    }

    // Averigua el nivel del usuario a eliminar para no permitir que
    // alguien borre a una persona de igual o mayor jerarquía (ej. un
    // Líder Principal no puede eliminar a un Pastor o Super Admin).
    final docObjetivo = await _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('usuarios')
        .doc(usuarioId)
        .get();
    if (!docObjetivo.exists) {
      return 'Esa persona ya no está en el sistema';
    }
    final nivelObjetivo = docObjetivo.data()?['nivelRol'] ?? 99;
    final miembroIdVinculado = docObjetivo.data()?['miembroId'];

    if (!quienElimina.tienePermiso(Permiso.controlTotal) &&
        nivelObjetivo <= quienElimina.nivelRol) {
      return 'No puedes eliminar a alguien de igual o mayor '
          'jerarquía que la tuya';
    }
    try {
      // Quita a la persona de la lista de usuarios de esta iglesia.
      await _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('usuarios')
          .doc(usuarioId)
          .delete();

      // Si estaba vinculado a un miembro, desvincularlo sin borrar su ficha de la iglesia
      if (miembroIdVinculado != null &&
          miembroIdVinculado.toString().isNotEmpty) {
        await _db
            .collection('iglesias')
            .doc(iglesiaId)
            .collection('miembros')
            .doc(miembroIdVinculado.toString())
            .update({
          'usuarioUid': null,
          'rolId': null,
          'rolNombre': null,
          'nivelRol': null,
        });
      }

      // Le revoca el acceso también en su perfil raíz, para que
      // la próxima vez que abra la app vuelva a la pantalla de
      // configuración en vez de entrar a esta iglesia.
      await _db.collection('usuarios').doc(usuarioId).update({
        'iglesiaId': null,
        'iglesiaNombre': null,
      });
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // Agregar usuario a la iglesia (garantizando el Directorio Único de Miembros)
  Future<void> agregarUsuarioIglesia({
    required String iglesiaId,
    required String usuarioId,
    required String nombreCompleto,
    required String email,
    String? fotoUrl,
    required RolPersonalizado rol,
  }) async {
    // 1. Buscar si ya existe una ficha de miembro con este email para enlazarla
    String? miembroId;
    if (email.trim().isNotEmpty) {
      final miembroExistente = await _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('miembros')
          .where('email', isEqualTo: email.trim().toLowerCase())
          .limit(1)
          .get();

      if (miembroExistente.docs.isNotEmpty) {
        miembroId = miembroExistente.docs.first.id;
        await _db
            .collection('iglesias')
            .doc(iglesiaId)
            .collection('miembros')
            .doc(miembroId)
            .update({
          'usuarioUid': usuarioId,
          'rolId': rol.id ?? '',
          'rolNombre': rol.nombre,
          'nivelRol': rol.nivel,
          'esLider': rol.nivel <= 5,
          if (fotoUrl != null && fotoUrl.isNotEmpty) 'fotoUrl': fotoUrl,
        });
      }
    }

    // 2. Si no existía ficha previa, crearla inmediatamente en el directorio de miembros
    if (miembroId == null) {
      final nuevoDoc = await _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('miembros')
          .add({
        'nombreCompleto': nombreCompleto,
        'email': email.trim().toLowerCase(),
        'telefono': '',
        'cedula': '',
        'direccion': '',
        'fotoUrl': fotoUrl,
        'estado': 'Activo',
        'esLider': rol.nivel <= 5,
        'rolLider': rol.nivel <= 5 ? rol.nombre : '',
        'rolIglesia': rol.nombre,
        'usuarioUid': usuarioId,
        'rolId': rol.id ?? '',
        'rolNombre': rol.nombre,
        'nivelRol': rol.nivel,
        'estadoIntegracion': rol.nivel <= 5 ? 'lider' : 'miembro_activo',
        'redesIds': <String>[],
        'redesNombres': <String>[],
        'ministerios': <String>[],
        'fechaIngreso': DateTime.now(),
        'fechaRegistro': DateTime.now(),
      });
      miembroId = nuevoDoc.id;
    }

    // 3. Crear el documento de usuario vinculado en la iglesia
    await _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('usuarios')
        .doc(usuarioId)
        .set({
      'uid': usuarioId,
      'nombreCompleto': nombreCompleto,
      'email': email,
      'fotoUrl': fotoUrl,
      'rolId': rol.id ?? '',
      'rolNombre': rol.nombre,
      'permisos': rol.permisos,
      'nivelRol': rol.nivel,
      'iglesiaId': iglesiaId,
      'fechaIngreso': DateTime.now(),
      'miembroId': miembroId,
    });
  }
}