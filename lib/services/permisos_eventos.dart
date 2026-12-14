import 'package:firebase_auth/firebase_auth.dart';
import '../models/evento_model.dart';
import '../models/rol_model.dart';
import '../models/usuario_iglesia_model.dart';
import 'firestore_service.dart';
import 'roles_service.dart';

/// Servicio centralizado de autorización para el módulo de Eventos.
///
/// Obtiene los permisos reales desde `/iglesias/{iglesiaId}/usuarios/{uid}`
/// mediante [RolesService.getUsuarioActual], evitando consultar `/usuarios/{uid}`
/// donde no existen `nivelRol` ni `permisos`.
class PermisosEventos {
  final UsuarioIglesia? usuario;

  const PermisosEventos(this.usuario);

  /// Instancia vacía mientras se cargan los permisos o sin sesión.
  const PermisosEventos.vacio() : usuario = null;

  /// Carga los permisos del usuario conectado para la iglesia activa.
  static Future<PermisosEventos> cargar({
    RolesService? rolesService,
    String? iglesiaId,
  }) async {
    try {
      final idIglesia = iglesiaId ?? FirestoreService.iglesiaIdActual;
      if (idIglesia == null || idIglesia.isEmpty) {
        return const PermisosEventos.vacio();
      }
      final servicioRoles = rolesService ?? RolesService();
      final actual = await servicioRoles.getUsuarioActual(idIglesia);
      return PermisosEventos(actual);
    } catch (_) {
      return const PermisosEventos.vacio();
    }
  }

  /// UID de Firebase Auth del usuario actual.
  String get uidActual =>
      usuario?.uid ?? FirebaseAuth.instance.currentUser?.uid ?? '';

  /// Identificador efectivo de miembro en `/iglesias/{id}/miembros`,
  /// con respaldo al `uid` si la cuenta aún no tiene `miembroId` vinculado.
  String? get miembroIdEfectivo {
    final mId = usuario?.miembroId;
    if (mId != null && mId.isNotEmpty) return mId;
    final uid = usuario?.uid;
    return (uid != null && uid.isNotEmpty) ? uid : null;
  }

  int get nivelRol => usuario?.nivelRol ?? 99;

  bool get esSuperAdmin => usuario != null && usuario!.nivelRol == 1;
  bool get esPastoral => usuario != null && usuario!.nivelRol <= 2;
  bool get esLiderPrincipalOAdmin => usuario != null && usuario!.nivelRol <= 3;
  bool get esD12 => usuario != null && usuario!.nivelRol == 4;
  bool get esD72 => usuario != null && usuario!.nivelRol == 5;
  bool get esCreyente => usuario == null || usuario!.nivelRol >= 6;

  bool _tienePermisoAdminEventos() {
    if (usuario == null) return false;
    return usuario!.nivelRol <= 3 ||
        usuario!.tienePermiso(Permiso.controlTotal) ||
        usuario!.tienePermiso(Permiso.editarEventos);
  }

  bool _esEncargadoEvento(Evento evento) {
    if (usuario == null) return false;
    final uid = usuario!.uid;
    final mId = usuario!.miembroId;
    return evento.lideresEncargadosIds.contains(uid) ||
        (mId != null &&
            mId.isNotEmpty &&
            evento.lideresEncargadosIds.contains(mId));
  }

  /// SuperAdmin (1), Pastoral (2), Líder Principal (3) o roles con permiso `editar_eventos`.
  /// D12 (4), D72 (5) y Creyente (6/99) NO tienen permisos administrativos.
  bool puedeCrearEvento() => _tienePermisoAdminEventos();

  bool puedeEditarEvento(Evento evento) {
    if (usuario == null) return false;
    return _tienePermisoAdminEventos() ||
        (evento.creadoPorId != null &&
            evento.creadoPorId!.isNotEmpty &&
            evento.creadoPorId == usuario!.uid) ||
        _esEncargadoEvento(evento);
  }

  bool puedePublicarEvento(Evento evento) => puedeEditarEvento(evento);

  bool puedeAgregarAsistente(Evento evento) {
    if (usuario == null) return false;
    if (puedeEditarEvento(evento)) return true;
    if (evento.modalidad == ModalidadAdmision.abierta &&
        evento.estado == EstadoEvento.publicado) {
      return true;
    }
    if (usuario!.nivelRol == 4) {
      return evento.d12PuedenAgregar;
    }
    return false;
  }

  bool puedeQuitarAsistente(Evento evento, InscripcionEvento inscripcion) {
    if (usuario == null) return false;
    if (puedeEditarEvento(evento)) return true;
    final esPropioRegistro = inscripcion.registradoPorUid != null &&
        inscripcion.registradoPorUid == usuario!.uid;
    if (usuario!.nivelRol == 4) {
      if (!evento.d12PuedenQuitar) return false;
      final mId = miembroIdEfectivo;
      return esPropioRegistro ||
          (mId != null && inscripcion.d12Id == mId) ||
          (mId != null && inscripcion.liderResponsableId == mId);
    }
    // Creyentes solo pueden retirar su propia autopostulación en eventos abiertos.
    return evento.modalidad == ModalidadAdmision.abierta && esPropioRegistro;
  }

  bool puedeArmarMesas(Evento evento) => puedeEditarEvento(evento);

  bool puedeAdministrarServidores(Evento evento) => puedeEditarEvento(evento);

  bool puedeVerTableroPastoral(Evento evento) {
    if (usuario == null) return false;
    return puedeEditarEvento(evento) || usuario!.nivelRol == 4;
  }

  bool puedeVerMesa(Evento evento, [dynamic mesa]) {
    if (usuario == null) return false;
    if (puedeEditarEvento(evento)) return true;
    String? encargadoId;
    if (mesa is MesaEvento) {
      encargadoId = mesa.encargadoMiembroId;
    } else if (mesa is Map<String, dynamic>) {
      encargadoId = mesa['encargadoMiembroId'] as String?;
    }
    if (encargadoId != null &&
        encargadoId.isNotEmpty &&
        encargadoId == miembroIdEfectivo) {
      return true;
    }
    return evento.mesasPublicadas;
  }
}
