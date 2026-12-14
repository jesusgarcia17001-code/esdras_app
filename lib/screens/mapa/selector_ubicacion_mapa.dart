import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../theme/app_theme.dart';

const LatLng _kUbicacionPorDefecto =
    LatLng(10.2135, -64.6329); // Puerto La Cruz, Anzoátegui, Venezuela

/// Pantalla pequeña para marcar una ubicación en el mapa.
/// Se usa al crear o editar un grupo pequeño desde GruposScreen para
/// escoger o ajustar las coordenadas tocando el mapa.
class SelectorUbicacionMapa extends StatefulWidget {
  final double? latitudInicial;
  final double? longitudInicial;

  const SelectorUbicacionMapa({
    super.key,
    this.latitudInicial,
    this.longitudInicial,
  });

  @override
  State<SelectorUbicacionMapa> createState() =>
      _SelectorUbicacionMapaState();
}

class _SelectorUbicacionMapaState extends State<SelectorUbicacionMapa> {
  late LatLng _punto;
  bool _cargandoUbicacion = false;
  final _mapController = MapController();

  @override
  void initState() {
    super.initState();
    _punto = (widget.latitudInicial != null && widget.longitudInicial != null)
        ? LatLng(widget.latitudInicial!, widget.longitudInicial!)
        : _kUbicacionPorDefecto;
  }

  Future<void> _usarMiUbicacion() async {
    setState(() => _cargandoUbicacion = true);
    try {
      final permiso = await Geolocator.checkPermission();
      var permisoFinal = permiso;
      if (permiso == LocationPermission.denied) {
        permisoFinal = await Geolocator.requestPermission();
      }
      if (permisoFinal == LocationPermission.denied ||
          permisoFinal == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Permiso de ubicación denegado'),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      final nuevoPunto = LatLng(pos.latitude, pos.longitude);
      setState(() => _punto = nuevoPunto);
      _mapController.move(nuevoPunto, 16);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo obtener tu ubicación'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _cargandoUbicacion = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondoPrincipal,
      appBar: AppBar(
        backgroundColor: AppColors.fondoPrincipal,
        title: const Text('Marcar ubicación'),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(context, {'lat': _punto.latitude, 'lng': _punto.longitude}),
            child: const Text('Guardar',
                style: TextStyle(color: AppColors.textoPrimario)),
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _punto,
              initialZoom: 14,
              onTap: (_, punto) => setState(() => _punto = punto),
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.esdras.app',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _punto,
                    width: 44,
                    height: 44,
                    child: const Icon(Icons.location_on,
                        color: AppColors.error, size: 40),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            bottom: 20,
            right: 20,
            child: FloatingActionButton(
              backgroundColor: AppColors.fondoTarjeta,
              onPressed: _cargandoUbicacion ? null : _usarMiUbicacion,
              child: _cargandoUbicacion
                  ? const SizedBox(
                      width: 20, height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.my_location,
                      color: AppColors.textoPrimario),
            ),
          ),
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.fondoTarjeta.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borde),
              ),
              child: const Text(
                'Toca el mapa para marcar dónde se reúne el grupo',
                style: TextStyle(
                    color: AppColors.textoSecundario, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
