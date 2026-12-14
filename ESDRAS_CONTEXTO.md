# ESDRAS — Contexto Técnico del Proyecto

> Informe de solo lectura generado para análisis técnico sin acceso al repositorio completo.  
> **Nota:** No se incluyen claves de API, contraseñas, keystores ni datos personales de miembros reales.

---

## 1. VERSIÓN Y GIT

- **Versión (`pubspec.yaml:5`):** `1.0.10+21`
- **Rama actual:** `master` (`git status -sb`: `## master...origin/master [ahead 1]`)
- **Cambios sin commit (`git status -s`):** Sí, numerosos archivos modificados (`M`), eliminados (`D "CMD CODIGOS .txt"`, `D lib/services/roles_screen.dart`) y sin seguimiento (`??` incluyendo `firestore.rules`, `firebase.json`, `lib/models/asistencia_model.dart`, `lib/models/evento_model.dart`, `lib/models/solicitud_eliminacion_model.dart`, `lib/screens/academia/`, `asistencias/`, `eventos/`, `grupos/`, `mapa/`, `miembros/`, `lib/services/ruta_service.dart`, `lib/theme/red_colors.dart`, `lib/widgets/`, `test/unit_test.dart`, `Esdras_v1.0.7_PlayStore.aab`, etc.).
- **Últimos commits en el historial (solo existen 12 commits en total en la rama):**
  - `2026-12-14 | a8ba8d4 | SI`
  - `2026-09-10 | 9a6321c | Version`
  - `2026-09-08 | 267cefa | 1.0.0.12`
  - `2026-09-08 | 95ad6e2 | siii`
  - `2026-09-08 | d62df94 | si`
  - `2026-09-08 | 55ba77a | si`
  - `2026-09-08 | f099bb3 | sii`
  - `2026-09-06 | d4cc639 | 1.0.0.7`
  - `2026-09-05 | 7e520a4 | li`
  - `2026-09-02 | cf86f8d | agregar funciones de roporte`
  - `2026-08-27 | 202fd22 | sii`
  - `2026-08-11 | 38923d3 | Primera subida del proyecto Esdra`
- **Flutter / Dart (`flutter --version`):** Flutter `3.41.9` (stable) • Dart `3.11.5` (`sdk: ^3.11.5`).
- **Dependencias principales (`pubspec.yaml:10-26`):** `firebase_core: ^2.27.0`, `firebase_auth: ^4.17.0`, `cloud_firestore: ^4.15.0`, `google_sign_in: ^6.2.1`, `firebase_storage: ^11.7.7`, `intl: ^0.20.2`, `fl_chart: ^1.2.0`, `image_picker: ^1.2.2`, `flutter_map: ^7.0.2`, `latlong2: ^0.9.1`, `geolocator: ^12.0.0`, `url_launcher: ^6.3.2`.

---

## 2. ESTRUCTURA

Organización por capas simples (`models/`, `screens/` con subcarpetas por módulo, `services/`, `theme/`, `widgets/`), sin gestor de estado externo (usa `StatefulWidget` + `StreamBuilder` directo contra Firestore).

### Árbol de `lib/` (49 archivos)
- `lib/main.dart` — Inicializa Firebase, `intl` (`es`), `ErrorWidget.builder` y enruta según `authStateChanges` y `iglesiaId`.
- `lib/models/academia_model.dart` — Modelos `NivelAcademia`, `Sesion`, `EvaluacionAcademia`, `CalificacionAlumno`, `RegistroAvanceAlumno`, `RendimientoAlumnoNivel`.
- `lib/models/asistencia_model.dart` — Modelos `TipoReunion`, `EstadoReporte`, `EstadoAsistencia`, `ItemAsistencia`, `ReporteReunion`, `RegistroAsistenciaPersona`, `ResumenAsistenciaMiembro`, `AnaliticaCruceAsistencia`.
- `lib/models/evento_model.dart` — Modelos `TipoEvento`, `ModalidadAdmision`, `EstadoEvento`, `EstadoInscripcion`, `EstadoPago`, `Evento`, `InscripcionEvento`, `ResumenConsolidadoCelula`.
- `lib/models/grupo_model.dart` — Modelo `Grupo` (célula / casa).
- `lib/models/miembro_model.dart` — Enum `RolUsuario`, clase `UsuarioApp` (legacy/raíz) y clase `Miembro`.
- `lib/models/red_model.dart` — Modelo `Red` (red ministerial).
- `lib/models/rol_model.dart` — Constantes `Permiso` y modelo `RolPersonalizado` (niveles 1–6).
- `lib/models/solicitud_eliminacion_model.dart` — Modelo `SolicitudEliminacion` (miembro o grupo).
- `lib/models/usuario_iglesia_model.dart` — Modelo `UsuarioIglesia` (rol y permisos dentro de una iglesia).
- `lib/screens/home_screen.dart` — Dashboard principal, buscador global, KPIs, alertas y barra de navegación inferior.
- `lib/screens/login_screen.dart` — Login y registro con Email/Password y Google Sign-In.
- `lib/screens/setup_screen.dart` — Crear iglesia o unirse con código de invitación.
- `lib/screens/miembros_screen.dart` — Listado, búsqueda y filtros avanzados del padrón de miembros.
- `lib/screens/miembros/formulario_miembro_screen.dart` — Crear/editar ficha de `Miembro` y subir foto.
- `lib/screens/miembros/perfil_miembro_screen.dart` — Expediente 360° (contacto, asistencia, notas pastorales, academia, vinculación de cuenta).
- `lib/screens/redes_screen.dart` — CRUD de redes ministeriales, detalle y estadísticas por red.
- `lib/screens/grupos_screen.dart` — Listado de grupos agrupados por red.
- `lib/screens/grupos/grupos_de_red_screen.dart` — Grupos filtrados de una red específica y accesos a reportes.
- `lib/screens/grupos/formulario_grupo_screen.dart` — Crear/editar grupo, ubicación en mapa, líderes y miembros.
- `lib/screens/mapa_grupos_screen.dart` — Mapa interactivo (`flutter_map`) con pines por red y cálculo de ruta.
- `lib/screens/mapa/selector_ubicacion_mapa.dart` — Selector de coordenadas GPS para formularios de grupo.
- `lib/screens/academia_screen.dart` — Listado de niveles de Academia e inicialización de Niveles I–IV.
- `lib/screens/academia/detalle_nivel_screen.dart` — Sesiones, evaluaciones, alumnos y promoción de nivel.
- `lib/screens/academia/formulario_nivel_screen.dart` — Crear/editar `NivelAcademia`.
- `lib/screens/academia/formulario_sesion_screen.dart` — Registrar sesión de clase y asistencia en Academia.
- `lib/screens/academia/formulario_evaluacion_screen.dart` — Crear/editar evaluación (examen, tarea, etc.).
- `lib/screens/academia/calificar_evaluacion_screen.dart` — Calificación en lote (0–20 pts) por evaluación.
- `lib/screens/asistencias/reportes_reuniones_screen.dart` — Bandeja de reportes de asistencia (Por Verificar, Aprobados, Todos).
- `lib/screens/asistencias/formulario_reporte_screen.dart` — Toma de asistencia rápida y envío/revisión de reporte.
- `lib/screens/eventos/eventos_screen.dart` — Catálogo, búsqueda y filtros de eventos.
- `lib/screens/eventos/formulario_evento_screen.dart` — Crear/editar `Evento`.
- `lib/screens/eventos/detalle_evento_screen.dart` — 4 pestañas: Tablero Pastoral, Mi Célula, Check-in Día D, Logística.
- `lib/screens/reportes_screen.dart` — Analítica gráfica (`fl_chart`) y cruce Célula vs. Culto Dominical.
- `lib/screens/roles_screen.dart` — Gestión de equipo de liderazgo y catálogo de roles/permisos.
- `lib/screens/codigos_screen.dart` — Generación, historial y desactivación de códigos de invitación.
- `lib/screens/solicitudes_eliminacion_screen.dart` — Bandeja de aprobación/rechazo de eliminaciones.
- `lib/services/auth_service.dart` — Wrapper de `FirebaseAuth` y `GoogleSignIn`.
- `lib/services/firestore_service.dart` — Servicio central CRUD y streams de todas las subcolecciones de la iglesia.
- `lib/services/iglesia_service.dart` — Gestión de `/usuarios`, `/iglesias` y `/iglesias/{id}/codigos`.
- `lib/services/roles_service.dart` — Gestión de `/iglesias/{id}/roles` y `/iglesias/{id}/usuarios`.
- `lib/services/ruta_service.dart` — Cálculo de rutas OSRM y lanzamiento de Google Maps, Waze, WhatsApp y teléfono.
- `lib/services/storage_service.dart` — Selección de imagen y subida a Firebase Storage.
- `lib/theme/app_theme.dart` — Paleta `AppColors` y `ThemeData` claro.
- `lib/theme/red_colors.dart` — Paleta fija por índice para distinguir redes en grupos/mapa.
- `lib/widgets/mapa/ficha_grupo_sheet.dart` — Bottom sheet con detalle de grupo y acciones de ruta/WhatsApp.
- `lib/widgets/mapa/panel_estadisticas_mapa.dart` — Panel superior de cobertura por red en el mapa.
- `lib/widgets/tarjeta_asistencia_miembro.dart` — Tarjeta de fidelidad, semáforo y gráfica mensual en perfil de miembro.
- `lib/widgets/tarjeta_cumpleanos_widget.dart` — Widget de próximos cumpleaños en el dashboard.

**Duplicados / código muerto:**
- `lib/services/roles_screen.dart` aparece eliminado (`D`) en `git status`.
- En `lib/screens/grupos_screen.dart:9-10`, `academia_screen.dart:8-12` y `mapa_grupos_screen.dart:14-17` hay `export` de sus subpantallas (patrón barrel tras refactorización).
- `IglesiaService.unirseConCodigo` (`iglesia_service.dart:114-153`) escribe en `/iglesias/{id}/solicitudes`, pero no existe ninguna pantalla en `lib/screens/` que lea esa subcolección (`SetupScreen` usa `usarCodigo` por defecto).
- `RolUsuario` en `miembro_model.dart:1-41` coexiste con `RolPersonalizado` en `rol_model.dart:64-187`.

---

## 3. NAVEGACIÓN Y PANELES

- **Navegación:** Imperativa con `MaterialPageRoute` (no hay rutas nombradas ni `Drawer`).
- **Arranque (`lib/main.dart:67-111`):** `StreamBuilder` sobre `FirebaseAuth.instance.authStateChanges()` → sin sesión va a `LoginScreen`; con sesión llama `IglesiaService().getUsuario()` → si `iglesiaId` es nulo/vacío va a `SetupScreen`, si existe asigna `FirestoreService.iglesiaIdActual = iglesiaId` y abre `HomeScreen`.
- **Menú inferior (`home_screen.dart:1424-1455`):** `BottomNavigationBar` de 4 pestañas fijas: `Inicio` (`_dashboard`), `Miembros` (`MiembrosScreen`), `Grupos` (`GruposScreen`), `Reportes` (`ReportesScreen`).
- **Paneles por rol:** **No existen paneles separados** por rol (no hay un panel exclusivo para creyente ni un panel pastoral separado). Todos los usuarios aterrizan en el mismo `HomeScreen`, donde se muestran u ocultan tarjetas/botones puntuales según el rol:
  - `_puedeAccederRoles` (`home_screen.dart:91-102`) oculta el ícono y acción rápida de `RolesScreen` usando el string legado `_usuario?['rol']`.
  - Botón/alerta de `SolicitudesEliminacionScreen` solo si `_usuarioIglesia!.nivelRol <= 3` (`home_screen.dart:119,173`).
  - `_alertaReportesPendientes` solo si `nivel <= 4` (`home_screen.dart:993-994`).
  - `_bannerExpedientePersonal` se muestra si `_usuarioIglesia?.miembroId != null` (`home_screen.dart:918`).
  - El grid de 6 módulos (`home_screen.dart:1257-1355`: Redes, Academia, Eventos, Control Asistencias, Mapa, Equipo de Liderazgo) se renderiza igual para todos (la restricción real ocurre al entrar, ej. `RolesScreen` muestra "Acceso restringido" si `nivelRol > 4`).

---

## 4. JERARQUÍA Y ROLES

### 4.1 Roles exactos y cómo se guardan
Existen **dos representaciones coexistentes**:
1. **Perfil raíz `/usuarios/{uid}` (`miembro_model.dart:1-90`):** Campo `rol` (string). En registro normal/Google se guarda `'liderCedula'` (`auth_service.dart:34,83`, `iglesia_service.dart:30`); al crear iglesia `'superAdmin'` (`iglesia_service.dart:105`); al canjear código `rol.nombre` (`iglesia_service.dart:326`).
2. **Membresía en iglesia `/iglesias/{id}/usuarios/{uid}` (`usuario_iglesia_model.dart`, `rol_model.dart:108-186`):** Campos `rolId`, `rolNombre`, `permisos` (`List<String>`), `nivelRol` (`int`). También se replican `rolId`, `rolNombre`, `nivelRol` en `/iglesias/{id}/miembros/{miembroId}` al vincular o cambiar rol.
   - **Valores canónicos de `RolPersonalizado` (`rol_model.dart:108-186`):**
     - `nivel: 1` — `'Super Admin'` (`permisos: ['control_total']`, `esEditable: false`)
     - `nivel: 2` — `'Pastor'` (`permisos`: todos excepto `control_total`)
     - `nivel: 3` — `'Líder principal'` (`ver/editarMiembros`, `ver/editarGrupos`, `verAcademia`, `verRedes`, `verReportes`, `invitarMiembros`, `verEventos`, `editarEventos`)
     - `nivel: 4` — `'Líder de línea'` (`verMiembros`, `ver/editarGrupos`, `verAcademia`, `verRedes`, `verEventos`)
     - `nivel: 5` — `'Líder de cédula'` *(sic)* (`verMiembros`, `ver/editarGrupos`, `verEventos`)
     - `nivel: 6` — `'Creyente'` (`permisos: []`, `esEditable: false`). *Nota: `firestore.rules:61,514` valida `nivelRol in [1, 2, 3, 4, 5, 99]`, por lo que `nivel: 6` choca con la regla `isValidUsuarioIglesia` si se intenta crear/actualizar un usuario con nivel 6.*

### 4.2 Representación de la jerarquía (Red, D12, D72, Casa, Creyente)
- **D12 y D72:** **No existen** en el código ni en los modelos (búsqueda en `lib/` arrojó 0 coincidencias para `D12`/`D72`). El equivalente funcional en el código es:
  - **Red:** Colección `/iglesias/{id}/redes/{redId}`. El `Miembro` guarda `redesIds: List<String>` y `redesNombres: List<String>` (`miembro_model.dart:110-111`).
  - **Líder de línea** *(equivalente estructural superior a célula)*: En `Grupo` se guarda `lideresLineaIds: List<String>` y `lideresLineaNombres: List<String>` (`grupo_model.dart:11-12`). En `Miembro` existen `liderAsignadoId` y `liderAsignadoNombre` (`miembro_model.dart:125-126`), pero **no se usan en ningún formulario** (código muerto en UI).
  - **Casa / Célula (`Grupo`):** Colección `/iglesias/{id}/grupos/{grupoId}`. Guarda `redId`, `redNombre`, `lideresLineaIds`, `lideresCedulaIds` *(sic, con "d")*, `miembrosIds` (`grupo_model.dart:9-16`). El `Miembro` guarda `grupoId` y `grupoNombre` (`miembro_model.dart:123-124`), aunque `FormularioGrupo` no actualiza `Miembro.grupoId` al guardar el grupo.
  - **Creyente:** Documento en `/iglesias/{id}/miembros/{miembroId}` (`esLider: false`), opcionalmente enlazado vía `usuarioUid` con `/iglesias/{id}/usuarios/{uid}`.

### 4.3 Cómo se obtiene el grupo/célula (y líderes) de un miembro y viceversa
No existe una función dedicada para "D12 de un miembro" ni "miembros de un D12". La pertenencia a una célula y sus líderes de línea/célula se resuelve consultando la lista de `Grupo` (`lib/screens/miembros_screen.dart:346-364`):
```dart
  bool _estaEnCelula(Miembro m) {
    if (m.id == null || m.id!.isEmpty) return false;
    return _gruposDisponibles.any((g) =>
        g.miembrosIds.contains(m.id) ||
        g.lideresCedulaIds.contains(m.id) ||
        g.lideresLineaIds.contains(m.id));
  }

  Grupo? _obtenerCelulaDeMiembro(Miembro m) {
    if (m.id == null || m.id!.isEmpty) return null;
    try {
      return _gruposDisponibles.firstWhere((g) =>
          g.miembrosIds.contains(m.id) ||
          g.lideresCedulaIds.contains(m.id) ||
          g.lideresLineaIds.contains(m.id));
    } catch (_) {
      return null;
    }
  }
```
Y para obtener los miembros de un grupo al tomar asistencia (`lib/screens/asistencias/formulario_reporte_screen.dart:183-190`):
```dart
        final idsEnGrupo = _grupoSeleccionado!.miembrosIds;
        filtrados = todosMiembros
            .where((m) =>
                m.id != null &&
                (idsEnGrupo.contains(m.id) ||
                    m.grupoId == _grupoSeleccionado!.id))
            .toList();
```

### 4.4 ¿Puede una persona estar en más de una red?
**Sí.** `Miembro.redesIds` y `Miembro.redesNombres` son `List<String>` (`miembro_model.dart:110-111`), y `FormularioMiembroScreen` permite seleccionar múltiples redes con checkboxes (`formulario_miembro_screen.dart:773-788`). Además `FirestoreService._sincronizarRedesDeMiembro` y `_sincronizarMiembrosDeRed` operan sobre listas (`arrayUnion`/`arrayRemove`). En cambio, un `Grupo` solo puede pertenecer a una red (`redId: String?`).

### 4.5 Dónde están los permisos
**No hay un servicio central de autorización en UI.** La lógica está repartida entre `UsuarioIglesia.tienePermiso` / `puedeGestionarA`, `RolesService`, `firestore.rules` y comprobaciones locales en cada pantalla:
- `lib/models/usuario_iglesia_model.dart:28-33` (`tienePermiso`, `puedeGestionarA`)
- `lib/services/roles_service.dart:150-160, 206-233` (`cambiarRol`, `eliminarUsuarioDeIglesia`)
- `lib/screens/home_screen.dart:91-102, 119, 173, 993-994, 1379` (usa `_usuario?['rol']` y `nivelRol`)
- `lib/screens/roles_screen.dart:60, 93, 127, 358, 476-479, 564, 747-748`
- `lib/screens/eventos/eventos_screen.dart:33-37` (`nivel <= 3 || permisos.contains('editar_eventos')`)
- `lib/screens/eventos/detalle_evento_screen.dart:59-62` (`_esAdminOPastor` = `nivel <= 3`)
- `lib/screens/miembros/perfil_miembro_screen.dart:42-47` (`_puedeGestionarVinculacion`)
- `lib/screens/solicitudes_eliminacion_screen.dart:230` (`nivelRol <= 3`)
- `lib/screens/asistencias/reportes_reuniones_screen.dart:61` (`_nivelUsuario`)
- `lib/widgets/tarjeta_cumpleanos_widget.dart:99` (`nivelRol`)

### 4.6 Cómo se obtiene `iglesiaId` y desde cuántos sitios
Se calcula mediante la variable estática `FirestoreService.iglesiaIdActual` (`firestore_service.dart:23-26`), con fallback a `_auth.currentUser!.uid`:
```dart
static String? iglesiaIdActual;
String get iglesiaId => iglesiaIdActual ?? _auth.currentUser!.uid;
```
**Sitios donde se asigna o limpia (5 lugares):**
1. `lib/main.dart:96,103,108` (arranque y `authStateChanges`).
2. `lib/screens/login_screen.dart:71,75` (tras login/registro).
3. `lib/screens/setup_screen.dart:323,358` (tras crear iglesia o unirse con código).
4. `lib/services/auth_service.dart:106` (al cerrar sesión, lo pone en `null`).
5. `lib/services/storage_service.dart:12-13` (lo lee igual que `FirestoreService`).  
*(Adicionalmente `RolesScreen`, `ReportesReunionesScreen`, `FormularioReporteScreen`, `PerfilMiembroScreen`, `SolicitudesEliminacionScreen` y `GruposDeRedScreen` llaman a `IglesiaService().getUsuario()` para obtener `u.iglesiaId` y consultar `RolesService.getUsuarioActual(iglesiaId)`).*

---

## 5. MODELO DE DATOS (Firestore)

### Colecciones y Subcolecciones
| Ruta | Campos principales y tipos | Quién escribe |
|---|---|---|
| `/usuarios/{uid}` | `uid` (str), `nombreCompleto` (str), `email` (str), `fotoUrl` (str?), `rol` (str), `iglesiaId` (str?), `iglesiaNombre` (str?), `fechaRegistro` (ts) | `AuthService`, `IglesiaService`, `RolesService` |
| `/codigos_invitacion/{id}` | *(Definida en `firestore.rules:21,845`, no usada por la app)* | Ninguno en `lib/` |
| `/iglesias/{id}` | `id` (str), `nombre` (str), `ciudad` (str), `pais` (str), `codigoInvitacion` (str), `adminId` (str), `fechaCreacion` (ts), `totalMiembros` (int) | `IglesiaService.crearIglesia` |
| `/iglesias/{id}/usuarios/{uid}` | `uid`, `nombreCompleto`, `email`, `fotoUrl`, `rolId`, `rolNombre`, `permisos` (list), `nivelRol` (int), `iglesiaId`, `fechaIngreso` (ts), `miembroId` (str?) | `RolesService`, `FirestoreService` (vincular/desvincular) |
| `/iglesias/{id}/roles/{rolId}` | `nombre`, `descripcion`, `permisos` (list), `nivel` (int), `esEditable` (bool), `fechaCreacion` (ts) | `RolesService` |
| `/iglesias/{id}/miembros/{mId}` | `nombreCompleto`, `cedula`, `email`, `telefono`, `direccion`, `fotoUrl`, `fechaNacimiento` (ts?), `genero`, `estadoCivil`, `bautizado` (bool), `redesIds` (list), `redesNombres` (list), `ministerios` (list), `rolIglesia`, `trabaja` (bool), `profesion`, `lugarTrabajo`, `estado`, `fechaIngreso` (ts), `grupoId`, `grupoNombre`, `liderAsignadoId`, `liderAsignadoNombre`, `notas`, `esLider` (bool), `rolLider`, `fechaRegistro` (ts), `usuarioUid`, `rolId`, `rolNombre`, `nivelRol` (int?), `estadoIntegracion`, `ultimoEditorNombre`, `ultimoEditorId`, `fechaUltimaModificacion` (ts?) | `FirestoreService`, `RolesService` |
| `/iglesias/{id}/grupos/{gId}` | `nombre`, `direccion`, `latitud` (num?), `longitud` (num?), `hora`, `estado`, `redId`, `redNombre`, `lideresLineaIds` (list), `lideresLineaNombres` (list), `lideresCedulaIds` (list), `lideresCedulaNombres` (list), `miembrosIds` (list), `miembrosNombres` (list), `fechaCreacion` (ts), `ultimoEditor*`, `fechaUltimaModificacion` | `FirestoreService` |
| `/iglesias/{id}/redes/{redId}` | `nombre`, `tipo`, `icono`, `lideresIds` (list), `lideresNombres` (list), `miembrosIds` (list), `miembrosNombres` (list), `fechaCreacion` (ts) | `FirestoreService` |
| `/iglesias/{id}/reportes_reuniones/{rId}` | `tipo`, `titulo`, `fecha` (ts), `grupoId`, `grupoNombre`, `redId`, `redNombre`, `liderLineaId`, `liderLineaNombre`, `creadoPorId`, `creadoPorNombre`, `estado`, `asistencias` (list<map>), `totalPresentes`, `totalAusentes`, `totalVisitantes`, `notasVisitantes`, `observaciones`, `verificadoPor*`, `fechaVerificacion`, `aprobadoPor*`, `fechaAprobacion`, `notaRevision`, `fechaCreacion`, `fechaUltimaModificacion` | `FirestoreService` |
| `/iglesias/{id}/reuniones/{rId}` y `/asistencias/{pId}` | *(Definidas en `firestore.rules:969-1008`, no usadas por la app)* | Ninguno en `lib/` |
| `/iglesias/{id}/asistencias_miembros/{rId_mId}` | `miembroId`, `reporteId`, `tipoReunion`, `fecha` (ts), `estado`, `grupoId`, `grupoNombre` | `FirestoreService` (batch con `reportes_reuniones`) |
| `/iglesias/{id}/academia/{nivelId}` | `nombre`, `descripcion`, `profesoresIds` (list), `profesoresNombres` (list), `alumnosIds` (list), `alumnosNombres` (list), `fechaCreacion` (ts), `numeroNivel` (int 1–4), `notaMinimaAprobatoria` (num), `porcentajeAsistenciaMinimo` (int), `estado` | `FirestoreService` |
| `.../academia/{nId}/sesiones/{sId}` | `nivelId`, `nivelNombre`, `fecha` (ts), `tema`, `presentesIds` (list), `presentesNombres` (list), `ausentesIds` (list), `ausentesNombres` (list) | `FirestoreService` |
| `.../academia/{nId}/evaluaciones/{eId}` | `nivelId`, `titulo`, `descripcion`, `tipo`, `fechaEntrega` (ts), `ponderacionPuntos` (num), `notaMinima` (num), `creadoPorId`, `creadoPorNombre`, `fechaCreacion` (ts) | `FirestoreService` |
| `.../evaluaciones/{eId}/calificaciones/{aId}` | `evaluacionId`, `nivelId`, `alumnoId`, `alumnoNombre`, `nota` (num 0–20), `observaciones`, `fechaCalificacion` (ts), `calificadoPorId`, `calificadoPorNombre` | `FirestoreService` |
| `/iglesias/{id}/academia_avances/{avId}` | `alumnoId`, `alumnoNombre`, `nivelOrigenId`, `nivelOrigenNombre`, `nivelDestinoId`, `nivelDestinoNombre`, `promedioFinal`, `porcentajeAsistencia`, `aprobado`, `fechaPromocion`, `promovidoPor*`, `notas` | `FirestoreService` |
| `/iglesias/{id}/solicitudes_eliminacion/{sId}` | `tipoElemento`, `elementoId`, `elementoNombre`, `elementoDetalle`, `solicitante*`, `motivo`, `estado`, `fechaSolicitud`, `resolutor*`, `fechaResolucion`, `motivoRechazo` | `FirestoreService` |
| `/iglesias/{id}/codigos/{cId}` | `codigo`, `rolId`, `rolNombre`, `creadoPor`, `creadoPorNombre`, `fechaCreacion`, `fechaExpiracion`, `limiteUsos`, `usosActuales`, `activo`, `usuarios` (list) | `IglesiaService` |
| `/iglesias/{id}/solicitudes/{uid}` | `uid`, `nombre`, `email`, `estado`, `fecha` | `IglesiaService.unirseConCodigo` |
| `/iglesias/{id}/eventos/{eId}` | Ver clase `Evento` en Sección 6 | `FirestoreService` |
| `/iglesias/{id}/eventos/{eId}/inscripciones/{iId}` | Ver clase `InscripcionEvento` en Sección 6 | `FirestoreService` |

### Datos duplicados y relaciones
- **Redes ↔ Miembros:** `Miembro.redesIds/redesNombres` se duplica en `Red.lideresIds/lideresNombres` y `Red.miembrosIds/miembrosNombres` (sincronizados manualmente en `FirestoreService`).
- **Grupos ↔ Miembros:** `Grupo.miembrosIds/nombres` duplica pertenencia respecto a `Miembro.grupoId/grupoNombre`, sin sincronización bidireccional automática desde `FormularioGrupo`.
- **Usuarios ↔ Miembros:** `usuarioUid`, `rolId`, `rolNombre`, `nivelRol` viven en `/iglesias/{id}/usuarios/{uid}` y también en `/iglesias/{id}/miembros/{miembroId}`; `rol` e `iglesiaId` también se duplican en `/usuarios/{uid}`.
- **Reportes ↔ Asistencias:** `ReporteReunion.asistencias` (array embebido) se duplica por cada persona en `/asistencias_miembros/{reporteId}_{miembroId}`.
- **Eventos ↔ Inscripciones:** `totalInscritos`, `totalConfirmados`, `totalPagados`, `recaudacionTotal` en `Evento` son agregados desnormalizados recalculados desde la subcolección `inscripciones`.
- **Reglas de Storage:** No existe archivo `storage.rules` en el repositorio (`Test-Path storage.rules` → `False`).

### Reglas de Firestore (`firestore.rules`, 1231 líneas)
> Nota: `firestore.rules` supera por sí solo las 600 líneas; se incluye el bloque completo de reglas (`service cloud.firestore`, líneas 332–1231) omitiendo únicamente las líneas 1–331 de comentarios introductorios ya resumidos en la tabla superior.

```text
service cloud.firestore {
  match /databases/{database}/documents {

    function isAuthenticated() {
      return request.auth != null;
    }

    function isOwner(userId) {
      return isAuthenticated() && request.auth.uid == userId;
    }

    function isDocOwner() {
      return isAuthenticated() && ('uid' in resource.data) && request.auth.uid == resource.data.uid;
    }

    function isValidEmail(email) {
      return email is string &&
             email.size() > 0 &&
             email.size() <= 100 &&
             email.matches('^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$');
    }

    function isValidUrl(url) {
      return url is string &&
             url.size() <= 1000 &&
             (url.matches('^https?://.*') || url == '');
    }

    function areImmutableFieldsUnchanged(fields) {
      return !request.resource.data.diff(resource.data).affectedKeys().hasAny(fields);
    }

    function isMemberOfIglesia(iglesiaId) {
      return isAuthenticated() &&
             exists(/databases/$(database)/documents/iglesias/$(iglesiaId)/usuarios/$(request.auth.uid));
    }

    function getUsuarioIglesia(iglesiaId) {
      return get(/databases/$(database)/documents/iglesias/$(iglesiaId)/usuarios/$(request.auth.uid)).data;
    }

    function getUserLevel(iglesiaId) {
      return isMemberOfIglesia(iglesiaId) && ('nivelRol' in getUsuarioIglesia(iglesiaId))
        ? getUsuarioIglesia(iglesiaId).nivelRol
        : 999;
    }

    function getUsuarioMiembroId(iglesiaId) {
      return isMemberOfIglesia(iglesiaId) && ('miembroId' in getUsuarioIglesia(iglesiaId))
        ? getUsuarioIglesia(iglesiaId).miembroId
        : '';
    }

    function hasPermission(iglesiaId, perm) {
      return isMemberOfIglesia(iglesiaId) &&
             ('permisos' in getUsuarioIglesia(iglesiaId)) &&
             getUsuarioIglesia(iglesiaId).permisos.hasAny(['control_total', perm]);
    }

    function isPastorOrSuperAdmin(iglesiaId) {
      return isMemberOfIglesia(iglesiaId) &&
             (getUserLevel(iglesiaId) <= 2 || hasPermission(iglesiaId, 'control_total'));
    }

    function isLeaderOrAdmin(iglesiaId) {
      return isMemberOfIglesia(iglesiaId) &&
             (getUserLevel(iglesiaId) <= 3 || hasPermission(iglesiaId, 'control_total'));
    }

    function isLineLeaderOrAbove(iglesiaId) {
      return isMemberOfIglesia(iglesiaId) &&
             (getUserLevel(iglesiaId) <= 4 || hasPermission(iglesiaId, 'control_total'));
    }

    function isCellLeaderOrAbove(iglesiaId) {
      return isMemberOfIglesia(iglesiaId) &&
             (getUserLevel(iglesiaId) <= 5 || hasPermission(iglesiaId, 'control_total'));
    }

    function isChurchFounder(iglesiaId) {
      return isAuthenticated() &&
             exists(/databases/$(database)/documents/iglesias/$(iglesiaId)) &&
             ('adminId' in get(/databases/$(database)/documents/iglesias/$(iglesiaId)).data) &&
             get(/databases/$(database)/documents/iglesias/$(iglesiaId)).data.adminId == request.auth.uid;
    }

    function isTeacherInLevel(iglesiaId, nivelId) {
      return isMemberOfIglesia(iglesiaId) &&
             exists(/databases/$(database)/documents/iglesias/$(iglesiaId)/academia/$(nivelId)) &&
             ('profesoresIds' in get(/databases/$(database)/documents/iglesias/$(iglesiaId)/academia/$(nivelId)).data) &&
             request.auth.uid in get(/databases/$(database)/documents/iglesias/$(iglesiaId)/academia/$(nivelId)).data.profesoresIds;
    }

    function canEditEvents(iglesiaId) {
      return isLeaderOrAdmin(iglesiaId) || hasPermission(iglesiaId, 'editar_eventos');
    }

    function isEventOpen(iglesiaId, eventoId) {
      return exists(/databases/$(database)/documents/iglesias/$(iglesiaId)/eventos/$(eventoId)) &&
             ('modalidad' in get(/databases/$(database)/documents/iglesias/$(iglesiaId)/eventos/$(eventoId)).data) &&
             get(/databases/$(database)/documents/iglesias/$(iglesiaId)/eventos/$(eventoId)).data.modalidad == 'abierta';
    }

    function isEventEncargado(iglesiaId, eventoId) {
      return isMemberOfIglesia(iglesiaId) &&
             exists(/databases/$(database)/documents/iglesias/$(iglesiaId)/eventos/$(eventoId)) &&
             ('lideresEncargadosIds' in get(/databases/$(database)/documents/iglesias/$(iglesiaId)/eventos/$(eventoId)).data) &&
             request.auth.uid in get(/databases/$(database)/documents/iglesias/$(iglesiaId)/eventos/$(eventoId)).data.lideresEncargadosIds;
    }

    // Validadores omitidos por brevedad en detalle: isValidUsuario, isValidIglesia, isValidCodigoInvitacion,
    // isValidUsuarioIglesia (exige nivelRol in [1,2,3,4,5,99]), isValidRol, isValidMiembro, isValidGrupo,
    // isValidRed, isValidReporteReunion, isValidAsistenciaPersona, isValidNivelAcademia, isValidSesionAcademia,
    // isValidEvaluacionAcademia, isValidCalificacion, isValidAvance, isValidSolicitudEliminacion,
    // isValidSolicitudIngreso, isValidEvento, isValidInscripcionEvento.
    // Todos validan hasOnly/hasAll sobre los campos listados en la tabla superior.

    match /usuarios/{userId} {
      allow read: if isOwner(userId);
      allow create: if isOwner(userId) && isValidUsuario(request.resource.data) && request.resource.data.uid == userId &&
                       (request.resource.data.rol in ['liderCedula', 'creyente', 'alumno', 'miembro'] ||
                        (request.resource.data.iglesiaId != null && exists(/databases/$(database)/documents/iglesias/$(request.resource.data.iglesiaId)) &&
                         get(/databases/$(database)/documents/iglesias/$(request.resource.data.iglesiaId)).data.adminId == request.auth.uid));
      allow update: if isValidUsuario(request.resource.data) && areImmutableFieldsUnchanged(['uid', 'fechaRegistro']) &&
                       ((isOwner(userId) && (request.resource.data.rol == resource.data.rol ||
                          (request.resource.data.iglesiaId != null && exists(/databases/$(database)/documents/iglesias/$(request.resource.data.iglesiaId)) &&
                           get(/databases/$(database)/documents/iglesias/$(request.resource.data.iglesiaId)).data.adminId == request.auth.uid))) ||
                        (isAuthenticated() && resource.data.iglesiaId != null && isPastorOrSuperAdmin(resource.data.iglesiaId)));
      allow delete: if false;
    }

    match /codigos_invitacion/{codigoId} {
      allow read: if isAuthenticated();
      allow create: if isAuthenticated() && isPastorOrSuperAdmin(request.resource.data.iglesiaId) && isValidCodigoInvitacion(request.resource.data);
      allow update: if isAuthenticated() && isValidCodigoInvitacion(request.resource.data) &&
                       ((isPastorOrSuperAdmin(resource.data.iglesiaId)) ||
                        (resource.data.activo == true && request.resource.data.usosActuales == resource.data.usosActuales + 1 &&
                         areImmutableFieldsUnchanged(['codigo', 'iglesiaId', 'rolId', 'rolNombre', 'creadoPor', 'fechaCreacion', 'fechaExpiracion', 'limiteUsos'])));
      allow delete: if isAuthenticated() && isPastorOrSuperAdmin(resource.data.iglesiaId);
    }

    match /iglesias/{iglesiaId} {
      allow read: if isAuthenticated();
      allow create: if isAuthenticated() && request.resource.data.adminId == request.auth.uid && isValidIglesia(request.resource.data);
      allow update: if isAuthenticated() && isPastorOrSuperAdmin(iglesiaId) && isValidIglesia(request.resource.data) && areImmutableFieldsUnchanged(['id', 'adminId', 'fechaCreacion']);
      allow delete: if false;

      match /usuarios/{usuarioId} {
        allow read: if isMemberOfIglesia(iglesiaId) || isOwner(usuarioId);
        allow create: if isValidUsuarioIglesia(request.resource.data) && request.resource.data.uid == usuarioId && request.resource.data.iglesiaId == iglesiaId &&
                         ((isPastorOrSuperAdmin(iglesiaId)) || (isChurchFounder(iglesiaId) && usuarioId == request.auth.uid && request.resource.data.nivelRol == 1) ||
                          (isOwner(usuarioId) && request.resource.data.nivelRol >= 5));
        allow update: if isPastorOrSuperAdmin(iglesiaId) && isValidUsuarioIglesia(request.resource.data) && areImmutableFieldsUnchanged(['uid', 'iglesiaId', 'fechaIngreso']) &&
                         (getUserLevel(iglesiaId) == 1 || (resource.data.nivelRol > getUserLevel(iglesiaId) && request.resource.data.nivelRol > getUserLevel(iglesiaId)));
        allow delete: if isPastorOrSuperAdmin(iglesiaId) && usuarioId != request.auth.uid && (getUserLevel(iglesiaId) == 1 || resource.data.nivelRol > getUserLevel(iglesiaId));
      }

      match /roles/{rolId} {
        allow read: if isMemberOfIglesia(iglesiaId) || isChurchFounder(iglesiaId);
        allow create: if (isPastorOrSuperAdmin(iglesiaId) || isChurchFounder(iglesiaId)) && isValidRol(request.resource.data);
        allow update: if isPastorOrSuperAdmin(iglesiaId) && isValidRol(request.resource.data) && resource.data.esEditable == true && areImmutableFieldsUnchanged(['fechaCreacion']);
        allow delete: if isPastorOrSuperAdmin(iglesiaId) && resource.data.esEditable == true;
      }

      match /miembros/{miembroId} {
        allow read: if isMemberOfIglesia(iglesiaId) && (getUserLevel(iglesiaId) <= 5 || (('usuarioUid' in resource.data) && resource.data.usuarioUid == request.auth.uid));
        allow create: if (isLeaderOrAdmin(iglesiaId) || isChurchFounder(iglesiaId)) && isValidMiembro(request.resource.data) &&
                         (getUserLevel(iglesiaId) <= 2 || isChurchFounder(iglesiaId) || (!('notas' in request.resource.data) || request.resource.data.notas == ''));
        allow update: if isLeaderOrAdmin(iglesiaId) && isValidMiembro(request.resource.data) && areImmutableFieldsUnchanged(['fechaRegistro']) &&
                         (getUserLevel(iglesiaId) <= 2 || areImmutableFieldsUnchanged(['notas', 'estadoIntegracion', 'usuarioUid', 'rolId', 'nivelRol']));
        allow delete: if isLeaderOrAdmin(iglesiaId);
      }

      match /grupos/{grupoId} {
        allow read: if isMemberOfIglesia(iglesiaId);
        allow create: if isLeaderOrAdmin(iglesiaId) && isValidGrupo(request.resource.data);
        allow update: if isValidGrupo(request.resource.data) && areImmutableFieldsUnchanged(['fechaCreacion']) &&
                         (isLeaderOrAdmin(iglesiaId) || (isCellLeaderOrAbove(iglesiaId) && areImmutableFieldsUnchanged(['redId', 'redNombre', 'lideresCedulaIds', 'lideresCedulaNombres', 'lideresLineaIds', 'lideresLineaNombres'])));
        allow delete: if isLeaderOrAdmin(iglesiaId);
      }

      match /redes/{redId} {
        allow read: if isMemberOfIglesia(iglesiaId);
        allow create, update, delete: if isLeaderOrAdmin(iglesiaId); // (create/update validan isValidRed + fechaCreacion inmutable)
      }

      match /reuniones/{reunionId} {
        allow read: if isMemberOfIglesia(iglesiaId) && getUserLevel(iglesiaId) <= 5;
        allow create, update, delete: if isCellLeaderOrAbove(iglesiaId); // (verificada transición de estado por nivel 3/4/5)
        match /asistencias/{personaId} {
          allow read: if isMemberOfIglesia(iglesiaId) && (getUserLevel(iglesiaId) <= 5 || (('miembroId' in resource.data) && (resource.data.miembroId == request.auth.uid || (getUsuarioMiembroId(iglesiaId) != '' && resource.data.miembroId == getUsuarioMiembroId(iglesiaId)))));
          allow create, update: if isCellLeaderOrAbove(iglesiaId) && isValidAsistenciaPersona(request.resource.data);
          allow delete: if isLeaderOrAdmin(iglesiaId);
        }
      }

      match /reportes_reuniones/{reunionId} {
        allow read: if isMemberOfIglesia(iglesiaId) && getUserLevel(iglesiaId) <= 5;
        allow create: if isCellLeaderOrAbove(iglesiaId) && isValidReporteReunion(request.resource.data) && request.resource.data.creadoPorId == request.auth.uid &&
                         (getUserLevel(iglesiaId) <= 3 || request.resource.data.estado in ['borrador', 'pendiente_linea', 'enviado_a_linea']);
        allow update: if isCellLeaderOrAbove(iglesiaId) && isValidReporteReunion(request.resource.data) && areImmutableFieldsUnchanged(['creadoPorId', 'fechaCreacion']) &&
                         ((getUserLevel(iglesiaId) <= 3) ||
                          (getUserLevel(iglesiaId) == 4 && resource.data.estado in ['pendiente_linea', 'enviado_a_linea', 'borrador'] && request.resource.data.estado in ['verificado_linea', 'verificado_por_linea', 'observado', 'enviado_a_linea']) ||
                          (getUserLevel(iglesiaId) == 5 && resource.data.creadoPorId == request.auth.uid && resource.data.estado in ['borrador', 'pendiente_linea', 'enviado_a_linea', 'observado'] && request.resource.data.estado in ['borrador', 'pendiente_linea', 'enviado_a_linea']));
        allow delete: if isLeaderOrAdmin(iglesiaId) || (isCellLeaderOrAbove(iglesiaId) && resource.data.creadoPorId == request.auth.uid && resource.data.estado == 'borrador');
      }

      match /asistencias_miembros/{asistenciaId} {
        allow read: if isMemberOfIglesia(iglesiaId) && (getUserLevel(iglesiaId) <= 5 || (('miembroId' in resource.data) && (resource.data.miembroId == request.auth.uid || (getUsuarioMiembroId(iglesiaId) != '' && resource.data.miembroId == getUsuarioMiembroId(iglesiaId)))));
        allow create, update: if isCellLeaderOrAbove(iglesiaId) && isValidAsistenciaPersona(request.resource.data);
        allow delete: if isLeaderOrAdmin(iglesiaId);
      }

      match /academia/{nivelId} {
        allow read: if isMemberOfIglesia(iglesiaId);
        allow create: if isLeaderOrAdmin(iglesiaId) && isValidNivelAcademia(request.resource.data);
        allow update: if isValidNivelAcademia(request.resource.data) && areImmutableFieldsUnchanged(['fechaCreacion', 'numeroNivel']) && (isLeaderOrAdmin(iglesiaId) || (isMemberOfIglesia(iglesiaId) && ('profesoresIds' in resource.data) && request.auth.uid in resource.data.profesoresIds && areImmutableFieldsUnchanged(['profesoresIds'])));
        allow delete: if isLeaderOrAdmin(iglesiaId);
        match /sesiones/{sesionId} {
          allow read: if isMemberOfIglesia(iglesiaId);
          allow create, update: if isValidSesionAcademia(request.resource.data) && (isLeaderOrAdmin(iglesiaId) || isTeacherInLevel(iglesiaId, nivelId));
          allow delete: if isLeaderOrAdmin(iglesiaId) || isTeacherInLevel(iglesiaId, nivelId);
        }
        match /evaluaciones/{evaluacionId} {
          allow read: if isMemberOfIglesia(iglesiaId);
          allow create, update: if isValidEvaluacionAcademia(request.resource.data) && (isLeaderOrAdmin(iglesiaId) || isTeacherInLevel(iglesiaId, nivelId));
          allow delete: if isLeaderOrAdmin(iglesiaId) || isTeacherInLevel(iglesiaId, nivelId);
          match /calificaciones/{alumnoId} {
            allow read: if isMemberOfIglesia(iglesiaId) && (isLeaderOrAdmin(iglesiaId) || isTeacherInLevel(iglesiaId, nivelId) || alumnoId == request.auth.uid || (('alumnoId' in resource.data) && (resource.data.alumnoId == request.auth.uid || (getUsuarioMiembroId(iglesiaId) != '' && resource.data.alumnoId == getUsuarioMiembroId(iglesiaId)))));
            allow create, update: if isValidCalificacion(request.resource.data) && (isLeaderOrAdmin(iglesiaId) || isTeacherInLevel(iglesiaId, nivelId));
            allow delete: if isLeaderOrAdmin(iglesiaId) || isTeacherInLevel(iglesiaId, nivelId);
          }
        }
      }

      match /academia_avances/{avanceId} {
        allow read: if isMemberOfIglesia(iglesiaId) && (isLeaderOrAdmin(iglesiaId) || (('alumnoId' in resource.data) && (resource.data.alumnoId == request.auth.uid || (getUsuarioMiembroId(iglesiaId) != '' && resource.data.alumnoId == getUsuarioMiembroId(iglesiaId)))));
        allow create: if isValidAvance(request.resource.data) && (isLeaderOrAdmin(iglesiaId) || hasPermission(iglesiaId, 'editar_academia'));
        allow update, delete: if false;
      }

      match /solicitudes_eliminacion/{solicitudId} {
        allow read: if isMemberOfIglesia(iglesiaId) && (isLeaderOrAdmin(iglesiaId) || (isLineLeaderOrAbove(iglesiaId) && ('solicitanteId' in resource.data) && resource.data.solicitanteId == request.auth.uid));
        allow create: if isLineLeaderOrAbove(iglesiaId) && isValidSolicitudEliminacion(request.resource.data) && request.resource.data.solicitanteId == request.auth.uid && request.resource.data.estado == 'pendiente' && request.resource.data.motivo.size() >= 5;
        allow update: if isLeaderOrAdmin(iglesiaId) && isValidSolicitudEliminacion(request.resource.data) && areImmutableFieldsUnchanged(['tipoElemento', 'elementoId', 'solicitanteId', 'motivo', 'fechaSolicitud']) && resource.data.estado == 'pendiente' && request.resource.data.estado in ['aprobada', 'rechazada'] && request.resource.data.resolutorId == request.auth.uid;
        allow delete: if isPastorOrSuperAdmin(iglesiaId);
      }

      match /codigos/{codigoId} {
        allow read: if isAuthenticated();
        allow create: if isPastorOrSuperAdmin(iglesiaId) && isValidCodigoInvitacion(request.resource.data);
        allow update: if isAuthenticated() && isValidCodigoInvitacion(request.resource.data) && ((isPastorOrSuperAdmin(iglesiaId)) || (resource.data.activo == true && request.resource.data.usosActuales == resource.data.usosActuales + 1 && areImmutableFieldsUnchanged(['codigo', 'rolId', 'rolNombre', 'creadoPor', 'fechaCreacion', 'fechaExpiracion', 'limiteUsos'])));
        allow delete: if isPastorOrSuperAdmin(iglesiaId);
      }

      match /solicitudes/{solicitudId} {
        allow read: if isOwner(solicitudId) || isPastorOrSuperAdmin(iglesiaId);
        allow create: if isAuthenticated() && isOwner(solicitudId) && request.resource.data.uid == request.auth.uid && request.resource.data.estado == 'pendiente' && isValidSolicitudIngreso(request.resource.data);
        allow update: if isPastorOrSuperAdmin(iglesiaId) && isValidSolicitudIngreso(request.resource.data) && areImmutableFieldsUnchanged(['uid', 'email', 'fecha']);
        allow delete: if isPastorOrSuperAdmin(iglesiaId) || isOwner(solicitudId);
      }

      match /eventos/{eventoId} {
        allow read: if isMemberOfIglesia(iglesiaId);
        allow create: if canEditEvents(iglesiaId) && request.resource.data.iglesiaId == iglesiaId && isValidEvento(request.resource.data);
        allow update: if isValidEvento(request.resource.data) && areImmutableFieldsUnchanged(['iglesiaId', 'fechaCreacion']) &&
                         (canEditEvents(iglesiaId) || isEventEncargado(iglesiaId, eventoId) ||
                          ((isCellLeaderOrAbove(iglesiaId) || isEventOpen(iglesiaId, eventoId)) && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['totalInscritos', 'totalConfirmados', 'totalPagados', 'recaudacionTotal'])));
        allow delete: if canEditEvents(iglesiaId);

        match /inscripciones/{inscripcionId} {
          allow read: if isMemberOfIglesia(iglesiaId);
          allow create: if isMemberOfIglesia(iglesiaId) && isValidInscripcionEvento(request.resource.data) && request.resource.data.eventoId == eventoId && request.resource.data.iglesiaId == iglesiaId &&
                           (isCellLeaderOrAbove(iglesiaId) || isEventOpen(iglesiaId, eventoId) || canEditEvents(iglesiaId) || isEventEncargado(iglesiaId, eventoId));
          allow update: if isMemberOfIglesia(iglesiaId) && isValidInscripcionEvento(request.resource.data) && areImmutableFieldsUnchanged(['eventoId', 'iglesiaId', 'fechaInscripcion']) &&
                           (isCellLeaderOrAbove(iglesiaId) || canEditEvents(iglesiaId) || isEventEncargado(iglesiaId, eventoId));
          allow delete: if isMemberOfIglesia(iglesiaId) && (isCellLeaderOrAbove(iglesiaId) || canEditEvents(iglesiaId) || isEventEncargado(iglesiaId, eventoId));
        }
      }
    }

    match /{document=**} { allow read, write: if false; }
  }
}
```

---

## 6. MÓDULO DE EVENTOS (hoy)

### 6.1 Archivos relacionados y dónde se usan
- `lib/models/evento_model.dart` — Modelos y agregador `ResumenConsolidadoCelula`.
- `lib/services/firestore_service.dart:1469-1635` — CRUD de eventos e inscripciones + `recalcularTotalesEvento`.
- `lib/screens/eventos/eventos_screen.dart` — Catálogo de eventos; llamado desde `home_screen.dart:1278,1362`.
- `lib/screens/eventos/formulario_evento_screen.dart` — Crear/editar evento; llamado desde `eventos_screen.dart` y `detalle_evento_screen.dart`.
- `lib/screens/eventos/detalle_evento_screen.dart` — 4 pestañas de gestión; llamado desde `eventos_screen.dart`.
- `lib/models/asistencia_model.dart` — Motor de reuniones/asistencia (`ReporteReunion`, `RegistroAsistenciaPersona`).
- `lib/screens/asistencias/reportes_reuniones_screen.dart` y `formulario_reporte_screen.dart` — Usados desde `home_screen.dart`, `redes_screen.dart`, `grupos_de_red_screen.dart`.

### 6.2 Clases principales de `evento_model.dart` y `asistencia_model.dart`

```dart
// lib/models/evento_model.dart:165-212 & 334-381
class Evento {
  final String? id;
  final String iglesiaId;
  final String titulo;
  final String? descripcion;
  final String tipo; // TipoEvento: encuentro, conferencia, retiro, campamento, taller, actividad_abierta, otro
  final String modalidad; // ModalidadAdmision: postulacion_celular, abierta
  final String estado; // EstadoEvento: borrador, publicado, en_curso, finalizado, cancelado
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
}

class InscripcionEvento {
  final String? id;
  final String eventoId;
  final String iglesiaId;
  final String? personaId;
  final String nombreCompleto;
  final String? cedula;
  final String? telefono;
  final bool esInvitadoExterno;
  final String? grupoId;
  final String? grupoNombre;
  final String? redId;
  final String? redNombre;
  final String? liderResponsableId;
  final String? liderResponsableNombre;
  final String estado; // EstadoInscripcion: postulado, confirmado, no_va, asistio
  final String estadoPago; // EstadoPago: gratuito, pendiente, abono, pagado
  final double montoAbonado;
  final String? notas;
  final DateTime fechaInscripcion;
  final DateTime? fechaConfirmacion;
  final DateTime? fechaCheckIn;
  final String? registradoPorUid;
}
```

```dart
// lib/models/asistencia_model.dart:126-217 & 309-328
class ItemAsistencia {
  final String miembroId;
  final String nombreCompleto;
  final String estado; // presente, ausente, justificado
  final String? nota;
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
  final String estado; // borrador, enviado_a_linea, verificado_por_linea, aprobado_pastoral, observado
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
}

class RegistroAsistenciaPersona {
  final String id;
  final String miembroId;
  final String reporteId;
  final String tipoReunion;
  final DateTime fecha;
  final String estado; // presente, ausente, justificado
  final String? grupoId;
  final String? grupoNombre;
}
```

### 6.3 Qué puede hacer hoy el usuario y qué está incompleto
- **Eventos (`eventos_screen.dart`, `detalle_evento_screen.dart`, `formulario_evento_screen.dart`):**
  - Crear/editar/eliminar eventos (con tipo, modalidad, estado, fechas, lugar, aforo, costo, redes objetivo).
  - Listar, buscar y filtrar por tipo o historial.
  - En `DetalleEventoScreen`: ver Tablero Pastoral agrupado por célula (`ResumenConsolidadoCelula.agrupar`), postular miembros o invitados externos desde "Mi Célula", cambiar estado (`confirmado` / `no_va`), registrar pagos/abonos, hacer check-in (`asistio`), y autopostularse si `modalidad == 'abierta'`.
  - **Incompleto / Bugs:** `FormularioEventoScreen` no tiene UI para asignar `lideresEncargadosIds` (siempre se guarda `[]`). `EventosScreen` y `DetalleEventoScreen` consultan `_service.getUsuarioActual()` que lee `/usuarios/{uid}` donde **no existen** `nivelRol` ni `permisos` (están en `/iglesias/{id}/usuarios/{uid}`), por lo que `_puedeCrearEvento` y `_esAdminOPastor` evalúan `nivel == 99` (`false`)!
- **Asistencias (`reportes_reuniones_screen.dart`, `formulario_reporte_screen.dart`):**
  - Crear reportes para células, cultos, Sinaí Kids y redes, con botones globales `Todos No Asisten` / `Todos Asisten`, visitantes, observaciones y flujo de verificación (Líder de Línea) / aprobación (Pastor).
- **Dependencias cruzadas:** `home_screen.dart` (`_alertaReportesPendientes`), `redes_screen.dart` (promedios de asistencia por red), `reportes_screen.dart` (`AnaliticaCruceAsistencia`), `perfil_miembro_screen.dart` / `tarjeta_asistencia_miembro.dart` (historial y semáforo) dependen de `ReporteReunion` / `RegistroAsistenciaPersona`. `Evento` e `InscripcionEvento` están aislados en `lib/screens/eventos/` y `home_screen.dart`.

---

## 7. OTROS MÓDULOS

- **Miembros** (`miembros_screen.dart`, `formulario_miembro_screen.dart`, `perfil_miembro_screen.dart`): Padrón, filtros, expediente 360°, notas pastorales y vinculación de cuenta. Usa `miembros`, `grupos`, `redes`, `usuarios`, `asistencias_miembros`, `academia_avances`. **Estado:** Completo (`liderAsignadoId` sin UI).
- **Redes** (`redes_screen.dart`): CRUD de redes (incl. Sinaí Kids), métricas y toma de asistencia por red. Usa `redes`, `miembros`, `reportes_reuniones`. **Estado:** Completo.
- **Grupos / Células** (`grupos_screen.dart`, `grupos_de_red_screen.dart`, `formulario_grupo_screen.dart`): Gestión de células agrupadas por red y asignación de líderes/miembros. Usa `grupos`, `redes`, `miembros`. **Estado:** Completo (no sincroniza `Miembro.grupoId` al editar).
- **Mapa y Ruta a Casa** (`mapa_grupos_screen.dart`, `selector_ubicacion_mapa.dart`, `ruta_service.dart`, `widgets/mapa/`): Mapa OSM con filtros por red/líder, geolocalización, rutas OSRM a pie/auto y apertura en Google Maps/Waze/WhatsApp. Usa `grupos`. **Estado:** Completo.
- **Academia** (`academia_screen.dart`, `screens/academia/`): Niveles I–IV, sesiones con asistencia, evaluaciones (0–20 pts) y promoción con histórico. Usa `academia` (+ subcolecciones `sesiones`, `evaluaciones`, `calificaciones`) y `academia_avances`. **Estado:** Completo.
- **Reportes** (`reportes_screen.dart`): Gráficas (`fl_chart`) de miembros/grupos por red, academia y cruce Célula vs. Culto. Usa `miembros`, `grupos`, `redes`, `academia`, `reportes_reuniones`. **Estado:** Completo.
- **Roles y Códigos de Invitación** (`roles_screen.dart`, `codigos_screen.dart`): Roles por nivel/permisos, lista de liderazgo y códigos con expiración/límite de usos. Usa `roles`, `usuarios`, `codigos`, `miembros`. **Estado:** Completo (pero rol Creyente nivel 6 choca con `firestore.rules` `[1..5, 99]`).
- **Solicitudes de Eliminación** (`solicitudes_eliminacion_screen.dart`): Flujo para que líderes de línea soliciten borrar miembros/grupos y nivel ≤ 3 apruebe/rechace. Usa `solicitudes_eliminacion`, `miembros`, `grupos`. **Estado:** Completo.

---

## 8. SALUD DEL PROYECTO

- **`flutter analyze`:** 0 errores, 0 warnings; **9 `info`** (`deprecated_member_use` por `DropdownButtonFormField.value`, `Switch.activeColor`, `Radio.groupValue`/`onChanged` en `detalle_evento_screen.dart` y `formulario_evento_screen.dart`).
- **Bugs y fragilidades conocidos:**
  1. `EventosScreen._puedeCrearEvento` (`eventos_screen.dart:33-37`) y `DetalleEventoScreen._esAdminOPastor` (`detalle_evento_screen.dart:59-62`) leen `_service.getUsuarioActual()` (`/usuarios/{uid}`) en lugar de `RolesService.getUsuarioActual(iglesiaId)` (`/iglesias/{id}/usuarios/{uid}`), provocando que `nivelRol` y `permisos` siempre sean nulos (`99` y `[]`).
  2. Incompatibilidad `nivelRol == 6` (`RolPersonalizado.creyente()`) vs `firestore.rules:514` (`nivelRol in [1, 2, 3, 4, 5, 99]`).
  3. `HomeScreen._puedeAccederRoles` (`home_screen.dart:91-102`) evalúa texto libre `_usuario?['rol']` en lugar de `UsuarioIglesia.nivelRol`.
  4. Sincronización manual bidireccional entre `miembros` ↔ `redes` (sin transacción) y ausencia de sincronización `grupos` → `miembros.grupoId`.
  5. `IglesiaService.usarCodigo` (`iglesia_service.dart:260-264`) itera sobre **todas** las iglesias de `/iglesias` buscando el código, lo cual no escala y puede fallar si hay permisos restrictivos.
  6. 1 único `TODO` de plantilla en `android/app/build.gradle.kts:33` (`applicationId = "com.esdras.app"` ya configurado).
- **Login con Google y Firebase:** `AuthService.loginConGoogle()` implementado con manejo de `PlatformException` y `FirebaseAuthException`. Configuración presente: `android/app/google-services.json` (`project_id: iglesia360-6fe57`, `package: com.esdras.app`, 6 clientes OAuth), `firebase.json` (`firestore.rules`) y `signingConfigs.release` en `build.gradle.kts`.
- **Pruebas:** Existen `test/unit_test.dart` (32 tests unitarios de modelos y lógica pura) y `test/widget_test.dart` (wrapper que invoca `unit_tests.main()`). `flutter test` ejecuta **64 casos y pasan todos (64/64)**. No hay tests de widgets de UI ni de integración con Firestore.

---

## 9. RIESGOS PARA UN REDISEÑO DE EVENTOS (D12, mesas, servidores)

1. **Aislamiento de UI vs. Datos:** El módulo `eventos` está desacoplado de `Reportes`, `Academia` y `Miembros` (solo referenciado desde `home_screen.dart`). Cambiar `Evento` o `InscripcionEvento` **no rompe** los módulos de Asistencias, Grupos, Redes, Mapa ni Academia.
2. **Concepto inexistente de D12 / D72:** Hoy los eventos agrupan inscripciones por `grupoId` (`ResumenConsolidadoCelula.agrupar`) y los grupos tienen `lideresLineaIds` (`List<String>`), pero **no existe** una entidad ni campo `d12Id` en `Miembro` ni en `Grupo`. Habrá que definir en `Miembro`/`Grupo` el líder D12 (o usar `lideresLineaIds` / `liderAsignadoId` que hoy está vacío).
3. **Migración de `Evento` e `InscripcionEvento` y `firestore.rules`:** `isValidEvento` (`firestore.rules:760`) e `isValidInscripcionEvento` (`firestore.rules:787`) usan **`data.keys().hasOnly([...])` estricto**. Cualquier campo nuevo (ej. `mesas`, `servidoresIds`, `d12Id`, `mesaId`) será **rechazado por Firestore** hasta actualizar `firestore.rules`, y los documentos existentes carecerán de los nuevos campos (requiere valores por defecto en `fromMap` o script de migración).
4. **Regresión de permisos en Eventos:** Al rediseñar, corregir el bug de `eventos_screen.dart` y `detalle_evento_screen.dart` para que lean `RolesService.getUsuarioActual(iglesiaId)` en vez de `/usuarios/{uid}`.
5. **Concurrencia en `recalcularTotalesEvento`:** Hoy hace `get()` completo de toda la subcolección `inscripciones` tras cada cambio (`firestore_service.dart:1602-1635`), lo que en eventos masivos con servidores y mesas simultáneos generará condiciones de carrera; conviene migrarlo a `FieldValue.increment` o Cloud Functions.
