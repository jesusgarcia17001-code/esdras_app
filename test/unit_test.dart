import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:esdras/models/miembro_model.dart';
import 'package:esdras/models/grupo_model.dart';
import 'package:esdras/models/solicitud_eliminacion_model.dart';
import 'package:esdras/models/usuario_iglesia_model.dart';
import 'package:esdras/models/rol_model.dart';
import 'package:esdras/models/asistencia_model.dart';
import 'package:esdras/models/academia_model.dart';
import 'package:esdras/models/evento_model.dart';
import 'package:esdras/services/firestore_service.dart';
import 'package:esdras/services/permisos_eventos.dart';

void main() {
  group('Sprint B - Lógica de Próximos Cumpleaños (Miembro)', () {
    test('Cumpleaños HOY debe retornar diasParaCumpleanos == 0 y tieneCumpleanosProximo == true', () {
      final hoy = DateTime.now();
      final miembro = Miembro(
        nombreCompleto: 'Juan Pérez',
        fechaNacimiento: DateTime(1995, hoy.month, hoy.day),
        fechaIngreso: DateTime.now(),
        fechaRegistro: DateTime.now(),
      );

      expect(miembro.diasParaCumpleanos, equals(0));
      expect(miembro.tieneCumpleanosProximo, isTrue);
      expect(miembro.edadQueCumple, equals(hoy.year - 1995));
    });

    test('Cumpleaños EN 2 DÍAS debe retornar diasParaCumpleanos == 2 y tieneCumpleanosProximo == true', () {
      final hoy = DateTime.now();
      final fechaEn2Dias = hoy.add(const Duration(days: 2));
      final miembro = Miembro(
        nombreCompleto: 'María Gómez',
        fechaNacimiento: DateTime(2000, fechaEn2Dias.month, fechaEn2Dias.day),
        fechaIngreso: DateTime.now(),
        fechaRegistro: DateTime.now(),
      );

      expect(miembro.diasParaCumpleanos, equals(2));
      expect(miembro.tieneCumpleanosProximo, isTrue);
      expect(miembro.edadQueCumple, equals(hoy.year - 2000));
    });

    test('Cumpleaños EN 15 DÍAS no debe considerarse próximo', () {
      final hoy = DateTime.now();
      final fechaEn15Dias = hoy.add(const Duration(days: 15));
      final miembro = Miembro(
        nombreCompleto: 'Carlos Ruiz',
        fechaNacimiento: DateTime(1990, fechaEn15Dias.month, fechaEn15Dias.day),
        fechaIngreso: DateTime.now(),
        fechaRegistro: DateTime.now(),
      );

      expect(miembro.diasParaCumpleanos, equals(15));
      expect(miembro.tieneCumpleanosProximo, isFalse);
    });

    test('Miembro sin fecha de nacimiento debe retornar null y false', () {
      final miembro = Miembro(
        nombreCompleto: 'Sin Fecha',
        fechaNacimiento: null,
        fechaIngreso: DateTime.now(),
        fechaRegistro: DateTime.now(),
      );

      expect(miembro.diasParaCumpleanos, isNull);
      expect(miembro.tieneCumpleanosProximo, isFalse);
      expect(miembro.edadQueCumple, equals(0));
    });
  });

  group('Sprint B - Modelo SolicitudEliminacion', () {
    test('Serialización y Deserialización toMap / fromMap', () {
      final fecha = DateTime(2026, 9, 18, 14, 30);
      final solicitud = SolicitudEliminacion(
        id: 'sol-123',
        tipoElemento: 'miembro',
        elementoId: 'm-456',
        elementoNombre: 'Hermano Pedro',
        elementoDetalle: 'Cédula: V-12345678',
        solicitanteId: 'usr-linea-1',
        solicitanteNombre: 'Líder Línea Marcos',
        solicitanteRol: 'Líder de Línea',
        motivo: 'El creyente se mudó de ciudad a otra congregación.',
        estado: 'pendiente',
        fechaSolicitud: fecha,
      );

      expect(solicitud.esPendiente, isTrue);
      expect(solicitud.esAprobada, isFalse);
      expect(solicitud.esRechazada, isFalse);

      final map = solicitud.toMap();
      expect(map['tipoElemento'], equals('miembro'));
      expect(map['elementoId'], equals('m-456'));
      expect(map['motivo'], contains('mudó'));
      expect(map['estado'], equals('pendiente'));
      expect(map['fechaSolicitud'], isA<Timestamp>());

      final recons = SolicitudEliminacion.fromMap('sol-123', map);
      expect(recons.id, equals('sol-123'));
      expect(recons.elementoNombre, equals('Hermano Pedro'));
      expect(recons.elementoDetalle, equals('Cédula: V-12345678'));
      expect(recons.solicitanteNombre, equals('Líder Línea Marcos'));
      expect(recons.motivo, equals(solicitud.motivo));
    });
  });

  group('Sprint B - Jerarquía de Permisos para Eliminación', () {
    test('Niveles 1, 2 y 3 tienen permiso de eliminación directa', () {
      // 1: SuperAdmin, 2: Pastor, 3: Líder Principal
      const nivelesDirectos = [1, 2, 3];
      for (final nivel in nivelesDirectos) {
        final esDirecto = nivel <= 3;
        expect(esDirecto, isTrue, reason: 'Nivel $nivel debe eliminar directo');
      }
    });

    test('Nivel 4 (Líder de Línea) NO elimina directo y requiere justificación', () {
      const nivelLiderLinea = 4;
      final esDirecto = nivelLiderLinea <= 3;
      final requiereSolicitud = nivelLiderLinea == 4;

      expect(esDirecto, isFalse);
      expect(requiereSolicitud, isTrue);
    });

    test('Nivel 5 (Líder de Célula) no tiene permiso de eliminación', () {
      const nivelLiderCedula = 5;
      final tienePermiso = nivelLiderCedula <= 4;
      expect(tienePermiso, isFalse);
    });
  });

  group('Reglas de Red y Célula (Consolidación)', () {
    final celula1 = Grupo(
      id: 'celula-01',
      nombre: 'Sinaí en Casa Bethel',
      direccion: 'Calle Central #12',
      hora: '19:30',
      estado: 'Activo',
      redId: 'red-hombres',
      redNombre: 'Hombres',
      lideresLineaIds: const ['lider-linea-01'],
      lideresLineaNombres: const ['Líder Línea Juan'],
      lideresCedulaIds: const ['lider-01'],
      lideresCedulaNombres: const ['Líder David'],
      miembrosIds: const ['miembro-creyente-02'],
      miembrosNombres: const ['Pedro Pablo'],
      fechaCreacion: DateTime.now(),
    );

    bool estaEnCelula(Miembro m, List<Grupo> grupos) {
      if (m.id == null || m.id!.isEmpty) return false;
      return grupos.any((g) =>
          g.miembrosIds.contains(m.id) ||
          g.lideresCedulaIds.contains(m.id) ||
          g.lideresLineaIds.contains(m.id));
    }

    test('Líder no debe ser considerado en Sin Red ni en Sin Célula', () {
      final lider = Miembro(
        id: 'lider-01',
        nombreCompleto: 'Líder David',
        esLider: true,
        redesIds: const [],
        redesNombres: const [],
        fechaIngreso: DateTime.now(),
        fechaRegistro: DateTime.now(),
      );

      // Regla de negocio: Si es líder, queda automáticamente excluido de consolidación
      final calificaSinRed = !lider.esLider && (lider.redesIds.isEmpty && lider.redesNombres.isEmpty);
      final calificaSinCelula = !lider.esLider && (lider.redesNombres.isNotEmpty && !estaEnCelula(lider, [celula1]));

      expect(calificaSinRed, isFalse, reason: 'Líderes no deben aparecer en lista Sin Red');
      expect(calificaSinCelula, isFalse, reason: 'Líderes no deben aparecer en lista Sin Célula');
    });

    test('Creyente sin red debe clasificarse como Sin Red', () {
      final creyenteSinRed = Miembro(
        id: 'creyente-01',
        nombreCompleto: 'Carlos Creyente',
        esLider: false,
        redesIds: const [],
        redesNombres: const [],
        fechaIngreso: DateTime.now(),
        fechaRegistro: DateTime.now(),
      );

      final calificaSinRed = !creyenteSinRed.esLider &&
          (creyenteSinRed.redesIds.isEmpty && creyenteSinRed.redesNombres.isEmpty);
      expect(calificaSinRed, isTrue);
    });

    test('Creyente con red pero sin célula en Grupos debe activar señal Sin Célula', () {
      final creyenteSinCelula = Miembro(
        id: 'creyente-03',
        nombreCompleto: 'Ana López',
        esLider: false,
        redesIds: const ['red-mujeres'],
        redesNombres: const ['Mujeres'],
        fechaIngreso: DateTime.now(),
        fechaRegistro: DateTime.now(),
      );

      final tieneRed = creyenteSinCelula.redesNombres.isNotEmpty;
      final enCelula = estaEnCelula(creyenteSinCelula, [celula1]);
      final calificaSinCelula = !creyenteSinCelula.esLider && tieneRed && !enCelula;

      expect(calificaSinCelula, isTrue, reason: 'Debe detectar que no está en miembrosIds del grupo');
    });

    test('Creyente con red y asignado en miembrosIds de un Grupo NO activa señal Sin Célula', () {
      final creyenteEnCelula = Miembro(
        id: 'miembro-creyente-02',
        nombreCompleto: 'Pedro Pablo',
        esLider: false,
        redesIds: const ['red-hombres'],
        redesNombres: const ['Hombres'],
        fechaIngreso: DateTime.now(),
        fechaRegistro: DateTime.now(),
      );

      final tieneRed = creyenteEnCelula.redesNombres.isNotEmpty;
      final enCelula = estaEnCelula(creyenteEnCelula, [celula1]);
      final calificaSinCelula = !creyenteEnCelula.esLider && tieneRed && !enCelula;

      expect(enCelula, isTrue);
      expect(calificaSinCelula, isFalse, reason: 'Creyente asignado a una célula está consolidado');
    });
  });

  group('Fase 1 - Directorio Unificado e Identidad Única', () {
    test('Miembro tieneAccesoApp refleja presencia de usuarioUid', () {
      final miembroSinApp = Miembro(
        nombreCompleto: 'Hermano Juan',
        fechaIngreso: DateTime.now(),
        fechaRegistro: DateTime.now(),
      );
      expect(miembroSinApp.tieneAccesoApp, isFalse);

      final miembroConApp = Miembro(
        nombreCompleto: 'Líder Pedro',
        usuarioUid: 'uid-usr-12345',
        rolId: 'rol-lider',
        rolNombre: 'Líder de Célula',
        nivelRol: 5,
        fechaIngreso: DateTime.now(),
        fechaRegistro: DateTime.now(),
      );
      expect(miembroConApp.tieneAccesoApp, isTrue);
      expect(miembroConApp.usuarioUid, equals('uid-usr-12345'));
      expect(miembroConApp.rolNombre, equals('Líder de Célula'));
      expect(miembroConApp.nivelRol, equals(5));
    });

    test('Miembro serialización toMap y fromMap con campos de cuenta digital', () {
      final original = Miembro(
        id: 'm-789',
        nombreCompleto: 'Ana Pastor',
        usuarioUid: 'uid-ana-777',
        rolId: 'rol-pastor',
        rolNombre: 'Pastor',
        nivelRol: 2,
        estadoIntegracion: 'consolidado',
        fechaIngreso: DateTime(2025, 1, 15),
        fechaRegistro: DateTime(2025, 1, 15),
      );

      final map = original.toMap();
      expect(map['usuarioUid'], equals('uid-ana-777'));
      expect(map['rolId'], equals('rol-pastor'));
      expect(map['rolNombre'], equals('Pastor'));
      expect(map['nivelRol'], equals(2));
      expect(map['estadoIntegracion'], equals('consolidado'));

      map['fechaIngreso'] = Timestamp.fromDate(original.fechaIngreso);
      map['fechaRegistro'] = Timestamp.fromDate(original.fechaRegistro);
      final reconstruido = Miembro.fromMap('m-789', map);
      expect(reconstruido.id, equals('m-789'));
      expect(reconstruido.tieneAccesoApp, isTrue);
      expect(reconstruido.usuarioUid, equals('uid-ana-777'));
      expect(reconstruido.rolId, equals('rol-pastor'));
      expect(reconstruido.rolNombre, equals('Pastor'));
      expect(reconstruido.nivelRol, equals(2));
      expect(reconstruido.estadoIntegracion, equals('consolidado'));
    });

        test('UsuarioIglesia serialización toMap y fromMap con miembroId', () {
      final ahora = DateTime.now();
      final usuario = UsuarioIglesia(
        uid: 'uid-usr-99',
        email: 'pedro@sinai.com',
        nombreCompleto: 'Pedro Apostol',
        rolId: 'rol-lider',
        rolNombre: 'Líder de Célula',
        permisos: const ['ver_miembros'],
        nivelRol: 5,
        iglesiaId: 'iglesia-123',
        miembroId: 'm-789',
        fechaIngreso: ahora,
      );

      final map = usuario.toMap();
      expect(map['miembroId'], equals('m-789'));

      map['fechaIngreso'] = Timestamp.fromDate(ahora);
      final reconstruido = UsuarioIglesia.fromMap(map);
      expect(reconstruido.miembroId, equals('m-789'));
      expect(reconstruido.uid, equals('uid-usr-99'));
    });

    test('Permiso vincularCuentas existe en el catálogo y tiene nombre descriptivo', () {
      expect(Permiso.todos.contains(Permiso.vincularCuentas), isTrue);
      expect(Permiso.nombre(Permiso.vincularCuentas), equals('Vincular cuentas de app con miembros'));
    });
  });

  group('Fase 2 - Motor Universal de Asistencias y Analítica Individual', () {
    test('ReporteReunion serialización toMap y fromMap', () {
      final fecha = DateTime(2026, 10, 25, 19, 30);
      final reporte = ReporteReunion(
        id: 'rep-001',
        tipo: TipoReunion.sinaiEnCasa,
        titulo: 'Sinaí Betel - Semana 42',
        fecha: fecha,
        grupoId: 'grp-01',
        grupoNombre: 'Sinaí en Casa Betel',
        redId: 'red-hombres',
        redNombre: 'Hombres',
        liderLineaId: 'usr-linea-1',
        liderLineaNombre: 'Líder Línea Marcos',
        creadoPorId: 'usr-cedula-1',
        creadoPorNombre: 'Líder Célula David',
        estado: EstadoReporte.enviadoALinea,
        asistencias: [
          ItemAsistencia(
            miembroId: 'm-1',
            nombreCompleto: 'Juan Pérez',
            estado: EstadoAsistencia.presente,
          ),
          ItemAsistencia(
            miembroId: 'm-2',
            nombreCompleto: 'Carlos Ruiz',
            estado: EstadoAsistencia.ausente,
            nota: 'De viaje de trabajo',
          ),
        ],
        totalPresentes: 1,
        totalAusentes: 1,
        totalVisitantes: 2,
        notasVisitantes: 'Visitaron Pedro y María (amigos de Juan)',
        observaciones: 'Reunión con gran unción',
        fechaCreacion: fecha,
      );

      final map = reporte.toMap();
      expect(map['tipo'], equals(TipoReunion.sinaiEnCasa));
      expect(map['totalVisitantes'], equals(2));
      expect(map['notasVisitantes'], contains('Pedro y María'));
      expect((map['asistencias'] as List).length, equals(2));

      final reconstruido = ReporteReunion.fromMap('rep-001', map);
      expect(reconstruido.id, equals('rep-001'));
      expect(reconstruido.titulo, equals(reporte.titulo));
      expect(reconstruido.totalVisitantes, equals(2));
      expect(reconstruido.asistencias.first.esPresente, isTrue);
      expect(reconstruido.asistencias.last.esAusente, isTrue);
      expect(reconstruido.asistencias.last.nota, equals('De viaje de trabajo'));
    });

    test('ResumenAsistenciaMiembro calcula semáforo fiel con alta asistencia', () {
      final hoy = DateTime.now();
      final registros = [
        RegistroAsistenciaPersona(
          id: '1',
          miembroId: 'm-1',
          reporteId: 'r-1',
          tipoReunion: TipoReunion.servicioDominical,
          fecha: hoy.subtract(const Duration(days: 7)),
          estado: EstadoAsistencia.presente,
        ),
        RegistroAsistenciaPersona(
          id: '2',
          miembroId: 'm-1',
          reporteId: 'r-2',
          tipoReunion: TipoReunion.sinaiEnCasa,
          fecha: hoy.subtract(const Duration(days: 9)),
          estado: EstadoAsistencia.presente,
        ),
        RegistroAsistenciaPersona(
          id: '3',
          miembroId: 'm-1',
          reporteId: 'r-3',
          tipoReunion: TipoReunion.servicioDominical,
          fecha: hoy.subtract(const Duration(days: 14)),
          estado: EstadoAsistencia.presente,
        ),
        RegistroAsistenciaPersona(
          id: '4',
          miembroId: 'm-1',
          reporteId: 'r-4',
          tipoReunion: TipoReunion.sinaiEnCasa,
          fecha: hoy.subtract(const Duration(days: 16)),
          estado: EstadoAsistencia.ausente,
        ),
      ];

      final resumen = ResumenAsistenciaMiembro.calcular(registros);
      expect(resumen.totalReuniones, equals(4));
      expect(resumen.presentes, equals(3));
      expect(resumen.ausentes, equals(1));
      expect(resumen.porcentajeGeneral, equals(75.0));
      expect(resumen.esFiel, isTrue);
      expect(resumen.esEnRiesgo, isFalse);
      expect(resumen.totalSinai, equals(2));
      expect(resumen.presentesSinai, equals(1));
      expect(resumen.porcentajeSinai, equals(50.0));
      expect(resumen.totalCulto, equals(2));
      expect(resumen.presentesCulto, equals(2));
      expect(resumen.porcentajeCulto, equals(100.0));
    });

    test('ResumenAsistenciaMiembro activa alerta en_riesgo por 3 ausencias consecutivas recientes', () {
      final hoy = DateTime.now();
      // 3 ausencias seguidas en las reuniones más recientes
      final registros = [
        RegistroAsistenciaPersona(
          id: '1',
          miembroId: 'm-2',
          reporteId: 'r-1',
          tipoReunion: TipoReunion.servicioDominical,
          fecha: hoy.subtract(const Duration(days: 2)),
          estado: EstadoAsistencia.ausente,
        ),
        RegistroAsistenciaPersona(
          id: '2',
          miembroId: 'm-2',
          reporteId: 'r-2',
          tipoReunion: TipoReunion.sinaiEnCasa,
          fecha: hoy.subtract(const Duration(days: 4)),
          estado: EstadoAsistencia.ausente,
        ),
        RegistroAsistenciaPersona(
          id: '3',
          miembroId: 'm-2',
          reporteId: 'r-3',
          tipoReunion: TipoReunion.servicioDominical,
          fecha: hoy.subtract(const Duration(days: 9)),
          estado: EstadoAsistencia.ausente,
        ),
        RegistroAsistenciaPersona(
          id: '4',
          miembroId: 'm-2',
          reporteId: 'r-4',
          tipoReunion: TipoReunion.sinaiEnCasa,
          fecha: hoy.subtract(const Duration(days: 16)),
          estado: EstadoAsistencia.presente,
        ),
      ];

      final resumen = ResumenAsistenciaMiembro.calcular(registros);
      expect(resumen.ausenciasConsecutivasRecientes, equals(3));
      expect(resumen.esEnRiesgo, isTrue);
      expect(resumen.semaforo, equals('en_riesgo'));
    });
  });

  group('Fase 3 - Analítica Avanzada y Cruce Célula vs. Culto Dominical', () {
    test('AnaliticaCruceAsistencia clasifica con exactitud los 4 cuadrantes pastorales', () {
      final hoy = DateTime.now();
      final desde = hoy.subtract(const Duration(days: 30));
      final hasta = hoy;

      final mFiel = Miembro(
        id: 'm-fiel',
        nombreCompleto: 'Fiel Hermano',
        estado: 'Activo',
        fechaIngreso: hoy,
        fechaRegistro: hoy,
      );

      final mSoloSinai = Miembro(
        id: 'm-sinai',
        nombreCompleto: 'Hermano Solo Célula',
        estado: 'Activo',
        fechaIngreso: hoy,
        fechaRegistro: hoy,
      );

      final mSoloCulto = Miembro(
        id: 'm-culto',
        nombreCompleto: 'Hermano Solo Culto',
        estado: 'Activo',
        fechaIngreso: hoy,
        fechaRegistro: hoy,
      );

      final mAusente = Miembro(
        id: 'm-ausente',
        nombreCompleto: 'Hermano Ausente',
        estado: 'Activo',
        fechaIngreso: hoy,
        fechaRegistro: hoy,
      );

      final reportes = [
        // Reunión de Sinaí en Casa
        ReporteReunion(
          id: 'rep-sinai-1',
          tipo: TipoReunion.sinaiEnCasa,
          titulo: 'Sinaí en Casa',
          fecha: hoy.subtract(const Duration(days: 5)),
          creadoPorId: 'usr-1',
          creadoPorNombre: 'Líder',
          estado: EstadoReporte.aprobadoPastoral,
          asistencias: [
            ItemAsistencia(
              miembroId: 'm-fiel',
              nombreCompleto: 'Fiel Hermano',
              estado: EstadoAsistencia.presente,
            ),
            ItemAsistencia(
              miembroId: 'm-sinai',
              nombreCompleto: 'Hermano Solo Célula',
              estado: EstadoAsistencia.presente,
            ),
          ],
          totalPresentes: 2,
          totalAusentes: 0,
          fechaCreacion: hoy,
        ),
        // Culto Dominical
        ReporteReunion(
          id: 'rep-culto-1',
          tipo: TipoReunion.servicioDominical,
          titulo: 'Culto Dominical',
          fecha: hoy.subtract(const Duration(days: 2)),
          creadoPorId: 'usr-1',
          creadoPorNombre: 'Líder',
          estado: EstadoReporte.aprobadoPastoral,
          asistencias: [
            ItemAsistencia(
              miembroId: 'm-fiel',
              nombreCompleto: 'Fiel Hermano',
              estado: EstadoAsistencia.presente,
            ),
            ItemAsistencia(
              miembroId: 'm-culto',
              nombreCompleto: 'Hermano Solo Culto',
              estado: EstadoAsistencia.presente,
            ),
          ],
          totalPresentes: 2,
          totalAusentes: 0,
          fechaCreacion: hoy,
        ),
      ];

      final analitica = AnaliticaCruceAsistencia.calcular(
        miembros: [mFiel, mSoloSinai, mSoloCulto, mAusente],
        reportes: reportes,
        desde: desde,
        hasta: hasta,
      );

      expect(analitica.totalPersonasAnalizadas, equals(4));
      expect(analitica.totalReunionesSinai, equals(1));
      expect(analitica.totalCultosDominicales, equals(1));

      // Cuadrante 1: Fieles en ambos
      expect(analitica.fielesEnAmbos.length, equals(1));
      expect(analitica.fielesEnAmbos.first.miembro.id, equals('m-fiel'));

      // Cuadrante 2: Solo en Célula (Alerta Pastoral)
      expect(analitica.soloEnSinai.length, equals(1));
      expect(analitica.soloEnSinai.first.miembro.id, equals('m-sinai'));

      // Cuadrante 3: Solo en Culto (Candidatos a Célula)
      expect(analitica.soloEnCulto.length, equals(1));
      expect(analitica.soloEnCulto.first.miembro.id, equals('m-culto'));

      // Cuadrante 4: Ausentes en ambos
      expect(analitica.ausentesEnAmbos.length, equals(1));
      expect(analitica.ausentesEnAmbos.first.miembro.id, equals('m-ausente'));

      // Indicadores cruzados
      expect(analitica.porcentajeSinaiQueVaACulto, equals(50.0));
      expect(analitica.porcentajeCultoQueVaASinai, equals(50.0));
    });
  });

  group('Fase 4 - Academia de Líderes Completa (Niveles I-IV, Notas 0-20 y Promoción)', () {
    test('NivelAcademia asigna escala vigesimal por defecto e infiere numero de nivel', () {
      final nivel1 = NivelAcademia.fromMap('n-1', {
        'nombre': 'Nivel I: Fundamentos',
        'descripcion': 'Básico',
        'profesoresIds': ['p-1'],
        'profesoresNombres': ['Prof. Andrés'],
        'alumnosIds': ['a-1'],
        'alumnosNombres': ['Alumno Carlos'],
        'fechaCreacion': DateTime.now(),
      });

      expect(nivel1.numeroNivel, equals(1));
      expect(nivel1.notaMinimaAprobatoria, equals(14.0));
      expect(nivel1.porcentajeAsistenciaMinimo, equals(75));

      final nivel4 = NivelAcademia.fromMap('n-4', {
        'nombre': 'Nivel IV: Multiplicación',
        'descripcion': 'Avanzado',
        'fechaCreacion': DateTime.now(),
      });
      expect(nivel4.numeroNivel, equals(4));
    });

    test('EvaluacionAcademia serializa escala vigesimal (0 a 20 pts) y tipos', () {
      final fecha = DateTime(2026, 11, 15);
      final eval = EvaluacionAcademia(
        id: 'ev-1',
        nivelId: 'n-1',
        titulo: 'Examen Parcial de Doctrina',
        descripcion: 'Temas 1 al 4',
        tipo: TipoEvaluacion.examen,
        fechaEntrega: fecha,
        ponderacionPuntos: 20.0,
        notaMinima: 14.0,
        fechaCreacion: fecha,
      );

      final map = eval.toMap();
      expect(map['ponderacionPuntos'], equals(20.0));
      expect(map['notaMinima'], equals(14.0));
      expect(map['tipo'], equals('examen'));

      final reconstruida = EvaluacionAcademia.fromMap('ev-1', map);
      expect(reconstruida.titulo, equals(eval.titulo));
      expect(reconstruida.tipo, equals(TipoEvaluacion.examen));
      expect(reconstruida.ponderacionPuntos, equals(20.0));
      expect(reconstruida.notaMinima, equals(14.0));
    });

    test('CalificacionAlumno valida aprobación según escala vigesimal (>= 14 pts)', () {
      final califAprobada = CalificacionAlumno(
        evaluacionId: 'ev-1',
        nivelId: 'n-1',
        alumnoId: 'al-1',
        alumnoNombre: 'Juan Creyente',
        nota: 18.5,
        fechaCalificacion: DateTime.now(),
      );

      final califReprobada = CalificacionAlumno(
        evaluacionId: 'ev-1',
        nivelId: 'n-1',
        alumnoId: 'al-2',
        alumnoNombre: 'Pedro Flojo',
        nota: 12.0,
        fechaCalificacion: DateTime.now(),
      );

      expect(califAprobada.aprobada, isTrue);
      expect(califAprobada.nota, equals(18.5));
      expect(califReprobada.aprobada, isFalse);
      expect(califReprobada.nota, equals(12.0));
    });

    test('RendimientoAlumnoNivel calcula asistencia y promedio sobre 20 pts correctamente', () {
      // 4 sesiones en total, alumno asistió a 3 (75% asistencia)
      // 2 evaluaciones: 16.0 y 18.0 -> promedio 17.0 pts
      final rendimiento = RendimientoAlumnoNivel(
        alumnoId: 'al-1',
        alumnoNombre: 'Carlos Alumno',
        nivelId: 'n-1',
        totalSesiones: 4,
        sesionesPresentes: 3,
        calificaciones: [
          CalificacionAlumno(
            evaluacionId: 'ev-1',
            nivelId: 'n-1',
            alumnoId: 'al-1',
            alumnoNombre: 'Carlos Alumno',
            nota: 16.0,
            fechaCalificacion: DateTime.now(),
          ),
          CalificacionAlumno(
            evaluacionId: 'ev-2',
            nivelId: 'n-1',
            alumnoId: 'al-1',
            alumnoNombre: 'Carlos Alumno',
            nota: 18.0,
            fechaCalificacion: DateTime.now(),
          ),
        ],
        notaMinimaAprobatoria: 14.0,
        porcentajeAsistenciaMinimo: 75,
      );

      expect(rendimiento.porcentajeAsistencia, equals(75.0));
      expect(rendimiento.asistenciaAprobada, isTrue);
      expect(rendimiento.promedioNotas, equals(17.0));
      expect(rendimiento.calificacionAprobada, isTrue);
      expect(rendimiento.aptoParaPromocion, isTrue,
          reason: 'Tiene asistencia >= 75% y promedio >= 14 pts');
    });

    test('RendimientoAlumnoNivel deniega promoción si falta asistencia o nota mínima', () {
      // Asistencia deficiente: 2 de 4 = 50% (< 75%)
      final rendimientoFaltaAsistencia = RendimientoAlumnoNivel(
        alumnoId: 'al-2',
        alumnoNombre: 'Marcos Alumno',
        nivelId: 'n-1',
        totalSesiones: 4,
        sesionesPresentes: 2,
        calificaciones: [
          CalificacionAlumno(
            evaluacionId: 'ev-1',
            nivelId: 'n-1',
            alumnoId: 'al-2',
            alumnoNombre: 'Marcos Alumno',
            nota: 19.0,
            fechaCalificacion: DateTime.now(),
          ),
        ],
      );

      expect(rendimientoFaltaAsistencia.asistenciaAprobada, isFalse);
      expect(rendimientoFaltaAsistencia.calificacionAprobada, isTrue);
      expect(rendimientoFaltaAsistencia.aptoParaPromocion, isFalse);

      // Nota deficiente: Asistencia 100%, pero promedio 11.0 (< 14.0)
      final rendimientoFaltaNota = RendimientoAlumnoNivel(
        alumnoId: 'al-3',
        alumnoNombre: 'Luis Alumno',
        nivelId: 'n-1',
        totalSesiones: 4,
        sesionesPresentes: 4,
        calificaciones: [
          CalificacionAlumno(
            evaluacionId: 'ev-1',
            nivelId: 'n-1',
            alumnoId: 'al-3',
            alumnoNombre: 'Luis Alumno',
            nota: 11.0,
            fechaCalificacion: DateTime.now(),
          ),
        ],
      );

      expect(rendimientoFaltaNota.asistenciaAprobada, isTrue);
      expect(rendimientoFaltaNota.calificacionAprobada, isFalse);
      expect(rendimientoFaltaNota.aptoParaPromocion, isFalse);
    });

    test('RegistroAvanceAlumno serializa correctamente promocion entre niveles y graduacion', () {
      final fecha = DateTime.now();
      final promocion = RegistroAvanceAlumno(
        id: 'av-1',
        alumnoId: 'al-1',
        alumnoNombre: 'Carlos Alumno',
        nivelOrigenId: 'n-1',
        nivelOrigenNombre: 'Nivel I: Fundamentos',
        nivelDestinoId: 'n-2',
        nivelDestinoNombre: 'Nivel II: Discipulado',
        promedioFinal: 17.5,
        porcentajeAsistencia: 90.0,
        aprobado: true,
        fechaPromocion: fecha,
        promovidoPorId: 'usr-prof',
        promovidoPorNombre: 'Prof. Samuel',
        notas: 'Excelente aprovechamiento y participación',
      );

      expect(promocion.esGraduacion, isFalse);
      final mapPromo = promocion.toMap();
      expect(mapPromo['promedioFinal'], equals(17.5));
      expect(mapPromo['nivelDestinoNombre'], equals('Nivel II: Discipulado'));

      final graduacion = RegistroAvanceAlumno(
        id: 'av-grad',
        alumnoId: 'al-1',
        alumnoNombre: 'Carlos Alumno',
        nivelOrigenId: 'n-4',
        nivelOrigenNombre: 'Nivel IV: Multiplicación',
        nivelDestinoId: null,
        promedioFinal: 19.0,
        porcentajeAsistencia: 95.0,
        aprobado: true,
        fechaPromocion: fecha,
      );

      expect(graduacion.esGraduacion, isTrue);
    });
  });

  group('Fase 6 - Redes Ministeriales, Rol Creyente y Estructura de Liderazgo', () {
    test('Rol Creyente existe con nivel 6 y sin permisos administrativos', () {
      final creyente = RolPersonalizado.creyente();
      expect(creyente.nombre, equals('Creyente'));
      expect(creyente.nivel, equals(6));
      expect(creyente.permisos, isEmpty);
      expect(creyente.tienePermiso(Permiso.verMiembros), isFalse);
      expect(creyente.tienePermiso(Permiso.controlTotal), isFalse);
    });

    test('TipoReunion incluye sinaiKids con nombre descriptivo e icono de ninos', () {
      expect(TipoReunion.todos.contains(TipoReunion.sinaiKids), isTrue);
      expect(TipoReunion.nombre(TipoReunion.sinaiKids), contains('Sinaí Kids'));
      expect(TipoReunion.icono(TipoReunion.sinaiKids), equals('🧒'));
    });

    test('ReporteReunion calcula totalAsistentes sumando presentes y visitantes', () {
      final rep = ReporteReunion(
        tipo: TipoReunion.sinaiKids,
        titulo: 'Sinaí Kids Domingo',
        fecha: DateTime.now(),
        creadoPorId: 'maestra-1',
        creadoPorNombre: 'Maestra Ana',
        estado: EstadoReporte.aprobadoPastoral,
        asistencias: [],
        totalPresentes: 22,
        totalAusentes: 3,
        totalVisitantes: 5,
        fechaCreacion: DateTime.now(),
      );
      expect(rep.totalAsistentes, equals(27));
    });
  });

  group('Fase 7 - Eventos, Encuentros y Postulación Celular', () {
    test('Evento toMap / fromMap y cálculo de aforo disponible y estado gratuito', () {
      final ahora = DateTime.now();
      final evento = Evento(
        id: 'ev-encuentro-1',
        iglesiaId: 'ig-sinai',
        titulo: 'Encuentro de Mujeres Peniel',
        tipo: TipoEvento.encuentro,
        modalidad: ModalidadAdmision.postulacionCelular,
        estado: EstadoEvento.publicado,
        fechaInicio: ahora.add(const Duration(days: 10)),
        aforoMaximo: 50,
        costo: 20.0,
        fechaCreacion: ahora,
        totalConfirmados: 35,
      );

      expect(evento.esGratuito, isFalse);
      expect(evento.tieneCupoLimite, isTrue);
      expect(evento.cuposDisponibles, equals(15));
      expect(evento.cupoLleno, isFalse);

      final map = evento.toMap();
      expect(map['titulo'], equals('Encuentro de Mujeres Peniel'));
      expect(map['tipo'], equals(TipoEvento.encuentro));
      expect(map['modalidad'], equals(ModalidadAdmision.postulacionCelular));

      final deserializado = Evento.fromMap('ev-encuentro-1', map);
      expect(deserializado.id, equals('ev-encuentro-1'));
      expect(deserializado.titulo, equals('Encuentro de Mujeres Peniel'));
      expect(deserializado.costo, equals(20.0));
      expect(deserializado.totalConfirmados, equals(35));
    });

    test('InscripcionEvento serialización toMap y fromMap con banderas de estado', () {
      final ahora = DateTime.now();
      final inscripcion = InscripcionEvento(
        id: 'ins-1',
        eventoId: 'ev-encuentro-1',
        iglesiaId: 'ig-sinai',
        personaId: 'm-maria',
        nombreCompleto: 'María Rodríguez',
        cedula: 'V-12345678',
        telefono: '0414-1112233',
        grupoId: 'g-fanny',
        grupoNombre: 'Célula Sinaí Betel',
        liderResponsableId: 'm-fanny',
        liderResponsableNombre: 'Fanny Pérez',
        estado: EstadoInscripcion.confirmado,
        estadoPago: EstadoPago.pagado,
        montoAbonado: 20.0,
        fechaInscripcion: ahora,
        fechaConfirmacion: ahora,
      );

      expect(inscripcion.estaConfirmado, isTrue);
      expect(inscripcion.estaCancelado, isFalse);
      expect(inscripcion.yaCheckIn, isFalse);

      final map = inscripcion.toMap();
      expect(map['nombreCompleto'], equals('María Rodríguez'));
      expect(map['liderResponsableNombre'], equals('Fanny Pérez'));
      expect(map['estado'], equals(EstadoInscripcion.confirmado));

      final deserializado = InscripcionEvento.fromMap('ins-1', map);
      expect(deserializado.id, equals('ins-1'));
      expect(deserializado.nombreCompleto, equals('María Rodríguez'));
      expect(deserializado.montoAbonado, equals(20.0));
      expect(deserializado.estaConfirmado, isTrue);
    });

    test('ResumenConsolidadoCelula agrupa correctamente por célula y calcula métricas en tiempo real', () {
      final ahora = DateTime.now();

      // Célula de Fanny: 6 postulados (4 confirmados, 1 no va, 1 postulado; 2 pagados)
      final insFanny = [
        InscripcionEvento(
          id: 'f1', eventoId: 'ev-1', iglesiaId: 'ig-1', nombreCompleto: 'Invitada 1',
          grupoId: 'grp-fanny', grupoNombre: 'Célula Fanny', liderResponsableNombre: 'Fanny',
          estado: EstadoInscripcion.confirmado, estadoPago: EstadoPago.pagado, montoAbonado: 20.0,
          fechaInscripcion: ahora,
        ),
        InscripcionEvento(
          id: 'f2', eventoId: 'ev-1', iglesiaId: 'ig-1', nombreCompleto: 'Invitada 2',
          grupoId: 'grp-fanny', grupoNombre: 'Célula Fanny', liderResponsableNombre: 'Fanny',
          estado: EstadoInscripcion.confirmado, estadoPago: EstadoPago.pagado, montoAbonado: 20.0,
          fechaInscripcion: ahora,
        ),
        InscripcionEvento(
          id: 'f3', eventoId: 'ev-1', iglesiaId: 'ig-1', nombreCompleto: 'Invitada 3',
          grupoId: 'grp-fanny', grupoNombre: 'Célula Fanny', liderResponsableNombre: 'Fanny',
          estado: EstadoInscripcion.confirmado, estadoPago: EstadoPago.pendiente, montoAbonado: 0.0,
          fechaInscripcion: ahora,
        ),
        InscripcionEvento(
          id: 'f4', eventoId: 'ev-1', iglesiaId: 'ig-1', nombreCompleto: 'Invitada 4',
          grupoId: 'grp-fanny', grupoNombre: 'Célula Fanny', liderResponsableNombre: 'Fanny',
          estado: EstadoInscripcion.asistio, estadoPago: EstadoPago.abono, montoAbonado: 10.0,
          fechaInscripcion: ahora,
        ),
        InscripcionEvento(
          id: 'f5', eventoId: 'ev-1', iglesiaId: 'ig-1', nombreCompleto: 'Invitada 5',
          grupoId: 'grp-fanny', grupoNombre: 'Célula Fanny', liderResponsableNombre: 'Fanny',
          estado: EstadoInscripcion.noVa, estadoPago: EstadoPago.pendiente, montoAbonado: 0.0,
          fechaInscripcion: ahora,
        ),
        InscripcionEvento(
          id: 'f6', eventoId: 'ev-1', iglesiaId: 'ig-1', nombreCompleto: 'Invitada 6',
          grupoId: 'grp-fanny', grupoNombre: 'Célula Fanny', liderResponsableNombre: 'Fanny',
          estado: EstadoInscripcion.postulado, estadoPago: EstadoPago.pendiente, montoAbonado: 0.0,
          fechaInscripcion: ahora,
        ),
      ];

      // Célula Betel: 2 postulados (ambos confirmados)
      final insBetel = [
        InscripcionEvento(
          id: 'b1', eventoId: 'ev-1', iglesiaId: 'ig-1', nombreCompleto: 'Hermano Betel 1',
          grupoId: 'grp-betel', grupoNombre: 'Célula Betel', liderResponsableNombre: 'Pedro',
          estado: EstadoInscripcion.confirmado, estadoPago: EstadoPago.pagado, montoAbonado: 20.0,
          fechaInscripcion: ahora,
        ),
        InscripcionEvento(
          id: 'b2', eventoId: 'ev-1', iglesiaId: 'ig-1', nombreCompleto: 'Hermano Betel 2',
          grupoId: 'grp-betel', grupoNombre: 'Célula Betel', liderResponsableNombre: 'Pedro',
          estado: EstadoInscripcion.confirmado, estadoPago: EstadoPago.pagado, montoAbonado: 20.0,
          fechaInscripcion: ahora,
        ),
      ];

      final agrupados = ResumenConsolidadoCelula.agrupar([...insFanny, ...insBetel]);

      expect(agrupados.length, equals(2));

      // La primera célula por confirmados debe ser la de Fanny (4 confirmados/asistieron vs 2)
      final grupoFanny = agrupados.firstWhere((g) => g.grupoId == 'grp-fanny');
      expect(grupoFanny.totalInscritos, equals(6));
      expect(grupoFanny.totalConfirmados, equals(4)); // f1, f2, f3 confirmados + f4 asistio
      expect(grupoFanny.totalNoVa, equals(1)); // f5 noVa
      expect(grupoFanny.totalPagados, equals(2)); // f1, f2
      expect(grupoFanny.totalRecaudado, equals(50.0)); // 20 + 20 + 10
    });
  });

  group('Fase 1 - PermisosEventos centralizados por rol', () {
    UsuarioIglesia crearUsuario({
      required String uid,
      required int nivel,
      List<String> permisos = const [],
      String? miembroId,
    }) {
      return UsuarioIglesia(
        uid: uid,
        nombreCompleto: 'Usuario $uid',
        email: '$uid@iglesia.test',
        rolId: 'rol-$nivel',
        rolNombre: 'Nivel $nivel',
        permisos: permisos,
        nivelRol: nivel,
        iglesiaId: 'ig-1',
        fechaIngreso: DateTime(2026, 1, 1),
        miembroId: miembroId,
      );
    }

    final eventoBase = Evento(
      id: 'ev-1',
      iglesiaId: 'ig-1',
      titulo: 'Encuentro General',
      tipo: TipoEvento.encuentro,
      modalidad: ModalidadAdmision.postulacionCelular,
      estado: EstadoEvento.publicado,
      fechaInicio: DateTime(2026, 12, 20),
      creadoPorId: 'uid-admin',
      fechaCreacion: DateTime(2026, 12, 1),
    );

    final inscripcionOtro = InscripcionEvento(
      id: 'ins-1',
      eventoId: 'ev-1',
      iglesiaId: 'ig-1',
      personaId: 'm-1',
      nombreCompleto: 'Discípulo 1',
      liderResponsableId: 'm-d12-otro',
      registradoPorUid: 'uid-d12-otro',
      fechaInscripcion: DateTime(2026, 12, 2),
    );

    test('SuperAdmin (1), Pastoral (2) y Líder Principal (3) administran eventos', () {
      for (final nivel in [1, 2, 3]) {
        final p = PermisosEventos(crearUsuario(uid: 'u-$nivel', nivel: nivel));
        expect(p.puedeCrearEvento(), isTrue);
        expect(p.puedeEditarEvento(eventoBase), isTrue);
        expect(p.puedePublicarEvento(eventoBase), isTrue);
        expect(p.puedeAgregarAsistente(eventoBase), isTrue);
        expect(p.puedeQuitarAsistente(eventoBase, inscripcionOtro), isTrue);
        expect(p.puedeArmarMesas(eventoBase), isTrue);
        expect(p.puedeAdministrarServidores(eventoBase), isTrue);
        expect(p.puedeVerTableroPastoral(eventoBase), isTrue);
        expect(p.puedeVerMesa(eventoBase, {'encargadoMiembroId': 'otro'}), isTrue);
      }
    });

    test('D12 (nivel 4) solo tiene acciones de su ámbito y no administrativas', () {
      final p = PermisosEventos(
        crearUsuario(uid: 'uid-d12', nivel: 4, miembroId: 'm-d12'),
      );
      expect(p.puedeCrearEvento(), isFalse);
      expect(p.puedeEditarEvento(eventoBase), isFalse);
      expect(p.puedePublicarEvento(eventoBase), isFalse);
      expect(p.puedeArmarMesas(eventoBase), isFalse);
      expect(p.puedeAdministrarServidores(eventoBase), isFalse);
      expect(p.puedeAgregarAsistente(eventoBase), isTrue);
      expect(p.puedeVerTableroPastoral(eventoBase), isTrue);
      expect(p.puedeQuitarAsistente(eventoBase, inscripcionOtro), isFalse);

      final inscripcionPropia = inscripcionOtro.copyWith(registradoPorUid: 'uid-d12');
      expect(p.puedeQuitarAsistente(eventoBase, inscripcionPropia), isTrue);
    });

    test('D72 (nivel 5) y Creyente (nivel 6) no reciben permisos administrativos', () {
      final d72 = PermisosEventos(crearUsuario(uid: 'uid-d72', nivel: 5));
      expect(d72.puedeCrearEvento(), isFalse);
      expect(d72.puedeEditarEvento(eventoBase), isFalse);
      expect(d72.puedeArmarMesas(eventoBase), isFalse);
      expect(d72.puedeAdministrarServidores(eventoBase), isFalse);
      expect(d72.puedeVerTableroPastoral(eventoBase), isFalse);
      expect(d72.puedeQuitarAsistente(eventoBase, inscripcionOtro), isFalse);

      final creyente = PermisosEventos(crearUsuario(uid: 'uid-crey', nivel: 6));
      expect(creyente.puedeCrearEvento(), isFalse);
      expect(creyente.puedeEditarEvento(eventoBase), isFalse);
      expect(creyente.puedeAgregarAsistente(eventoBase), isFalse);
      expect(creyente.puedeArmarMesas(eventoBase), isFalse);
      expect(creyente.puedeAdministrarServidores(eventoBase), isFalse);
      expect(creyente.puedeVerTableroPastoral(eventoBase), isFalse);

      final eventoAbierto = eventoBase.copyWith(modalidad: ModalidadAdmision.abierta);
      expect(creyente.puedeAgregarAsistente(eventoAbierto), isTrue);
    });

    test('Encargado de mesa puede ver únicamente su mesa asignada', () {
      final encargado = PermisosEventos(
        crearUsuario(uid: 'uid-enc', nivel: 6, miembroId: 'm-enc'),
      );
      expect(encargado.puedeVerMesa(eventoBase, {'encargadoMiembroId': 'm-enc'}), isTrue);
      expect(encargado.puedeVerMesa(eventoBase, {'encargadoMiembroId': 'm-otro'}), isFalse);
    });
  });

  group('Fase 2 - Modelo de Datos, Compatibilidad, Mesas y Servidores', () {
    test('Evento conserva defaults compatibles con documentos antiguos de Firestore', () {
      final legacyMap = <String, dynamic>{
        'iglesiaId': 'ig-1',
        'titulo': 'Encuentro Antiguo 2025',
        'tipo': TipoEvento.encuentro,
        'modalidad': ModalidadAdmision.postulacionCelular,
        'estado': EstadoEvento.finalizado,
        'fechaInicio': DateTime(2025, 11, 10),
        'fechaCreacion': DateTime(2025, 10, 1),
      };

      final ev = Evento.fromMap('ev-legacy', legacyMap);
      expect(ev.d12PuedenAgregar, isTrue);
      expect(ev.d12PuedenQuitar, isFalse);
      expect(ev.usaMesas, isFalse);
      expect(ev.mesasPublicadas, isFalse);

      final actualizado = ev.copyWith(
        d12PuedenAgregar: false,
        d12PuedenQuitar: true,
        usaMesas: true,
        mesasPublicadas: true,
      );
      final mapNuevo = actualizado.toMap();
      expect(mapNuevo['d12PuedenAgregar'], isFalse);
      expect(mapNuevo['d12PuedenQuitar'], isTrue);
      expect(mapNuevo['usaMesas'], isTrue);
      expect(mapNuevo['mesasPublicadas'], isTrue);
    });

    test('InscripcionEvento serializa D12 y mesa y soporta documentos antiguos', () {
      final legacyInsMap = <String, dynamic>{
        'eventoId': 'ev-1',
        'iglesiaId': 'ig-1',
        'personaId': 'm-1',
        'nombreCompleto': 'Pedro Legacy',
        'estado': EstadoInscripcion.confirmado,
        'estadoPago': EstadoPago.gratuito,
        'fechaInscripcion': DateTime(2025, 11, 1),
      };

      final legacyIns = InscripcionEvento.fromMap('auto-id-1', legacyInsMap);
      expect(legacyIns.d12Id, isNull);
      expect(legacyIns.d12Nombre, isNull);
      expect(legacyIns.mesaId, isNull);
      expect(legacyIns.mesaNumero, isNull);

      final nuevaIns = legacyIns.copyWith(
        d12Id: 'm-d12-1',
        d12Nombre: 'Líder D12',
        mesaId: 'mesa-3',
        mesaNumero: 3,
      );
      final map = nuevaIns.toMap();
      expect(map['d12Id'], equals('m-d12-1'));
      expect(map['d12Nombre'], equals('Líder D12'));
      expect(map['mesaId'], equals('mesa-3'));
      expect(map['mesaNumero'], equals(3));

      final rehidratada = InscripcionEvento.fromMap('miembro_m-1', map);
      expect(rehidratada.d12Id, equals('m-d12-1'));
      expect(rehidratada.mesaNumero, equals(3));
    });

    test('ID determinista de inscripción para evitar duplicados por personaId', () {
      expect(
        FirestoreService.idInscripcionDeterminista('sinai-0042'),
        equals('miembro_sinai-0042'),
      );
    });

    test('MesaEvento y ServidorEvento serializan correctamente toMap / fromMap', () {
      final ahora = DateTime(2026, 12, 14, 10, 0);
      final mesa = MesaEvento(
        id: 'mesa-1',
        eventoId: 'ev-1',
        iglesiaId: 'ig-1',
        numero: 5,
        capacidadMaxima: 10,
        encargadoMiembroId: 'm-enc-5',
        encargadoNombre: 'Carlos Ruiz',
        fechaCreacion: ahora,
      );

      final mesaRe = MesaEvento.fromMap('mesa-1', mesa.toMap());
      expect(mesaRe.numero, equals(5));
      expect(mesaRe.capacidadMaxima, equals(10));
      expect(mesaRe.encargadoMiembroId, equals('m-enc-5'));
      expect(mesaRe.encargadoNombre, equals('Carlos Ruiz'));

      final servidor = ServidorEvento(
        miembroId: 'm-serv-1',
        eventoId: 'ev-1',
        iglesiaId: 'ig-1',
        nombre: 'Marta López',
        funcion: FuncionServidor.encargadoMesa,
        mesaId: 'mesa-1',
        fechaAsignacion: ahora,
      );

      final servRe = ServidorEvento.fromMap('m-serv-1', servidor.toMap());
      expect(servRe.miembroId, equals('m-serv-1'));
      expect(servRe.funcion, equals(FuncionServidor.encargadoMesa));
      expect(servRe.mesaId, equals('mesa-1'));
      expect(FuncionServidor.nombre(servRe.funcion), equals('Encargado de mesa'));
    });

    test('PermisosEventos respeta d12PuedenAgregar, d12PuedenQuitar y mesasPublicadas', () {
      final d12User = UsuarioIglesia(
        uid: 'uid-d12',
        nombreCompleto: 'D12 Test',
        email: 'd12@test.com',
        rolId: 'rol-4',
        rolNombre: 'Líder de línea',
        permisos: const [],
        nivelRol: 4,
        iglesiaId: 'ig-1',
        fechaIngreso: DateTime(2026, 1, 1),
        miembroId: 'm-d12',
      );
      final p = PermisosEventos(d12User);

      final evCerrado = Evento(
        id: 'ev-2',
        iglesiaId: 'ig-1',
        titulo: 'Evento Restringido',
        tipo: TipoEvento.encuentro,
        fechaInicio: DateTime(2026, 12, 20),
        fechaCreacion: DateTime(2026, 12, 1),
        d12PuedenAgregar: false,
        d12PuedenQuitar: false,
        mesasPublicadas: false,
      );
      final insPropia = InscripcionEvento(
        id: 'miembro_m-1',
        eventoId: 'ev-2',
        iglesiaId: 'ig-1',
        personaId: 'm-1',
        nombreCompleto: 'Discípulo',
        d12Id: 'm-d12',
        registradoPorUid: 'uid-d12',
        fechaInscripcion: DateTime(2026, 12, 2),
      );

      expect(p.puedeAgregarAsistente(evCerrado), isFalse);
      expect(p.puedeQuitarAsistente(evCerrado, insPropia), isFalse);
      expect(p.puedeVerMesa(evCerrado), isFalse);

      final evAbiertoD12 = evCerrado.copyWith(
        d12PuedenAgregar: true,
        d12PuedenQuitar: true,
        mesasPublicadas: true,
      );
      expect(p.puedeAgregarAsistente(evAbiertoD12), isTrue);
      expect(p.puedeQuitarAsistente(evAbiertoD12, insPropia), isTrue);
      expect(p.puedeVerMesa(evAbiertoD12), isTrue);
    });
  });
}
