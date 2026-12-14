import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/miembro_model.dart';
import '../models/grupo_model.dart';
import '../models/academia_model.dart';
import '../models/red_model.dart';
import '../models/solicitud_eliminacion_model.dart';
import '../models/usuario_iglesia_model.dart';
import '../models/asistencia_model.dart';
import '../models/evento_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// ID real de la iglesia del usuario actual. Se establece una sola vez,
  /// justo después del login/registro (por CUALQUIER camino que lleve a
  /// HomeScreen), con el iglesiaId guardado en su perfil
  /// (usuarios/{uid}.iglesiaId) — NO es lo mismo que su uid.
  static String? iglesiaIdActual;

  String get iglesiaId =>
      iglesiaIdActual ?? _auth.currentUser!.uid;

  Future<Map<String, dynamic>?> getUsuarioActual() async {
    final doc = await _db
        .collection('usuarios')
        .doc(_auth.currentUser!.uid)
        .get();
    return doc.data();
  }

  Stream<int> contarMiembros() {
    return _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('miembros')
        .snapshots()
        .map((s) => s.docs.length);
  }

  Stream<int> contarGrupos() {
    return _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('grupos')
        .snapshots()
        .map((s) => s.docs.length);
  }

  Stream<int> contarLideres() {
    return _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('miembros')
        .where('esLider', isEqualTo: true)
        .snapshots()
        .map((s) => s.docs.length);
  }

  Stream<int> contarAlumnosAcademia() {
    return _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('academia')
        .snapshots()
        .map((s) {
          int total = 0;
          for (final doc in s.docs) {
            final lista = doc.data()['alumnosIds'] as List?;
            total += lista?.length ?? 0;
          }
          return total;
        });
  }

  Stream<int> contarMiembrosSinRed() {
    return _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('miembros')
        .snapshots()
        .map((s) {
          int count = 0;
          for (final d in s.docs) {
            final data = d.data();
            if (data['esLider'] == true) continue; // Excluir líderes
            final redes = data['redesIds'] as List?;
            final red = data['red'] as String?;
            final sinRed = (redes == null || redes.isEmpty) &&
                (red == null || red.isEmpty);
            if (sinRed) {
              count++;
            }
          }
          return count;
        });
  }

  Stream<int> contarMiembrosSinCelula() {
    late StreamController<int> controller;
    StreamSubscription? subMiembros;
    StreamSubscription? subGrupos;

    List<QueryDocumentSnapshot<Map<String, dynamic>>>? ultimosMiembros;
    List<QueryDocumentSnapshot<Map<String, dynamic>>>? ultimosGrupos;

    void recalcular() {
      if (ultimosMiembros == null || ultimosGrupos == null) return;
      final Set<String> miembrosEnGrupos = {};
      for (final g in ultimosGrupos!) {
        final data = g.data();
        final miembros = data['miembrosIds'] as List?;
        if (miembros != null) {
          miembrosEnGrupos.addAll(miembros.map((e) => e.toString()));
        }
        final lideresC = data['lideresCedulaIds'] as List?;
        if (lideresC != null) {
          miembrosEnGrupos.addAll(lideresC.map((e) => e.toString()));
        }
        final lideresL = data['lideresLineaIds'] as List?;
        if (lideresL != null) {
          miembrosEnGrupos.addAll(lideresL.map((e) => e.toString()));
        }
      }

      int count = 0;
      for (final d in ultimosMiembros!) {
        final data = d.data();
        if (data['esLider'] == true) continue; // Excluir líderes
        final redes = data['redesIds'] as List?;
        final red = data['red'] as String?;
        final tieneRed = (redes != null && redes.isNotEmpty) ||
            (red != null && red.isNotEmpty);

        if (tieneRed && !miembrosEnGrupos.contains(d.id)) {
          count++;
        }
      }
      if (!controller.isClosed) {
        controller.add(count);
      }
    }

    controller = StreamController<int>.broadcast(
      onListen: () {
        subMiembros = _db
            .collection('iglesias')
            .doc(iglesiaId)
            .collection('miembros')
            .snapshots()
            .listen((s) {
          ultimosMiembros = s.docs;
          recalcular();
        });
        subGrupos = _db
            .collection('iglesias')
            .doc(iglesiaId)
            .collection('grupos')
            .snapshots()
            .listen((s) {
          ultimosGrupos = s.docs;
          recalcular();
        });
      },
      onCancel: () {
        subMiembros?.cancel();
        subGrupos?.cancel();
      },
    );

    return controller.stream;
  }

  Future<Map<String, String>> _obtenerDatosAuditoria() async {
    final user = _auth.currentUser;
    if (user == null) return {'id': '', 'nombre': 'Administrador'};
    String nombre = user.displayName ?? '';
    if (nombre.trim().isEmpty) {
      try {
        final doc = await _db.collection('usuarios').doc(user.uid).get();
        if (doc.exists) {
          nombre = doc.data()?['nombreCompleto'] ?? '';
        }
      } catch (_) {}
    }
    if (nombre.trim().isEmpty) {
      nombre = user.email?.split('@').first ?? 'Administrador';
    }
    if (nombre.length > 22) {
      nombre = '${nombre.substring(0, 20)}...';
    }
    return {
      'id': user.uid,
      'nombre': nombre,
    };
  }

  // ---- MIEMBROS ----
  Future<String?> agregarMiembro(Miembro miembro) async {
    try {
      final auditoria = await _obtenerDatosAuditoria();
      final mapa = miembro.toMap();
      mapa['ultimoEditorId'] = auditoria['id'];
      mapa['ultimoEditorNombre'] = auditoria['nombre'];
      mapa['fechaUltimaModificacion'] = DateTime.now();

      final doc = await _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('miembros')
          .add(mapa);
      await _sincronizarRedesDeMiembro(
        miembroId: doc.id,
        nombreCompleto: miembro.nombreCompleto,
        redesNuevasIds: miembro.redesIds,
        esLiderNuevo: miembro.esLider,
      );
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Stream<List<Miembro>> getMiembros() {
    return _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('miembros')
        .orderBy('fechaRegistro', descending: true)
        .snapshots()
        .map((s) => s.docs
            .map((d) => Miembro.fromMap(d.id, d.data()))
            .toList());
  }

  Future<Miembro?> getMiembroPorId(String miembroId) async {
    try {
      final doc = await _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('miembros')
          .doc(miembroId)
          .get();
      if (doc.exists && doc.data() != null) {
        return Miembro.fromMap(doc.id, doc.data()!);
      }
    } catch (_) {}
    return null;
  }

  Future<void> eliminarMiembro(String miembroId) async {
    final ref = _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('miembros')
        .doc(miembroId);
    final anteriorSnap = await ref.get();
    final anterior = anteriorSnap.exists
        ? Miembro.fromMap(miembroId, anteriorSnap.data()!)
        : null;

    await ref.delete();

    // Si pertenecía a alguna red, hay que sacarlo de ahí también,
    // si no la red se queda mostrando un líder o miembro que ya no existe.
    if (anterior != null && anterior.redesIds.isNotEmpty) {
      await _sincronizarRedesDeMiembro(
        miembroId: miembroId,
        nombreCompleto: anterior.nombreCompleto,
        redesNuevasIds: const [],
        esLiderNuevo: false,
        redesAnterioresIds: anterior.redesIds,
      );
    }
  }

  Future<void> actualizarMiembro(
      String miembroId, Miembro miembro) async {
    final ref = _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('miembros')
        .doc(miembroId);

    // Se lee el estado anterior ANTES de sobreescribir, para saber de qué
    // redes hay que quitarlo (si cambió de red) o si dejó de ser líder.
    final anteriorSnap = await ref.get();
    final redesAnterioresIds = anteriorSnap.exists
        ? List<String>.from(anteriorSnap.data()!['redesIds'] ?? [])
        : <String>[];

    final auditoria = await _obtenerDatosAuditoria();
    final mapa = miembro.toMap();
    mapa['ultimoEditorId'] = auditoria['id'];
    mapa['ultimoEditorNombre'] = auditoria['nombre'];
    mapa['fechaUltimaModificacion'] = DateTime.now();

    await ref.update(mapa);

    await _sincronizarRedesDeMiembro(
      miembroId: miembroId,
      nombreCompleto: miembro.nombreCompleto,
      redesNuevasIds: miembro.redesIds,
      esLiderNuevo: miembro.esLider,
      redesAnterioresIds: redesAnterioresIds,
    );
  }

  /// Vincula una ficha de Miembro con una cuenta digital de la aplicación (UsuarioIglesia)
  Future<String?> vincularMiembroConUsuario({
    required String miembroId,
    required String usuarioUid,
    required String rolId,
    required String rolNombre,
    required int nivelRol,
  }) async {
    try {
      // 1. Actualizar el documento de miembro
      await _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('miembros')
          .doc(miembroId)
          .update({
        'usuarioUid': usuarioUid,
        'rolId': rolId,
        'rolNombre': rolNombre,
        'nivelRol': nivelRol,
        'fechaUltimaModificacion': DateTime.now(),
      });

      // 2. Asociar el miembroId al documento del usuario en la iglesia
      await _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('usuarios')
          .doc(usuarioUid)
          .update({
        'miembroId': miembroId,
      });

      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Desvincula una ficha de Miembro de su cuenta digital en la app
  Future<String?> desvincularMiembroDeUsuario({
    required String miembroId,
    String? usuarioUid,
  }) async {
    try {
      await _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('miembros')
          .doc(miembroId)
          .update({
        'usuarioUid': null,
        'rolId': null,
        'rolNombre': null,
        'nivelRol': null,
        'fechaUltimaModificacion': DateTime.now(),
      });

      if (usuarioUid != null && usuarioUid.isNotEmpty) {
        await _db
            .collection('iglesias')
            .doc(iglesiaId)
            .collection('usuarios')
            .doc(usuarioUid)
            .update({
          'miembroId': null,
        });
      }

      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Obtiene los usuarios de la iglesia que aún no tienen una ficha de Miembro vinculada
  Stream<List<UsuarioIglesia>> getUsuariosSinVincular() {
    return _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('usuarios')
        .snapshots()
        .map((s) => s.docs
            .map((d) => UsuarioIglesia.fromMap(d.data()))
            .where((u) => u.miembroId == null || u.miembroId!.isEmpty)
            .toList());
  }

  /// Mantiene sincronizados los arreglos `lideresIds`/`miembrosIds` de cada
  /// Red con lo que el perfil del Miembro dice. Esta es la ÚNICA fuente de
  /// verdad para esos arreglos cuando el cambio viene desde la sección de
  /// Miembros: si el miembro es líder aparece en `lideresIds` de sus redes,
  /// si es creyente aparece en `miembrosIds`, y si se le quita una red (o
  /// se elimina el miembro) se le retira de los arreglos de esa red.
  Future<void> _sincronizarRedesDeMiembro({
    required String miembroId,
    required String nombreCompleto,
    required List<String> redesNuevasIds,
    required bool esLiderNuevo,
    List<String> redesAnterioresIds = const [],
  }) async {
    final coleccionRedes =
        _db.collection('iglesias').doc(iglesiaId).collection('redes');

    // Redes a las que pertenecía y ya no pertenece: se le retira por completo.
    final redesAQuitar =
        redesAnterioresIds.where((id) => !redesNuevasIds.contains(id));
    for (final redId in redesAQuitar) {
      try {
        await coleccionRedes.doc(redId).update({
          'lideresIds': FieldValue.arrayRemove([miembroId]),
          'lideresNombres': FieldValue.arrayRemove([nombreCompleto]),
          'miembrosIds': FieldValue.arrayRemove([miembroId]),
          'miembrosNombres': FieldValue.arrayRemove([nombreCompleto]),
        });
      } catch (_) {
        // La red pudo haber sido eliminada mientras tanto; se ignora.
      }
    }

    // Redes a las que sigue o queda asignado ahora: se asegura que esté en
    // el arreglo correcto (líder o creyente) y no en el otro.
    for (final redId in redesNuevasIds) {
      try {
        if (esLiderNuevo) {
          await coleccionRedes.doc(redId).update({
            'lideresIds': FieldValue.arrayUnion([miembroId]),
            'lideresNombres': FieldValue.arrayUnion([nombreCompleto]),
            'miembrosIds': FieldValue.arrayRemove([miembroId]),
            'miembrosNombres': FieldValue.arrayRemove([nombreCompleto]),
          });
        } else {
          await coleccionRedes.doc(redId).update({
            'miembrosIds': FieldValue.arrayUnion([miembroId]),
            'miembrosNombres': FieldValue.arrayUnion([nombreCompleto]),
            'lideresIds': FieldValue.arrayRemove([miembroId]),
            'lideresNombres': FieldValue.arrayRemove([nombreCompleto]),
          });
        }
      } catch (_) {
        // La red pudo haber sido eliminada mientras tanto; se ignora.
      }
    }
  }

  // ---- IMPORTACIÓN MASIVA DE MIEMBROS ----
  /// Lee assets/data/base_sinai_perfiles.json y sube cada persona como
  /// Miembro, usando el id original (sinai-0001, etc.) como id del
  /// documento en Firestore. Si se corre más de una vez, sobreescribe
  /// en vez de duplicar. Devuelve la cantidad de miembros importados.
  Future<int> importarMiembrosDesdeJson() async {
    final texto = await rootBundle
        .loadString('assets/data/base_sinai_perfiles.json');
    final data = jsonDecode(texto) as Map<String, dynamic>;
    final lista = (data['miembros'] as List).cast<Map<String, dynamic>>();

    String cap(String? s) {
      if (s == null || s.trim().isEmpty) return '';
      return s[0].toUpperCase() + s.substring(1).toLowerCase();
    }

    final coleccion = _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('miembros');

    const tamanoLote = 400; // límite de Firestore es 500 por batch
    var importados = 0;

    for (var i = 0; i < lista.length; i += tamanoLote) {
      final batch = _db.batch();
      final trozo = lista.skip(i).take(tamanoLote);

      for (final m in trozo) {
        final idOriginal = m['id'] as String? ?? '';
        if (idOriginal.isEmpty) continue;

        final miembro = Miembro(
          nombreCompleto: m['nombre_completo'] ?? '',
          cedula: m['cedula']?.toString() ?? '',
          email: m['correo_electronico']?.toString() ?? '',
          telefono: m['telefono']?.toString() ?? '',
          direccion: m['direccion']?.toString() ?? '',
          genero: cap(m['genero']).isEmpty
              ? 'Masculino'
              : cap(m['genero']),
          estadoCivil: cap(m['estado_civil']).isEmpty
              ? 'Soltero'
              : cap(m['estado_civil']),
          bautizado: m['bautizado'] == true,
          ministerios: (m['ministerios'] as List?)
                  ?.map((e) => e.toString())
                  .toList() ??
              [],
          trabaja: m['trabaja_actualmente'] == true,
          profesion: m['profesion']?.toString() ?? '',
          lugarTrabajo: m['lugar_de_trabajo']?.toString() ?? '',
          estado: (m['estado_iglesia']?.toString().toLowerCase() ==
                  'inactivo')
              ? 'Inactivo'
              : 'Activo',
          fechaIngreso: DateTime.now(),
          notas: m['observacion']?.toString() ?? '',
          esLider: m['es_lider'] == true,
          rolLider: m['tipo_lider']?.toString() ?? '',
          fechaRegistro: DateTime.now(),
        );

        batch.set(coleccion.doc(idOriginal), miembro.toMap());
        importados++;
      }

      await batch.commit();
    }

    return importados;
  }

  /// Asigna una red a varios miembros a la vez (se agrega a las que
  /// ya tenían, no las reemplaza), usando un batch para que sea rápido.
  Future<void> asignarRedAMiembros({
    required List<String> miembrosIds,
    required String redId,
    required String redNombre,
  }) async {
    final coleccion = _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('miembros');
    final batch = _db.batch();
    for (final id in miembrosIds) {
      batch.update(coleccion.doc(id), {
        'redesIds': FieldValue.arrayUnion([redId]),
        'redesNombres': FieldValue.arrayUnion([redNombre]),
      });
    }
    await batch.commit();
  }

  // ---- GRUPOS ----
  Stream<List<Grupo>> getGrupos() {
    return _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('grupos')
        .orderBy('fechaCreacion', descending: true)
        .snapshots()
        .map((s) => s.docs
            .map((d) => Grupo.fromMap(d.id, d.data()))
            .toList());
  }

  Future<String?> agregarGrupo(Grupo grupo) async {
    try {
      final auditoria = await _obtenerDatosAuditoria();
      final mapa = grupo.toMap();
      mapa['ultimoEditorId'] = auditoria['id'];
      mapa['ultimoEditorNombre'] = auditoria['nombre'];
      mapa['fechaUltimaModificacion'] = DateTime.now();

      await _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('grupos')
          .add(mapa);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> eliminarGrupo(String grupoId) async {
    await _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('grupos')
        .doc(grupoId)
        .delete();
  }

  Future<void> actualizarGrupo(String grupoId, Grupo grupo) async {
    final auditoria = await _obtenerDatosAuditoria();
    final mapa = grupo.toMap();
    mapa['ultimoEditorId'] = auditoria['id'];
    mapa['ultimoEditorNombre'] = auditoria['nombre'];
    mapa['fechaUltimaModificacion'] = DateTime.now();

    await _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('grupos')
        .doc(grupoId)
        .update(mapa);
  }

  // ---- ACADEMIA ----
  Stream<List<NivelAcademia>> getNiveles() {
    return _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('academia')
        .orderBy('fechaCreacion')
        .snapshots()
        .map((s) => s.docs
            .map((d) => NivelAcademia.fromMap(d.id, d.data()))
            .toList());
  }

  Future<String?> agregarNivel(NivelAcademia nivel) async {
    try {
      await _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('academia')
          .add(nivel.toMap());
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> actualizarNivel(
      String nivelId, NivelAcademia nivel) async {
    await _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('academia')
        .doc(nivelId)
        .update(nivel.toMap());
  }

  Future<void> eliminarNivel(String nivelId) async {
    await _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('academia')
        .doc(nivelId)
        .delete();
  }

  Stream<List<Sesion>> getSesiones(String nivelId) {
    return _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('academia')
        .doc(nivelId)
        .collection('sesiones')
        .orderBy('fecha', descending: true)
        .snapshots()
        .map((s) => s.docs
            .map((d) => Sesion.fromMap(d.id, d.data()))
            .toList());
  }

  Future<String?> agregarSesion(
      String nivelId, Sesion sesion) async {
    try {
      await _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('academia')
          .doc(nivelId)
          .collection('sesiones')
          .add(sesion.toMap());
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // ---- EVALUACIONES Y CALIFICACIONES DE ACADEMIA ----

  Stream<List<EvaluacionAcademia>> getEvaluaciones(String nivelId) {
    return _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('academia')
        .doc(nivelId)
        .collection('evaluaciones')
        .orderBy('fechaEntrega', descending: false)
        .snapshots()
        .map((s) => s.docs
            .map((d) => EvaluacionAcademia.fromMap(d.id, d.data()))
            .toList());
  }

  Future<String?> agregarEvaluacion(
      String nivelId, EvaluacionAcademia evaluacion) async {
    try {
      final doc = await _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('academia')
          .doc(nivelId)
          .collection('evaluaciones')
          .add(evaluacion.toMap());
      return doc.id;
    } catch (e) {
      return null;
    }
  }

  Future<void> actualizarEvaluacion(
      String nivelId, String evaluacionId, EvaluacionAcademia evaluacion) async {
    await _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('academia')
        .doc(nivelId)
        .collection('evaluaciones')
        .doc(evaluacionId)
        .update(evaluacion.toMap());
  }

  Future<void> eliminarEvaluacion(String nivelId, String evaluacionId) async {
    await _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('academia')
        .doc(nivelId)
        .collection('evaluaciones')
        .doc(evaluacionId)
        .delete();
  }

  Stream<List<CalificacionAlumno>> getCalificacionesEvaluacion(
      String nivelId, String evaluacionId) {
    return _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('academia')
        .doc(nivelId)
        .collection('evaluaciones')
        .doc(evaluacionId)
        .collection('calificaciones')
        .snapshots()
        .map((s) => s.docs
            .map((d) => CalificacionAlumno.fromMap(d.id, d.data()))
            .toList());
  }

  Future<void> guardarCalificacionesLote(
      String nivelId,
      String evaluacionId,
      List<CalificacionAlumno> calificaciones) async {
    final batch = _db.batch();
    for (final c in calificaciones) {
      final ref = _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('academia')
          .doc(nivelId)
          .collection('evaluaciones')
          .doc(evaluacionId)
          .collection('calificaciones')
          .doc(c.alumnoId);
      batch.set(ref, c.toMap(), SetOptions(merge: true));
    }
    await batch.commit();
  }

  /// Promueve o gradúa a un alumno de un nivel al siguiente
  Future<void> promoverAlumnoNivel({
    required String nivelOrigenId,
    required String nivelOrigenNombre,
    required String? nivelDestinoId,
    required String? nivelDestinoNombre,
    required String alumnoId,
    required String alumnoNombre,
    required double promedioFinal,
    required double porcentajeAsistencia,
    required String promovidoPorId,
    required String promovidoPorNombre,
    String? notas,
  }) async {
    final batch = _db.batch();

    // 1. Quitar alumno del nivel de origen
    final origenRef = _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('academia')
        .doc(nivelOrigenId);
    batch.update(origenRef, {
      'alumnosIds': FieldValue.arrayRemove([alumnoId]),
      'alumnosNombres': FieldValue.arrayRemove([alumnoNombre]),
    });

    // 2. Si hay nivel de destino, agregar alumno
    if (nivelDestinoId != null && nivelDestinoId.isNotEmpty) {
      final destinoRef = _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('academia')
          .doc(nivelDestinoId);
      batch.update(destinoRef, {
        'alumnosIds': FieldValue.arrayUnion([alumnoId]),
        'alumnosNombres': FieldValue.arrayUnion([alumnoNombre]),
      });
    }

    // 3. Registrar el avance en el histórico de la iglesia
    final avance = RegistroAvanceAlumno(
      alumnoId: alumnoId,
      alumnoNombre: alumnoNombre,
      nivelOrigenId: nivelOrigenId,
      nivelOrigenNombre: nivelOrigenNombre,
      nivelDestinoId: nivelDestinoId,
      nivelDestinoNombre: nivelDestinoNombre,
      promedioFinal: promedioFinal,
      porcentajeAsistencia: porcentajeAsistencia,
      aprobado: true,
      fechaPromocion: DateTime.now(),
      promovidoPorId: promovidoPorId,
      promovidoPorNombre: promovidoPorNombre,
      notas: notas ?? '',
    );

    final avanceRef = _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('academia_avances')
        .doc();
    batch.set(avanceRef, avance.toMap());

    await batch.commit();
  }

  Stream<List<RegistroAvanceAlumno>> getHistorialAvancesAlumno(String alumnoId) {
    return _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('academia_avances')
        .where('alumnoId', isEqualTo: alumnoId)
        .orderBy('fechaPromocion', descending: true)
        .snapshots()
        .map((s) => s.docs
            .map((d) => RegistroAvanceAlumno.fromMap(d.id, d.data()))
            .toList());
  }

  /// Inicializa los 4 niveles canónicos de la Academia si aún no existen
  Future<void> inicializarNivelesCanonicos() async {
    final existentes = await _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('academia')
        .get();

    if (existentes.docs.isNotEmpty) return;

    final batch = _db.batch();
    final niveles = [
      NivelAcademia(
        nombre: 'Nivel I: Fundamentos',
        descripcion: 'Fundamentos de la fe, doctrina básica y vida en Cristo.',
        profesoresIds: [],
        profesoresNombres: [],
        alumnosIds: [],
        alumnosNombres: [],
        fechaCreacion: DateTime.now(),
        numeroNivel: 1,
        notaMinimaAprobatoria: 14.0,
        porcentajeAsistenciaMinimo: 75,
      ),
      NivelAcademia(
        nombre: 'Nivel II: Carácter y Discipulado',
        descripcion: 'Formación del carácter cristiano, mayordomía y santidad.',
        profesoresIds: [],
        profesoresNombres: [],
        alumnosIds: [],
        alumnosNombres: [],
        fechaCreacion: DateTime.now().add(const Duration(seconds: 1)),
        numeroNivel: 2,
        notaMinimaAprobatoria: 14.0,
        porcentajeAsistenciaMinimo: 75,
      ),
      NivelAcademia(
        nombre: 'Nivel III: Liderazgo y Ministerio',
        descripcion: 'Principios de liderazgo bíblico, dones y servicio ministerial.',
        profesoresIds: [],
        profesoresNombres: [],
        alumnosIds: [],
        alumnosNombres: [],
        fechaCreacion: DateTime.now().add(const Duration(seconds: 2)),
        numeroNivel: 3,
        notaMinimaAprobatoria: 14.0,
        porcentajeAsistenciaMinimo: 75,
      ),
      NivelAcademia(
        nombre: 'Nivel IV: Multiplicación Celular',
        descripcion: 'Evangelismo, plantación de células y mentoría pastoral.',
        profesoresIds: [],
        profesoresNombres: [],
        alumnosIds: [],
        alumnosNombres: [],
        fechaCreacion: DateTime.now().add(const Duration(seconds: 3)),
        numeroNivel: 4,
        notaMinimaAprobatoria: 14.0,
        porcentajeAsistenciaMinimo: 80,
      ),
    ];

    for (final n in niveles) {
      final docRef = _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('academia')
          .doc();
      batch.set(docRef, n.toMap());
    }

    await batch.commit();
  }

  /// Actualiza el estado de integración pastoral de un miembro
  Future<void> actualizarEstadoIntegracion({
    required String miembroId,
    required String nuevoEstado,
  }) async {
    final auditoria = await _obtenerDatosAuditoria();
    await _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('miembros')
        .doc(miembroId)
        .update({
      'estadoIntegracion': nuevoEstado,
      'ultimoEditorId': auditoria['id'],
      'ultimoEditorNombre': auditoria['nombre'],
      'fechaUltimaModificacion': DateTime.now(),
    });
  }

  /// Añade una nota pastoral confidencial al expediente
  Future<void> agregarNotaPastoral({
    required String miembroId,
    required String nota,
    required String autorNombre,
  }) async {
    final ahora = DateTime.now();
    final fechaStr = '${ahora.day.toString().padLeft(2, "0")}/${ahora.month.toString().padLeft(2, "0")}/${ahora.year} ${ahora.hour.toString().padLeft(2, "0")}:${ahora.minute.toString().padLeft(2, "0")}';
    final textoNota = '[$fechaStr · $autorNombre]: $nota';

    final ref = _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('miembros')
        .doc(miembroId);

    final snap = await ref.get();
    final notasPrevias = (snap.data()?['notas'] ?? '').toString();
    final notasActualizadas = notasPrevias.isEmpty
        ? textoNota
        : '$textoNota\n\n$notasPrevias';

    final auditoria = await _obtenerDatosAuditoria();
    await ref.update({
      'notas': notasActualizadas,
      'ultimoEditorId': auditoria['id'],
      'ultimoEditorNombre': auditoria['nombre'],
      'fechaUltimaModificacion': DateTime.now(),
    });
  }

  // ---- REDES ----
  Stream<List<Red>> getRedes() {
    return _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('redes')
        .orderBy('fechaCreacion')
        .snapshots()
        .map((s) => s.docs
            .map((d) => Red.fromMap(d.id, d.data()))
            .toList());
  }

  /// Devuelve el ID del documento de la nueva red si se creó con éxito,
  /// o null si algo falló. (Antes devolvía null en éxito y el mensaje de
  /// error en caso de falla; se cambió para poder seleccionar la red
  /// recién creada automáticamente justo después de crearla desde el
  /// formulario de Grupos.)
  Future<String?> agregarRed(Red red) async {
    try {
      final doc = await _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('redes')
          .add(red.toMap());
      await _sincronizarMiembrosDeRed(
        redId: doc.id,
        redNombre: red.nombre,
        lideresIdsNuevos: red.lideresIds,
        miembrosIdsNuevos: red.miembrosIds,
      );
      return doc.id;
    } catch (e) {
      return null;
    }
  }

  Future<void> actualizarRed(String redId, Red red) async {
    final ref = _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('redes')
        .doc(redId);

    final anteriorSnap = await ref.get();
    final anterior =
        anteriorSnap.exists ? Red.fromMap(redId, anteriorSnap.data()!) : null;

    await ref.update(red.toMap());

    await _sincronizarMiembrosDeRed(
      redId: redId,
      redNombre: red.nombre,
      lideresIdsNuevos: red.lideresIds,
      miembrosIdsNuevos: red.miembrosIds,
      lideresIdsAnteriores: anterior?.lideresIds ?? const [],
      miembrosIdsAnteriores: anterior?.miembrosIds ?? const [],
    );
  }

  Future<void> eliminarRed(String redId) async {
    final ref = _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('redes')
        .doc(redId);

    final anteriorSnap = await ref.get();
    final anterior =
        anteriorSnap.exists ? Red.fromMap(redId, anteriorSnap.data()!) : null;

    await ref.delete();

    // Si no se limpia, los miembros que pertenecían a esta red quedan con
    // una referencia a una red que ya no existe (redesIds/redesNombres
    // desactualizados).
    if (anterior != null) {
      await _sincronizarMiembrosDeRed(
        redId: redId,
        redNombre: anterior.nombre,
        lideresIdsNuevos: const [],
        miembrosIdsNuevos: const [],
        lideresIdsAnteriores: anterior.lideresIds,
        miembrosIdsAnteriores: anterior.miembrosIds,
      );
    }
  }

  /// Contraparte de [_sincronizarRedesDeMiembro]: cuando la Red se edita
  /// directamente desde la sección de Redes (por ejemplo, se le agrega o
  /// quita un líder desde ahí), se refleja el cambio en el perfil de cada
  /// Miembro afectado para que ambas pantallas queden consistentes.
  Future<void> _sincronizarMiembrosDeRed({
    required String redId,
    required String redNombre,
    required List<String> lideresIdsNuevos,
    required List<String> miembrosIdsNuevos,
    List<String> lideresIdsAnteriores = const [],
    List<String> miembrosIdsAnteriores = const [],
  }) async {
    final coleccionMiembros =
        _db.collection('iglesias').doc(iglesiaId).collection('miembros');

    final antes = {...lideresIdsAnteriores, ...miembrosIdsAnteriores};
    final ahora = {...lideresIdsNuevos, ...miembrosIdsNuevos};

    final aQuitar = antes.difference(ahora);
    for (final miembroId in aQuitar) {
      try {
        await coleccionMiembros.doc(miembroId).update({
          'redesIds': FieldValue.arrayRemove([redId]),
          'redesNombres': FieldValue.arrayRemove([redNombre]),
        });
      } catch (_) {
        // El miembro pudo haber sido eliminado mientras tanto; se ignora.
      }
    }

    for (final miembroId in ahora) {
      try {
        await coleccionMiembros.doc(miembroId).update({
          'redesIds': FieldValue.arrayUnion([redId]),
          'redesNombres': FieldValue.arrayUnion([redNombre]),
        });
      } catch (_) {
        // El miembro pudo haber sido eliminado mientras tanto; se ignora.
      }
    }
  }

  // ---- SOLICITUDES DE ELIMINACIÓN ----
  Future<String?> crearSolicitudEliminacion(
      SolicitudEliminacion solicitud) async {
    try {
      await _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('solicitudes_eliminacion')
          .add(solicitud.toMap());
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Stream<List<SolicitudEliminacion>> getSolicitudesEliminacionPendientes() {
    return _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('solicitudes_eliminacion')
        .where('estado', isEqualTo: 'pendiente')
        .snapshots()
        .map((s) {
      final lista = s.docs
          .map((d) => SolicitudEliminacion.fromMap(d.id, d.data()))
          .toList();
      lista.sort((a, b) => b.fechaSolicitud.compareTo(a.fechaSolicitud));
      return lista;
    });
  }

  Stream<int> contarSolicitudesPendientes() {
    return _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('solicitudes_eliminacion')
        .where('estado', isEqualTo: 'pendiente')
        .snapshots()
        .map((s) => s.docs.length);
  }

  Future<bool> tieneSolicitudPendiente(String elementoId) async {
    try {
      final snap = await _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('solicitudes_eliminacion')
          .where('elementoId', isEqualTo: elementoId)
          .where('estado', isEqualTo: 'pendiente')
          .limit(1)
          .get();
      return snap.docs.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<String?> aprobarSolicitudEliminacion({
    required SolicitudEliminacion solicitud,
    required String resolutorId,
    required String resolutorNombre,
  }) async {
    try {
      // 1. Ejecutar la eliminación real según el tipo
      if (solicitud.tipoElemento == 'miembro') {
        await eliminarMiembro(solicitud.elementoId);
      } else if (solicitud.tipoElemento == 'grupo') {
        await eliminarGrupo(solicitud.elementoId);
      }

      // 2. Marcar la solicitud como aprobada
      if (solicitud.id != null) {
        await _db
            .collection('iglesias')
            .doc(iglesiaId)
            .collection('solicitudes_eliminacion')
            .doc(solicitud.id)
            .update({
          'estado': 'aprobada',
          'resolutorId': resolutorId,
          'resolutorNombre': resolutorNombre,
          'fechaResolucion': DateTime.now(),
        });
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> rechazarSolicitudEliminacion({
    required String solicitudId,
    required String resolutorId,
    required String resolutorNombre,
    required String motivoRechazo,
  }) async {
    try {
      await _db
          .collection('iglesias')
          .doc(iglesiaId)
          .collection('solicitudes_eliminacion')
          .doc(solicitudId)
          .update({
        'estado': 'rechazada',
        'resolutorId': resolutorId,
        'resolutorNombre': resolutorNombre,
        'fechaResolucion': DateTime.now(),
        'motivoRechazo': motivoRechazo,
      });
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // ---- CUMPLEAÑOS ----
  /// Obtiene los miembros que cumplen años hoy, mañana o en 2 días.
  /// Se puede filtrar por grupoId o redesIds según el rol del usuario conectado.
  Stream<List<Miembro>> getCumpleanerosProximos({
    String? grupoId,
    List<String>? redesIds,
    bool filtrarPorGrupo = false,
    bool filtrarPorRedes = false,
  }) {
    return _db
        .collection('iglesias')
        .doc(iglesiaId)
        .collection('miembros')
        .snapshots()
        .map((s) {
      final miembros = s.docs
          .map((d) => Miembro.fromMap(d.id, d.data()))
          .where((m) {
        if (m.estado == 'Inactivo' || m.fechaNacimiento == null) {
          return false;
        }

        // Filtro por grupo si aplica (Líder de Célula)
        if (filtrarPorGrupo && grupoId != null && grupoId.isNotEmpty) {
          if (m.grupoId != grupoId) return false;
        }

        // Filtro por redes si aplica (Líder de Línea)
        if (filtrarPorRedes && redesIds != null && redesIds.isNotEmpty) {
          final tieneRedEnComun =
              m.redesIds.any((r) => redesIds.contains(r));
          if (!tieneRedEnComun) return false;
        }

        return m.tieneCumpleanosProximo;
      }).toList();

      // Ordenar: primero los de hoy (dias == 0), luego mañana (1), luego en 2 días (2)
      miembros.sort((a, b) {
        final diasA = a.diasParaCumpleanos ?? 99;
        final diasB = b.diasParaCumpleanos ?? 99;
        if (diasA != diasB) return diasA.compareTo(diasB);
        return a.nombreCompleto.compareTo(b.nombreCompleto);
      });

      return miembros;
    });
  }

  // =========================================================================
  // MOTOR UNIVERSAL DE ASISTENCIAS Y REPORTES JERÁRQUICOS (FASE 2)
  // =========================================================================

  CollectionReference get _reportesRef =>
      _db.collection('iglesias').doc(iglesiaId).collection('reportes_reuniones');

  CollectionReference get _asistenciasMiembrosRef =>
      _db.collection('iglesias').doc(iglesiaId).collection('asistencias_miembros');

  /// Crea un nuevo reporte de reunión e indexa las asistencias individuales
  Future<String?> crearReporteReunion(ReporteReunion reporte) async {
    try {
      final docRef = _reportesRef.doc();
      final batch = _db.batch();

      // 1. Guardar documento principal del reporte
      batch.set(docRef, reporte.toMap());

      // 2. Indexar asistencias por cada miembro para consultas históricas y gráficas
      for (final a in reporte.asistencias) {
        if (a.miembroId.isEmpty) continue;
        final asisDocId = '${docRef.id}_${a.miembroId}';
        final asisDocRef = _asistenciasMiembrosRef.doc(asisDocId);

        final registro = RegistroAsistenciaPersona(
          id: asisDocId,
          miembroId: a.miembroId,
          reporteId: docRef.id,
          tipoReunion: reporte.tipo,
          fecha: reporte.fecha,
          estado: a.estado,
          grupoId: reporte.grupoId,
          grupoNombre: reporte.grupoNombre,
        );

        batch.set(asisDocRef, registro.toMap());
      }

      await batch.commit();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Actualiza un reporte existente y sincroniza los registros individuales
  Future<String?> actualizarReporteReunion(ReporteReunion reporte) async {
    if (reporte.id == null) return 'ID de reporte nulo';
    try {
      final docRef = _reportesRef.doc(reporte.id);
      final batch = _db.batch();

      batch.update(docRef, {
        ...reporte.toMap(),
        'fechaUltimaModificacion': Timestamp.now(),
      });

      // Actualizar o crear registros de asistencia de los miembros
      for (final a in reporte.asistencias) {
        if (a.miembroId.isEmpty) continue;
        final asisDocId = '${reporte.id}_${a.miembroId}';
        final asisDocRef = _asistenciasMiembrosRef.doc(asisDocId);

        final registro = RegistroAsistenciaPersona(
          id: asisDocId,
          miembroId: a.miembroId,
          reporteId: reporte.id!,
          tipoReunion: reporte.tipo,
          fecha: reporte.fecha,
          estado: a.estado,
          grupoId: reporte.grupoId,
          grupoNombre: reporte.grupoNombre,
        );

        batch.set(asisDocRef, registro.toMap());
      }

      await batch.commit();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Cambia el estado del reporte según el nivel en la cadena de mando
  /// (Líder de Línea verifica, Pastor/Líder Principal aprueba, o devuelve con observaciones)
  Future<String?> cambiarEstadoReporte({
    required String reporteId,
    required String nuevoEstado,
    required String revisorId,
    required String revisorNombre,
    String? notaRevision,
  }) async {
    try {
      final data = <String, dynamic>{
        'estado': nuevoEstado,
        'fechaUltimaModificacion': Timestamp.now(),
      };

      if (notaRevision != null) {
        data['notaRevision'] = notaRevision;
      }

      if (nuevoEstado == EstadoReporte.verificadoPorLinea) {
        data['verificadoPorId'] = revisorId;
        data['verificadoPorNombre'] = revisorNombre;
        data['fechaVerificacion'] = Timestamp.now();
      } else if (nuevoEstado == EstadoReporte.aprobadoPastoral) {
        data['aprobadoPorId'] = revisorId;
        data['aprobadoPorNombre'] = revisorNombre;
        data['fechaAprobacion'] = Timestamp.now();
      }

      await _reportesRef.doc(reporteId).update(data);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Elimina un reporte y sus registros asociados
  Future<String?> eliminarReporteReunion(String reporteId) async {
    try {
      final docRef = _reportesRef.doc(reporteId);
      final asisSnapshot = await _asistenciasMiembrosRef
          .where('reporteId', isEqualTo: reporteId)
          .get();

      final batch = _db.batch();
      batch.delete(docRef);
      for (final doc in asisSnapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Obtiene los reportes de reuniones con filtros opcionales de jerarquía
  Stream<List<ReporteReunion>> getReportesReuniones({
    String? grupoId,
    String? liderLineaId,
    String? tipo,
    String? estado,
  }) {
    Query query = _reportesRef.orderBy('fecha', descending: true);

    if (grupoId != null && grupoId.isNotEmpty) {
      query = query.where('grupoId', isEqualTo: grupoId);
    }
    if (liderLineaId != null && liderLineaId.isNotEmpty) {
      query = query.where('liderLineaId', isEqualTo: liderLineaId);
    }
    if (tipo != null && tipo.isNotEmpty) {
      query = query.where('tipo', isEqualTo: tipo);
    }
    if (estado != null && estado.isNotEmpty) {
      query = query.where('estado', isEqualTo: estado);
    }

    return query.snapshots().map((s) => s.docs
        .map((d) => ReporteReunion.fromMap(
            d.id, d.data() as Map<String, dynamic>))
        .toList());
  }

  /// Historial cronológico de asistencias de una persona específica
  Stream<List<RegistroAsistenciaPersona>> getHistorialAsistenciaMiembro(
      String miembroId) {
    return _asistenciasMiembrosRef
        .where('miembroId', isEqualTo: miembroId)
        .snapshots()
        .map((s) {
      final lista = s.docs
          .map((d) => RegistroAsistenciaPersona.fromMap(
              d.id, d.data() as Map<String, dynamic>))
          .toList();
      lista.sort((a, b) => b.fecha.compareTo(a.fecha));
      return lista;
    });
  }

  /// Métricas y datos para la gráfica de asistencia y semáforo de fidelidad
  Stream<ResumenAsistenciaMiembro> getResumenAsistenciaMiembro(
      String miembroId) {
    return getHistorialAsistenciaMiembro(miembroId)
        .map((registros) => ResumenAsistenciaMiembro.calcular(registros));
  }

  // ==========================================
  // MÓDULO DE EVENTOS, ENCUENTROS Y POSTULACIÓN CELULAR
  // ==========================================

  CollectionReference get _eventosRef =>
      _db.collection('iglesias').doc(iglesiaId).collection('eventos');

  CollectionReference _inscripcionesRef(String eventoId) =>
      _eventosRef.doc(eventoId).collection('inscripciones');

  CollectionReference _mesasRef(String eventoId) =>
      _eventosRef.doc(eventoId).collection('mesas');

  CollectionReference _servidoresRef(String eventoId) =>
      _eventosRef.doc(eventoId).collection('servidores');

  /// Genera un ID determinista para inscripciones de miembros registrados,
  /// evitando duplicados concurrentes sin afectar invitados externos ni registros previos.
  static String idInscripcionDeterminista(String personaId) =>
      'miembro_$personaId';

  /// Stream reactivo de eventos ordenados por fecha
  Stream<List<Evento>> getEventos({bool soloPublicados = false}) {
    Query query = _eventosRef.orderBy('fechaInicio', descending: false);
    if (soloPublicados) {
      query = query.where('estado', isEqualTo: EstadoEvento.publicado);
    }
    return query.snapshots().map((snapshot) => snapshot.docs
        .map((d) => Evento.fromMap(d.id, d.data() as Map<String, dynamic>))
        .toList());
  }

  /// Obtiene un evento por su ID
  Future<Evento?> getEventoPorId(String eventoId) async {
    final doc = await _eventosRef.doc(eventoId).get();
    if (!doc.exists || doc.data() == null) return null;
    return Evento.fromMap(doc.id, doc.data() as Map<String, dynamic>);
  }

  /// Crea un nuevo evento en Firestore
  Future<String> crearEvento(Evento evento) async {
    final doc = await _eventosRef.add(evento.toMap());
    return doc.id;
  }

  /// Actualiza los datos de un evento
  Future<void> actualizarEvento(Evento evento) async {
    if (evento.id == null) return;
    await _eventosRef.doc(evento.id).update(evento.toMap());
  }

  /// Elimina un evento y todas sus inscripciones, mesas y servidores asociados
  Future<void> eliminarEvento(String eventoId) async {
    final subDocs = await _inscripcionesRef(eventoId).get();
    final mesasDocs = await _mesasRef(eventoId).get();
    final servidoresDocs = await _servidoresRef(eventoId).get();
    final batch = _db.batch();
    for (final doc in subDocs.docs) {
      batch.delete(doc.reference);
    }
    for (final doc in mesasDocs.docs) {
      batch.delete(doc.reference);
    }
    for (final doc in servidoresDocs.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_eventosRef.doc(eventoId));
    await batch.commit();
  }

  /// Stream reactivo de inscripciones de un evento con filtros opcionales
  Stream<List<InscripcionEvento>> getInscripcionesEvento(
    String eventoId, {
    String? grupoId,
    String? liderResponsableId,
  }) {
    Query query = _inscripcionesRef(eventoId).orderBy('fechaInscripcion', descending: false);

    if (grupoId != null && grupoId.isNotEmpty) {
      query = query.where('grupoId', isEqualTo: grupoId);
    }
    if (liderResponsableId != null && liderResponsableId.isNotEmpty) {
      query = query.where('liderResponsableId', isEqualTo: liderResponsableId);
    }

    return query.snapshots().map((snapshot) => snapshot.docs
        .map((d) =>
            InscripcionEvento.fromMap(d.id, d.data() as Map<String, dynamic>))
        .toList());
  }

  /// Inscribe o postula a una persona (miembro o visita) a un evento.
  /// Para miembros con [personaId], usa un ID determinista y valida registros
  /// antiguos para impedir duplicados incluso ante envíos simultáneos.
  Future<String?> inscribirPersonaEvento(InscripcionEvento inscripcion) async {
    try {
      final personaId = inscripcion.personaId;
      if (personaId != null && personaId.isNotEmpty) {
        // 1. Verificar inscripciones antiguas con ID automático
        final existentes = await _inscripcionesRef(inscripcion.eventoId)
            .where('personaId', isEqualTo: personaId)
            .limit(1)
            .get();
        if (existentes.docs.isNotEmpty) {
          final data = existentes.docs.first.data() as Map<String, dynamic>;
          final resp = (data['d12Nombre'] ?? data['liderResponsableNombre'] ?? '').toString();
          return resp.isNotEmpty
              ? 'Ya agregada por $resp.'
              : 'Esta persona ya se encuentra inscrita en este evento.';
        }

        // 2. Creación atómica con ID determinista
        final docRef = _inscripcionesRef(inscripcion.eventoId)
            .doc(idInscripcionDeterminista(personaId));
        final yaExiste = await _db.runTransaction<String?>((tx) async {
          final snap = await tx.get(docRef);
          if (snap.exists) {
            final data = snap.data() as Map<String, dynamic>?;
            final resp = (data?['d12Nombre'] ?? data?['liderResponsableNombre'] ?? '').toString();
            return resp.isNotEmpty
                ? 'Ya agregada por $resp.'
                : 'Esta persona ya se encuentra inscrita en este evento.';
          }
          tx.set(docRef, inscripcion.toMap());
          return null;
        });
        if (yaExiste != null) return yaExiste;
      } else {
        // Invitados externos sin personaId conservan ID automático
        await _inscripcionesRef(inscripcion.eventoId).add(inscripcion.toMap());
      }

      await recalcularTotalesEvento(inscripcion.eventoId);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Actualiza el estado de postulación/confirmación y/o pago de una persona
  Future<void> actualizarEstadoInscripcion(
    String eventoId,
    String inscripcionId,
    String nuevoEstado, {
    String? nuevoEstadoPago,
    double? montoAbonado,
    String? notas,
  }) async {
    final Map<String, dynamic> updates = {'estado': nuevoEstado};

    if (nuevoEstado == EstadoInscripcion.confirmado) {
      updates['fechaConfirmacion'] = DateTime.now();
    }
    if (nuevoEstadoPago != null) {
      updates['estadoPago'] = nuevoEstadoPago;
    }
    if (montoAbonado != null) {
      updates['montoAbonado'] = montoAbonado;
    }
    if (notas != null) {
      updates['notas'] = notas;
    }

    await _inscripcionesRef(eventoId).doc(inscripcionId).update(updates);
    await recalcularTotalesEvento(eventoId);
  }

  /// Marca el check-in presencial el día del evento
  Future<void> registrarCheckIn(String eventoId, String inscripcionId) async {
    await _inscripcionesRef(eventoId).doc(inscripcionId).update({
      'estado': EstadoInscripcion.asistio,
      'fechaCheckIn': DateTime.now(),
    });
    await recalcularTotalesEvento(eventoId);
  }

  /// Elimina una inscripción de un evento (o cuando se descarta)
  Future<void> eliminarInscripcion(String eventoId, String inscripcionId) async {
    await _inscripcionesRef(eventoId).doc(inscripcionId).delete();
    await recalcularTotalesEvento(eventoId);
  }

  /// Recalcula los contadores consolidados del evento para consultas ultrarrápidas
  Future<void> recalcularTotalesEvento(String eventoId) async {
    try {
      final snapshot = await _inscripcionesRef(eventoId).get();
      int totalInscritos = snapshot.docs.length;
      int totalConfirmados = 0;
      int totalPagados = 0;
      double recaudacionTotal = 0.0;

      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final estado = data['estado'] as String? ?? '';
        final estadoPago = data['estadoPago'] as String? ?? '';
        final monto = (data['montoAbonado'] as num?)?.toDouble() ?? 0.0;

        if (estado == EstadoInscripcion.confirmado ||
            estado == EstadoInscripcion.asistio) {
          totalConfirmados++;
        }
        if (estadoPago == EstadoPago.pagado) {
          totalPagados++;
        }
        recaudacionTotal += monto;
      }

      await _eventosRef.doc(eventoId).update({
        'totalInscritos': totalInscritos,
        'totalConfirmados': totalConfirmados,
        'totalPagados': totalPagados,
        'recaudacionTotal': recaudacionTotal,
      });
    } catch (_) {
      // Ignora errores si el evento fue eliminado concurrentemente
    }
  }

  // ---- MESAS Y SERVIDORES DE EVENTOS ----

  Stream<List<MesaEvento>> getMesasEvento(String eventoId) {
    return _mesasRef(eventoId)
        .orderBy('numero')
        .snapshots()
        .map((s) => s.docs
            .map((d) => MesaEvento.fromMap(d.id, d.data() as Map<String, dynamic>))
            .toList());
  }

  Future<String> crearMesaEvento(MesaEvento mesa) async {
    final doc = await _mesasRef(mesa.eventoId).add(mesa.toMap());
    return doc.id;
  }

  Future<void> actualizarMesaEvento(MesaEvento mesa) async {
    if (mesa.id == null) return;
    await _mesasRef(mesa.eventoId).doc(mesa.id).update(mesa.toMap());
  }

  Future<void> eliminarMesaEvento(String eventoId, String mesaId) async {
    await _mesasRef(eventoId).doc(mesaId).delete();
  }

  Stream<List<ServidorEvento>> getServidoresEvento(String eventoId) {
    return _servidoresRef(eventoId)
        .orderBy('fechaAsignacion')
        .snapshots()
        .map((s) => s.docs
            .map((d) => ServidorEvento.fromMap(
                d.id, d.data() as Map<String, dynamic>))
            .toList());
  }

  Future<void> guardarServidorEvento(ServidorEvento servidor) async {
    await _servidoresRef(servidor.eventoId)
        .doc(servidor.miembroId)
        .set(servidor.toMap());
  }

  Future<void> eliminarServidorEvento(String eventoId, String miembroId) async {
    await _servidoresRef(eventoId).doc(miembroId).delete();
  }
}
