import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import '../../models/grupo_model.dart';
import '../../services/firestore_service.dart';
import '../../services/ruta_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/red_colors.dart';

/// Hoja modal deslizante que muestra los detalles de un grupo pequeño en el mapa,
/// opciones de contacto con el líder por WhatsApp / llamada, y navegación multimodal.
class FichaGrupoSheet extends StatelessWidget {
  final Grupo grupo;
  final List<String> idsRedesOrdenados;
  final Position? posicionUsuario;
  final void Function(ModoTransporte modo)? onIniciarNavegacion;

  const FichaGrupoSheet({
    super.key,
    required this.grupo,
    this.idsRedesOrdenados = const [],
    this.posicionUsuario,
    this.onIniciarNavegacion,
  });

  Future<void> _contactarLiderPorWhatsApp(
      BuildContext context, Grupo g) async {
    final service = FirestoreService();

    // Buscar si algún líder tiene teléfono guardado en la base de datos
    String? telefonoEncontrado;
    String? nombreLider;

    final todosLideresIds = [
      ...g.lideresCedulaIds,
      ...g.lideresLineaIds,
    ];

    for (final lidId in todosLideresIds) {
      final miembro = await service.getMiembroPorId(lidId);
      if (miembro != null && miembro.telefono.trim().isNotEmpty) {
        telefonoEncontrado = miembro.telefono.trim();
        nombreLider = miembro.nombreCompleto;
        break;
      }
    }

    if (telefonoEncontrado != null && telefonoEncontrado.isNotEmpty) {
      final mensaje =
          'Hola hermano(a) ${nombreLider ?? ''}, vi su grupo pequeño "${g.nombre}" en la app Esdras y me gustaría asistir. ¿Podría darme más información?';
      await RutaService.abrirWhatsApp(
        telefono: telefonoEncontrado,
        mensaje: mensaje,
      );
      return;
    }

    if (!context.mounted) return;

    // Si no hay teléfono registrado, mostrar diálogo para escribir o llamar
    final telController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: AppColors.fondoTarjeta,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.chat_bubble_outline, color: Color(0xFF25D366)),
              SizedBox(width: 8),
              Text('Contactar líder',
                  style:
                      TextStyle(fontSize: 16, color: AppColors.textoPrimario)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'El líder de "${g.nombre}" aún no tiene un teléfono guardado en su perfil. Si lo conoces, ingrésalo:',
                style: const TextStyle(
                    fontSize: 13, color: AppColors.textoSecundario),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: telController,
                keyboardType: TextInputType.phone,
                style: const TextStyle(color: AppColors.textoPrimario),
                decoration: const InputDecoration(
                  hintText: 'Ej. +58 412 1234567',
                  prefixIcon: Icon(Icons.phone, size: 18),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                final tel = telController.text.trim();
                if (tel.isNotEmpty) {
                  Navigator.pop(dialogCtx);
                  RutaService.abrirWhatsApp(
                    telefono: tel,
                    mensaje:
                        'Hola, vi el grupo "${g.nombre}" en la app Esdras y me gustaría asistir.',
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF25D366),
                foregroundColor: Colors.white,
              ),
              child: const Text('Abrir WhatsApp'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.35,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.fondoTarjeta,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.borde,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      grupo.nombre,
                      style: const TextStyle(
                        color: AppColors.textoPrimario,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  _chipEstado(grupo.estado),
                ],
              ),
              if (grupo.redNombre != null && grupo.redNombre!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: colorParaRed(
                                grupo.redId ?? '', idsRedesOrdenados)
                            .withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: colorParaRed(
                                grupo.redId ?? '', idsRedesOrdenados)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.hub_outlined,
                              size: 14,
                              color: colorParaRed(
                                  grupo.redId ?? '', idsRedesOrdenados)),
                          const SizedBox(width: 5),
                          Text(
                            grupo.redNombre!,
                            style: TextStyle(
                              color: colorParaRed(
                                  grupo.redId ?? '', idsRedesOrdenados),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
              if (posicionUsuario != null &&
                  grupo.latitud != null &&
                  grupo.longitud != null) ...[
                Builder(
                  builder: (ctx) {
                    final metros = Geolocator.distanceBetween(
                      posicionUsuario!.latitude,
                      posicionUsuario!.longitude,
                      grupo.latitud!,
                      grupo.longitud!,
                    );
                    return Container(
                      margin: const EdgeInsets.only(top: 14, bottom: 6),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.fondoInput,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.borde),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: AppColors.acento.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.near_me_outlined,
                                    color: AppColors.acento, size: 18),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'A ${formatearDistancia(metros)} de tu posición',
                                      style: const TextStyle(
                                        color: AppColors.textoPrimario,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        const Icon(Icons.directions_walk,
                                            size: 13,
                                            color: AppColors.textoSecundario),
                                        const SizedBox(width: 3),
                                        Text(formatearTiempoCaminata(metros),
                                            style: const TextStyle(
                                                color: AppColors.textoSecundario,
                                                fontSize: 11)),
                                        const SizedBox(width: 10),
                                        const Icon(Icons.directions_car,
                                            size: 13,
                                            color: AppColors.textoSecundario),
                                        const SizedBox(width: 3),
                                        Text(formatearTiempoVehiculo(metros),
                                            style: const TextStyle(
                                                color: AppColors.textoSecundario,
                                                fontSize: 11)),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          // Botones de navegación interna en la app
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => onIniciarNavegacion
                                      ?.call(ModoTransporte.pie),
                                  icon: const Icon(Icons.directions_walk,
                                      size: 15),
                                  label: const Text('Ir a pie',
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold)),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.acento,
                                    foregroundColor: Colors.white,
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 9),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => onIniciarNavegacion
                                      ?.call(ModoTransporte.vehiculo),
                                  icon: const Icon(Icons.directions_car,
                                      size: 15),
                                  label: const Text('En vehículo',
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold)),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF1E293B),
                                    foregroundColor: Colors.white,
                                    side: const BorderSide(
                                        color: AppColors.borde),
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 9),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          // Botones externos: Google Maps y WhatsApp
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    if (grupo.latitud != null &&
                                        grupo.longitud != null) {
                                      RutaService.abrirEnGoogleMaps(
                                        grupo.latitud!,
                                        grupo.longitud!,
                                        modo: ModoTransporte.vehiculo,
                                        etiqueta: grupo.nombre,
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.map_outlined,
                                      size: 14, color: Color(0xFFEA4335)),
                                  label: const Text('Google Maps',
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textoPrimario)),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(
                                        color: AppColors.borde),
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 8),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      _contactarLiderPorWhatsApp(ctx, grupo),
                                  icon: const Icon(Icons.chat_bubble_outline,
                                      size: 14, color: Color(0xFF25D366)),
                                  label: const Text('WhatsApp',
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF25D366),
                                          fontWeight: FontWeight.bold)),
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(
                                        color: const Color(0xFF25D366)
                                            .withValues(alpha: 0.5)),
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 8),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(10)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ] else if (onIniciarNavegacion != null &&
                  grupo.latitud != null &&
                  grupo.longitud != null) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => onIniciarNavegacion
                              ?.call(ModoTransporte.vehiculo),
                          icon: const Icon(Icons.navigation_outlined, size: 15),
                          label: const Text('Trazar ruta',
                              style: TextStyle(fontSize: 12)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.acento,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            RutaService.abrirEnGoogleMaps(
                              grupo.latitud!,
                              grupo.longitud!,
                              modo: ModoTransporte.vehiculo,
                              etiqueta: grupo.nombre,
                            );
                          },
                          icon: const Icon(Icons.map_outlined,
                              size: 14, color: Color(0xFFEA4335)),
                          label: const Text('Google Maps',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textoPrimario)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.borde),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              _filaInfo(Icons.location_on_outlined, grupo.direccion),
              _filaInfo(Icons.access_time, grupo.hora),
              const SizedBox(height: 20),
              _seccion('LÍDER(ES) D12'),
              _listaChips(grupo.lideresLineaNombres, AppColors.info),
              const SizedBox(height: 16),
              _seccion('LÍDER(ES) D72'),
              _listaChips(grupo.lideresCedulaNombres, AppColors.exito),
              const SizedBox(height: 16),
              _seccion(
                  'MIEMBROS (${grupo.miembrosNombres.length})'),
              if (grupo.miembrosNombres.isEmpty)
                const Text(
                  'Sin miembros registrados aún',
                  style: TextStyle(
                      color: AppColors.textoSecundario, fontSize: 13),
                )
              else
                ...grupo.miembrosNombres.map(
                  (nombre) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.person_outline,
                            color: AppColors.textoSecundario, size: 16),
                        const SizedBox(width: 8),
                        Text(nombre,
                            style: const TextStyle(
                                color: AppColors.textoPrimario,
                                fontSize: 14)),
                      ],
                    ),
                  ),
                ),
              if (grupo.ultimoEditorNombre != null || grupo.fechaUltimaModificacion != null) ...[
                const SizedBox(height: 18),
                Center(
                  child: Text(
                    'Última edición: ${grupo.fechaUltimaModificacion != null ? DateFormat('dd/MM/yyyy HH:mm').format(grupo.fechaUltimaModificacion!) : ''}${grupo.ultimoEditorNombre != null ? ' por ${grupo.ultimoEditorNombre}' : ''}',
                    style: const TextStyle(
                      color: AppColors.textoTerciario,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _chipEstado(String estado) {
    final activo = estado.toLowerCase() == 'activo';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: (activo ? AppColors.exito : AppColors.error)
            .withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        estado,
        style: TextStyle(
          color: activo ? AppColors.exito : AppColors.error,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _filaInfo(IconData icono, String texto) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icono, color: AppColors.textoSecundario, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(texto,
                style: const TextStyle(
                    color: AppColors.textoSecundario, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _seccion(String titulo) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          titulo,
          style: const TextStyle(
            color: AppColors.textoTerciario,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      );

  Widget _listaChips(List<String> nombres, Color color) {
    if (nombres.isEmpty) {
      return const Text(
        'Sin asignar',
        style: TextStyle(color: AppColors.textoSecundario, fontSize: 13),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: nombres
          .map((n) => Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: color.withValues(alpha: 0.4)),
                ),
                child: Text(n,
                    style: TextStyle(
                        color: color,
                        fontSize: 13,
                        fontWeight: FontWeight.w500)),
              ))
          .toList(),
    );
  }
}
