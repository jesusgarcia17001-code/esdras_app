import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../models/grupo_model.dart';
import '../services/firestore_service.dart';
import '../services/ruta_service.dart';
import '../theme/app_theme.dart';
import '../theme/red_colors.dart';
import '../widgets/mapa/ficha_grupo_sheet.dart';
import '../widgets/mapa/panel_estadisticas_mapa.dart';

export '../theme/red_colors.dart';
export '../widgets/mapa/ficha_grupo_sheet.dart';
export '../widgets/mapa/panel_estadisticas_mapa.dart';
export 'mapa/selector_ubicacion_mapa.dart';

/// Pantalla que muestra todos los grupos pequeños en un mapa.
class MapaGruposScreen extends StatefulWidget {
  const MapaGruposScreen({super.key});

  @override
  State<MapaGruposScreen> createState() => _MapaGruposScreenState();
}

class _MapaGruposScreenState extends State<MapaGruposScreen> {
  final _service = FirestoreService();
  final _mapController = MapController();
  final Set<String> _lideresOcultos = {};
  Position? _posicionActual;
  StreamSubscription<Position>? _posicionStream;
  Grupo? _grupoDestino;
  ModoTransporte _modoTransporte = ModoTransporte.pie;
  List<LatLng> _puntosRuta = [];
  double? _distanciaRutaMetros;
  double? _duracionRutaSegundos;
  bool _cargandoRuta = false;
  LatLng? _ultimaPosicionRutaCalculada;
  bool _obteniendoUbicacion = false;

  @override
  void initState() {
    super.initState();
    _iniciarGeolocalizacion();
  }

  @override
  void dispose() {
    _posicionStream?.cancel();
    super.dispose();
  }

  Future<void> _iniciarGeolocalizacion({bool centrarEnUsuario = false}) async {
    setState(() => _obteniendoUbicacion = true);
    try {
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (permiso == LocationPermission.denied ||
          permiso == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() => _obteniendoUbicacion = false);
        }
        return;
      }

      final pos = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _posicionActual = pos;
        _obteniendoUbicacion = false;
      });

      if (centrarEnUsuario) {
        _mapController.move(LatLng(pos.latitude, pos.longitude), 16);
      }

      _posicionStream?.cancel();
      _posicionStream = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 4,
        ),
      ).listen((nuevaPos) {
        if (!mounted) return;
        setState(() => _posicionActual = nuevaPos);

        // Si hay una navegación activa, actualizar ruta si nos movimos > 25m
        if (_grupoDestino != null &&
            _grupoDestino!.latitud != null &&
            _grupoDestino!.longitud != null) {
          final lat = nuevaPos.latitude;
          final lng = nuevaPos.longitude;
          if (_puntosRuta.isNotEmpty) {
            _puntosRuta[0] = LatLng(lat, lng);
          }

          if (_ultimaPosicionRutaCalculada != null) {
            final distanciaRecorrida = _calcularDistanciaMetros(
              _ultimaPosicionRutaCalculada!.latitude,
              _ultimaPosicionRutaCalculada!.longitude,
              lat,
              lng,
            );
            if (distanciaRecorrida > 25 && !_cargandoRuta) {
              _actualizarRutaEnMovimiento(nuevaPos, _grupoDestino!);
            }
          }
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() => _obteniendoUbicacion = false);
      }
    }
  }

  Future<void> _actualizarRutaEnMovimiento(Position pos, Grupo g) async {
    final origen = LatLng(pos.latitude, pos.longitude);
    final destino = LatLng(g.latitud!, g.longitud!);
    _ultimaPosicionRutaCalculada = origen;

    final ruta = await RutaService.obtenerRuta(
      origen: origen,
      destino: destino,
      modo: _modoTransporte,
    );

    if (!mounted || _grupoDestino?.id != g.id) return;
    if (ruta != null && ruta.puntos.isNotEmpty) {
      setState(() {
        _puntosRuta = ruta.puntos;
        _distanciaRutaMetros = ruta.distanciaMetros;
        _duracionRutaSegundos = ruta.duracionSegundos;
      });
    }
  }

  void _cambiarModoTransporte(ModoTransporte nuevoModo) {
    if (_modoTransporte == nuevoModo || _grupoDestino == null) return;
    _iniciarNavegacionHacia(_grupoDestino!, modo: nuevoModo);
  }

  double _calcularDistanciaMetros(
      double lat1, double lng1, double lat2, double lng2) {
    return Geolocator.distanceBetween(lat1, lng1, lat2, lng2);
  }

  void _centrarEntreUsuarioYDestino(Grupo g) {
    if (_puntosRuta.length > 1) {
      _mapController.fitCamera(
        CameraFit.coordinates(
          coordinates: _puntosRuta,
          padding: const EdgeInsets.only(
            top: 100,
            bottom: 160,
            left: 45,
            right: 45,
          ),
        ),
      );
      return;
    }
    if (_posicionActual == null || g.latitud == null || g.longitud == null) return;
    final lat1 = _posicionActual!.latitude;
    final lng1 = _posicionActual!.longitude;
    final lat2 = g.latitud!;
    final lng2 = g.longitud!;
    final centro = LatLng((lat1 + lat2) / 2, (lng1 + lng2) / 2);
    final distancia = _calcularDistanciaMetros(lat1, lng1, lat2, lng2);
    double zoom = 15;
    if (distancia > 15000) {
      zoom = 11;
    } else if (distancia > 7000) {
      zoom = 12;
    } else if (distancia > 3000) {
      zoom = 13;
    } else if (distancia > 1000) {
      zoom = 14;
    }
    _mapController.move(centro, zoom);
  }

  Widget _marcadorUsuario() {
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF2563EB).withValues(alpha: 0.25),
            ),
          ),
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondoPrincipal,
      appBar: AppBar(
        backgroundColor: AppColors.fondoPrincipal,
        title: const Text('Mapa de grupos'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart_outlined),
            tooltip: 'Estadísticas por líder',
            onPressed: _mostrarEstadisticas,
          ),
        ],
      ),
      body: StreamBuilder<List<Grupo>>(
        stream: _service.getGrupos(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: Colors.white));
          }
          final todos = snapshot.data ?? [];
          final conUbicacion = todos
              .where((g) => g.latitud != null && g.longitud != null)
              .toList();

          // Lista única de Redes presentes en los grupos con ubicación
          // (para el panel de filtro, que solo debe mostrar chips de
          // redes que sí aparecen en el mapa).
          final Map<String, String> redesMapa = {}; // id -> nombre
          for (final g in conUbicacion) {
            if (g.redId != null && g.redId!.isNotEmpty) {
              redesMapa[g.redId!] = g.redNombre ?? g.redId!;
            }
          }
          // El orden para asignar colores se calcula sobre TODOS los
          // grupos (tengan ubicación o no) y no solo los visibles en
          // el mapa. Así, una red obtiene siempre el mismo color aquí
          // y en el panel de Estadísticas, sin importar si esa red
          // tiene o no células con ubicación marcada todavía.
          final Set<String> todosLosIdsDeRed = {};
          for (final g in todos) {
            if (g.redId != null && g.redId!.isNotEmpty) {
              todosLosIdsDeRed.add(g.redId!);
            }
          }
          final idsRedesOrdenados = todosLosIdsDeRed.toList()..sort();

          // Se muestra un grupo si su red está visible, o si no tiene
          // red asignada (para no ocultarlo silenciosamente).
          final grupos = conUbicacion.where((g) {
            if (g.redId == null || g.redId!.isEmpty) return true;
            return !_lideresOcultos.contains(g.redId);
          }).toList();

          if (conUbicacion.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.map_outlined,
                        color: AppColors.textoSecundario, size: 40),
                    const SizedBox(height: 16),
                    const Text(
                      'Todavía no hay grupos con ubicación marcada',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: AppColors.textoSecundario, fontSize: 14),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Edita un grupo y marca su ubicación en el mapa',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: AppColors.textoTerciario, fontSize: 12),
                    ),
                  ],
                ),
              ),
            );
          }

          final centro = _posicionActual != null
              ? LatLng(_posicionActual!.latitude, _posicionActual!.longitude)
              : LatLng(
                  conUbicacion.first.latitud!,
                  conUbicacion.first.longitud!,
                );

          return Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: centro,
                  initialZoom: 13,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.esdras.app',
                  ),
                  if (_posicionActual != null)
                    CircleLayer<Object>(
                      circles: [
                        CircleMarker<Object>(
                          point: LatLng(_posicionActual!.latitude,
                              _posicionActual!.longitude),
                          radius: 28,
                          useRadiusInMeter: true,
                          color:
                              const Color(0xFF2563EB).withValues(alpha: 0.15),
                          borderColor:
                              const Color(0xFF2563EB).withValues(alpha: 0.6),
                          borderStrokeWidth: 1.5,
                        ),
                      ],
                    ),
                  if (_grupoDestino != null &&
                      _posicionActual != null &&
                      _puntosRuta.isNotEmpty)
                    PolylineLayer<Object>(
                      polylines: [
                        // Línea exterior con brillo/halo (estilo Google Maps)
                        Polyline<Object>(
                          points: _puntosRuta,
                          strokeWidth: 8.0,
                          color: ((_grupoDestino!.redId != null &&
                                      _grupoDestino!.redId!.isNotEmpty)
                                  ? colorParaRed(
                                      _grupoDestino!.redId!, idsRedesOrdenados)
                                  : const Color(0xFF2563EB))
                              .withValues(alpha: 0.28),
                          strokeCap: StrokeCap.round,
                          strokeJoin: StrokeJoin.round,
                        ),
                        // Línea principal de guiado que sigue las calles
                        Polyline<Object>(
                          points: _puntosRuta,
                          strokeWidth: 5.0,
                          color: (_grupoDestino!.redId != null &&
                                  _grupoDestino!.redId!.isNotEmpty)
                              ? colorParaRed(
                                  _grupoDestino!.redId!, idsRedesOrdenados)
                              : const Color(0xFF2563EB),
                          strokeCap: StrokeCap.round,
                          strokeJoin: StrokeJoin.round,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      ...grupos.map((g) {
                        final colorMarcador = (g.redId != null &&
                                g.redId!.isNotEmpty)
                            ? colorParaRed(g.redId!, idsRedesOrdenados)
                            : AppColors.textoPrimario;
                        final esDestino = _grupoDestino?.id != null &&
                            _grupoDestino?.id == g.id;
                        return Marker(
                          point: LatLng(g.latitud!, g.longitud!),
                          width: esDestino ? 52 : 44,
                          height: esDestino ? 52 : 44,
                          child: GestureDetector(
                            onTap: () => _abrirFichaGrupo(
                                context, g, idsRedesOrdenados),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                if (esDestino)
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: colorMarcador.withValues(alpha: 0.25),
                                    ),
                                  ),
                                Icon(
                                  Icons.location_on,
                                  color: colorMarcador,
                                  size: esDestino ? 40 : 34,
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                      if (_posicionActual != null)
                        Marker(
                          point: LatLng(_posicionActual!.latitude,
                              _posicionActual!.longitude),
                          width: 44,
                          height: 44,
                          child: _marcadorUsuario(),
                        ),
                    ],
                  ),
                ],
              ),
              if (redesMapa.isNotEmpty)
                Positioned(
                  top: 12,
                  left: 0,
                  right: 0,
                  child: _panelFiltroRedes(redesMapa, idsRedesOrdenados),
                ),
              Positioned(
                bottom: _grupoDestino != null ? 145 : 20,
                right: 16,
                child: FloatingActionButton.small(
                  heroTag: 'btn_mi_ubicacion',
                  backgroundColor: AppColors.fondoTarjeta,
                  onPressed: () =>
                      _iniciarGeolocalizacion(centrarEnUsuario: true),
                  child: _obteniendoUbicacion
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.acento,
                          ),
                        )
                      : const Icon(Icons.my_location,
                          color: AppColors.textoPrimario, size: 20),
                ),
              ),
              if (_grupoDestino != null)
                Positioned(
                  bottom: 16,
                  left: 16,
                  right: 16,
                  child: _panelGuiaCaminata(idsRedesOrdenados),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _panelFiltroRedes(
      Map<String, String> redesMapa, List<String> idsRedesOrdenados) {
    return SizedBox(
      height: 42,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: redesMapa.entries.map((entry) {
          final id = entry.key;
          final nombre = entry.value;
          final color = colorParaRed(id, idsRedesOrdenados);
          final oculto = _lideresOcultos.contains(id);
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() {
                if (oculto) {
                  _lideresOcultos.remove(id);
                } else {
                  _lideresOcultos.add(id);
                }
              }),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.fondoTarjeta.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: oculto ? AppColors.borde : color,
                    width: oculto ? 1 : 1.5,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: oculto ? AppColors.textoTerciario : color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      nombre,
                      style: TextStyle(
                        color: oculto
                            ? AppColors.textoTerciario
                            : AppColors.textoPrimario,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        decoration:
                            oculto ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  void _abrirFichaGrupo(
      BuildContext context, Grupo g, List<String> idsRedesOrdenados) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) => FichaGrupoSheet(
        grupo: g,
        idsRedesOrdenados: idsRedesOrdenados,
        posicionUsuario: _posicionActual,
        onIniciarNavegacion: (modo) {
          Navigator.pop(sheetCtx);
          _iniciarNavegacionHacia(g, modo: modo);
        },
      ),
    );
  }

  Future<void> _iniciarNavegacionHacia(Grupo g, {ModoTransporte? modo}) async {
    final modoActivo = modo ?? _modoTransporte;
    setState(() {
      _grupoDestino = g;
      _modoTransporte = modoActivo;
      _cargandoRuta = true;
      if (_posicionActual != null && g.latitud != null && g.longitud != null) {
        _puntosRuta = [
          LatLng(_posicionActual!.latitude, _posicionActual!.longitude),
          LatLng(g.latitud!, g.longitud!),
        ];
      }
    });

    _centrarEntreUsuarioYDestino(g);

    if (_posicionActual == null || g.latitud == null || g.longitud == null) {
      if (mounted) setState(() => _cargandoRuta = false);
      return;
    }

    final origen =
        LatLng(_posicionActual!.latitude, _posicionActual!.longitude);
    final destino = LatLng(g.latitud!, g.longitud!);
    _ultimaPosicionRutaCalculada = origen;

    final ruta = await RutaService.obtenerRuta(
      origen: origen,
      destino: destino,
      modo: modoActivo,
    );

    if (!mounted || _grupoDestino?.id != g.id) return;

    if (ruta != null && ruta.puntos.isNotEmpty) {
      setState(() {
        _puntosRuta = ruta.puntos;
        _distanciaRutaMetros = ruta.distanciaMetros;
        _duracionRutaSegundos = ruta.duracionSegundos;
        _cargandoRuta = false;
      });

      _mapController.fitCamera(
        CameraFit.coordinates(
          coordinates: _puntosRuta,
          padding: const EdgeInsets.only(
            top: 100,
            bottom: 180,
            left: 45,
            right: 45,
          ),
        ),
      );
    } else {
      setState(() => _cargandoRuta = false);
    }
  }

  void _cancelarNavegacion() {
    setState(() {
      _grupoDestino = null;
      _puntosRuta = [];
      _distanciaRutaMetros = null;
      _duracionRutaSegundos = null;
      _cargandoRuta = false;
      _ultimaPosicionRutaCalculada = null;
    });
  }

  Widget _panelGuiaCaminata(List<String> idsRedesOrdenados) {
    if (_grupoDestino == null) return const SizedBox.shrink();

    final g = _grupoDestino!;
    final colorRed = (g.redId != null && g.redId!.isNotEmpty)
        ? colorParaRed(g.redId!, idsRedesOrdenados)
        : const Color(0xFF2563EB);

    double? metros;
    if (_posicionActual != null && g.latitud != null && g.longitud != null) {
      metros = _calcularDistanciaMetros(
        _posicionActual!.latitude,
        _posicionActual!.longitude,
        g.latitud!,
        g.longitud!,
      );
    }

    final distanciaFinal = _distanciaRutaMetros ?? metros;
    final esVehiculo = _modoTransporte == ModoTransporte.vehiculo;
    final tiempoFinal = _duracionRutaSegundos != null
        ? (esVehiculo
            ? '${(_duracionRutaSegundos! / 60).ceil()} min en auto'
            : '${(_duracionRutaSegundos! / 60).ceil()} min a pie')
        : (metros != null
            ? (esVehiculo
                ? formatearTiempoVehiculo(metros)
                : formatearTiempoCaminata(metros))
            : '--');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.fondoTarjeta,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borde),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colorRed.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  esVehiculo ? Icons.directions_car : Icons.directions_walk,
                  color: colorRed,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      g.nombre,
                      style: const TextStyle(
                        color: AppColors.textoPrimario,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      g.redNombre ?? g.direccion,
                      style: const TextStyle(
                        color: AppColors.textoSecundario,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close,
                    color: AppColors.textoTerciario, size: 20),
                tooltip: 'Finalizar ruta',
                onPressed: _cancelarNavegacion,
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Selector dinámico de modo: A pie / En vehículo / Abrir en Maps
          Row(
            children: [
              _botonModoTransporte(ModoTransporte.pie, Icons.directions_walk, 'A pie'),
              const SizedBox(width: 8),
              _botonModoTransporte(ModoTransporte.vehiculo, Icons.directions_car, 'En vehículo'),
              const Spacer(),
              if (g.latitud != null && g.longitud != null)
                GestureDetector(
                  onTap: () => RutaService.abrirEnGoogleMaps(
                    g.latitud!,
                    g.longitud!,
                    modo: _modoTransporte,
                    etiqueta: g.nombre,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEA4335).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: const Color(0xFFEA4335).withValues(alpha: 0.35)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.map_outlined, size: 12, color: Color(0xFFEA4335)),
                        SizedBox(width: 4),
                        Text(
                          'Google Maps',
                          style: TextStyle(
                            color: Color(0xFFEA4335),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_cargandoRuta)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  const SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.acento,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    esVehiculo
                        ? 'Trazando ruta vehicular por calles...'
                        : 'Trazando mejor ruta peatonal...',
                    style: const TextStyle(
                      color: AppColors.acento,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            )
          else if (_puntosRuta.length > 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(
                    esVehiculo ? Icons.directions_car_filled : Icons.alt_route,
                    size: 13,
                    color: AppColors.exito,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    esVehiculo
                        ? 'Ruta en vehículo por calles'
                        : 'Ruta peatonal por aceras',
                    style: const TextStyle(
                      color: AppColors.exito,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.fondoPrincipal,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.straighten,
                        size: 16, color: AppColors.acento),
                    const SizedBox(width: 6),
                    Text(
                      distanciaFinal != null
                          ? formatearDistancia(distanciaFinal)
                          : 'Calculando...',
                      style: const TextStyle(
                        color: AppColors.textoPrimario,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Icon(
                      esVehiculo ? Icons.speed : Icons.timer_outlined,
                      size: 16,
                      color: AppColors.exito,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      tiempoFinal,
                      style: const TextStyle(
                        color: AppColors.textoSecundario,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                GestureDetector(
                  onTap: () {
                    if (_posicionActual != null &&
                        g.latitud != null &&
                        g.longitud != null) {
                      _centrarEntreUsuarioYDestino(g);
                    }
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.acentoSuave,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.center_focus_strong,
                            size: 13, color: AppColors.acento),
                        SizedBox(width: 4),
                        Text(
                          'Ver todo',
                          style: TextStyle(
                            color: AppColors.acento,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _botonModoTransporte(ModoTransporte modo, IconData icono, String texto) {
    final seleccionado = _modoTransporte == modo;
    return GestureDetector(
      onTap: () => _cambiarModoTransporte(modo),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: seleccionado ? AppColors.acento : AppColors.fondoInput,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: seleccionado ? AppColors.acento : AppColors.borde,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icono,
              size: 13,
              color: seleccionado ? Colors.white : AppColors.textoSecundario,
            ),
            const SizedBox(width: 5),
            Text(
              texto,
              style: TextStyle(
                fontSize: 11,
                fontWeight: seleccionado ? FontWeight.bold : FontWeight.w500,
                color: seleccionado ? Colors.white : AppColors.textoSecundario,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _mostrarEstadisticas() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StreamBuilder<List<Grupo>>(
        stream: _service.getGrupos(),
        builder: (context, snapshot) {
          final grupos = snapshot.data ?? [];
          return PanelEstadisticasMapa(grupos: grupos);
        },
      ),
    );
  }
}
