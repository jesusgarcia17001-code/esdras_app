import 'dart:convert';
import 'dart:io';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

/// Modos de transporte disponibles para el cálculo de rutas y tiempos.
enum ModoTransporte {
  pie,
  vehiculo,
}

/// Modelo de datos que encapsula los resultados de la ruta calculada.
class RutaInfo {
  final List<LatLng> puntos;
  final double distanciaMetros;
  final double duracionSegundos;
  final ModoTransporte modo;

  const RutaInfo({
    required this.puntos,
    required this.distanciaMetros,
    required this.duracionSegundos,
    required this.modo,
  });
}

/// Servicio integral para cálculo de rutas (a pie y en vehículo) con OpenStreetMap (OSRM)
/// y apertura de navegación externa (Google Maps, Waze) y contacto (WhatsApp, Teléfono).
class RutaService {
  static final HttpClient _httpClient = HttpClient()
    ..connectionTimeout = const Duration(seconds: 8);

  /// Consulta la mejor ruta entre [origen] y [destino] según el [modo] de transporte.
  /// - `pie`: OSRM perfil "foot" (aceras, cruces peatonales).
  /// - `vehiculo`: OSRM perfil "driving" (sentido de calles, avenidas).
  static Future<RutaInfo?> obtenerRuta({
    required LatLng origen,
    required LatLng destino,
    ModoTransporte modo = ModoTransporte.pie,
  }) async {
    final perfil = modo == ModoTransporte.vehiculo ? 'driving' : 'foot';
    final url = Uri.parse(
      'https://router.project-osrm.org/route/v1/$perfil/'
      '${origen.longitude},${origen.latitude};${destino.longitude},${destino.latitude}'
      '?overview=full&geometries=geojson',
    );

    try {
      final request = await _httpClient.getUrl(url);
      final response = await request.close();

      if (response.statusCode == 200) {
        final responseBody = await response.transform(utf8.decoder).join();
        final data = jsonDecode(responseBody) as Map<String, dynamic>;

        if (data['code'] == 'Ok' &&
            data['routes'] != null &&
            (data['routes'] as List).isNotEmpty) {
          final route = data['routes'][0] as Map<String, dynamic>;
          final geometry = route['geometry'] as Map<String, dynamic>;
          final rawCoords = geometry['coordinates'] as List;

          final puntos = rawCoords.map<LatLng>((coord) {
            final lng = (coord[0] as num).toDouble();
            final lat = (coord[1] as num).toDouble();
            return LatLng(lat, lng);
          }).toList();

          final double distancia = (route['distance'] as num).toDouble();
          final double duracion = (route['duration'] as num).toDouble();

          if (puntos.isNotEmpty) {
            return RutaInfo(
              puntos: puntos,
              distanciaMetros: distancia,
              duracionSegundos: duracion,
              modo: modo,
            );
          }
        }
      }
    } catch (_) {
      // Fallback silencioso para no interrumpir la experiencia ante fallas de red
    }

    return null;
  }

  /// Alias de compatibilidad para ruta peatonal
  static Future<RutaInfo?> obtenerRutaPeatonal({
    required LatLng origen,
    required LatLng destino,
  }) {
    return obtenerRuta(
      origen: origen,
      destino: destino,
      modo: ModoTransporte.pie,
    );
  }

  /// Abre la navegación guiada por voz paso a paso en la app nativa de Google Maps
  static Future<bool> abrirEnGoogleMaps(
    double lat,
    double lng, {
    ModoTransporte modo = ModoTransporte.vehiculo,
    String? etiqueta,
  }) async {
    final travelMode = modo == ModoTransporte.pie ? 'walking' : 'driving';
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=$travelMode',
    );
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  /// Abre el destino en la app de Waze para navegación vehicular con tráfico en tiempo real
  static Future<bool> abrirEnWaze(double lat, double lng) async {
    final uri = Uri.parse('https://waze.com/ul?ll=$lat,$lng&navigate=yes');
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  /// Abre chat directo de WhatsApp con el número indicado y un mensaje prellenado
  static Future<bool> abrirWhatsApp({
    required String telefono,
    required String mensaje,
  }) async {
    final numeroLimpio = telefono.replaceAll(RegExp(r'[^0-9+]'), '');
    if (numeroLimpio.isEmpty) return false;
    final uri = Uri.parse(
      'https://wa.me/$numeroLimpio?text=${Uri.encodeComponent(mensaje)}',
    );
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  /// Realiza una llamada telefónica directa
  static Future<bool> llamarTelefono(String telefono) async {
    final numeroLimpio = telefono.replaceAll(RegExp(r'[^0-9+]'), '');
    if (numeroLimpio.isEmpty) return false;
    final uri = Uri.parse('tel:$numeroLimpio');
    try {
      return await launchUrl(uri);
    } catch (_) {
      return false;
    }
  }

  /// Formatea distancia en metros a formato legible (m o km).
  static String formatearDistancia(double metros) {
    if (metros < 1000) {
      return '${metros.round()} m';
    }
    final km = metros / 1000;
    return '${km.toStringAsFixed(1)} km';
  }

  /// Formatea tiempo estimado a pie.
  static String formatearTiempoCaminata(double metros) {
    final minutos = (metros / 80).ceil();
    if (minutos <= 1) return '~1 min a pie';
    if (minutos < 60) return '~$minutos min a pie';
    final horas = minutos ~/ 60;
    final remMinutos = minutos % 60;
    return '~$horas h $remMinutos min a pie';
  }

  /// Formatea tiempo estimado en vehículo.
  static String formatearTiempoVehiculo(double metros) {
    final minutos = (metros / 500).ceil();
    if (minutos <= 1) return '~1 min en vehículo';
    if (minutos < 60) return '~$minutos min en vehículo';
    final horas = minutos ~/ 60;
    final remMinutos = minutos % 60;
    return remMinutos > 0
        ? '~$horas h $remMinutos min en auto'
        : '~$horas h en auto';
  }
}

// Aliases de nivel superior para máxima compatibilidad
String formatearDistancia(double metros) => RutaService.formatearDistancia(metros);
String formatearTiempoCaminata(double metros) => RutaService.formatearTiempoCaminata(metros);
String formatearTiempoVehiculo(double metros) => RutaService.formatearTiempoVehiculo(metros);

