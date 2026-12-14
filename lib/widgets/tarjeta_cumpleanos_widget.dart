import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/miembro_model.dart';
import '../models/usuario_iglesia_model.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

class TarjetaCumpleanosWidget extends StatelessWidget {
  final UsuarioIglesia? usuarioActual;

  const TarjetaCumpleanosWidget({
    super.key,
    this.usuarioActual,
  });

  String _limpiarTelefono(String tel) {
    // Elimina espacios, guiones y paréntesis
    return tel.replaceAll(RegExp(r'[^0-9+]'), '');
  }

  Future<void> _abrirWhatsApp(
      BuildContext context, Miembro miembro) async {
    final telLimpio = _limpiarTelefono(miembro.telefono);
    if (telLimpio.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Este miembro no tiene teléfono registrado'),
          backgroundColor: AppColors.advertencia,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final primerNombre = miembro.nombreCompleto.trim().split(' ').first;
    final mensaje =
        '¡Hola $primerNombre! 🎉 De parte de tu familia en la iglesia Esdras '
        'te deseamos un muy feliz cumpleaños. ¡Que Dios te bendiga '
        'grandemente y cumpla los deseos de tu corazón!';

    final uri = Uri.parse(
        'https://wa.me/$telLimpio?text=${Uri.encodeComponent(mensaje)}');

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(uri);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo abrir WhatsApp: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _llamar(BuildContext context, Miembro miembro) async {
    final telLimpio = _limpiarTelefono(miembro.telefono);
    if (telLimpio.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Este miembro no tiene teléfono registrado'),
          backgroundColor: AppColors.advertencia,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final uri = Uri.parse('tel:$telLimpio');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo realizar la llamada: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final firestoreService = FirestoreService();

    // Determinamos filtros según el rol del usuario conectado
    final nivel = usuarioActual?.nivelRol ?? 99;
    final esLiderCedula = nivel == 5;
    // Si es líder de cédula podríamos filtrar por su grupo si lo tiene en su usuario
    final filtrarPorGrupo = esLiderCedula;

    return StreamBuilder<List<Miembro>>(
      stream: firestoreService.getCumpleanerosProximos(
        filtrarPorGrupo: filtrarPorGrupo,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }

        final cumpleaneros = snapshot.data ?? [];

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.fondoTarjeta,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: cumpleaneros.any((m) => m.diasParaCumpleanos == 0)
                  ? AppColors.exito.withValues(alpha: 0.5)
                  : AppColors.borde,
              width: cumpleaneros.any((m) => m.diasParaCumpleanos == 0)
                  ? 1.5
                  : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Encabezado de la tarjeta
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.acentoSuave,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text('🎂',
                            style: TextStyle(fontSize: 16)),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'CUMPLEAÑOS PRÓXIMOS',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                          color: AppColors.textoSecundario,
                        ),
                      ),
                    ],
                  ),
                  if (cumpleaneros.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.acentoSuave,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${cumpleaneros.length}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.acento,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // Lista de cumpleañeros o estado vacío
              if (cumpleaneros.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Icon(Icons.cake_outlined,
                          size: 18, color: AppColors.textoTerciario),
                      SizedBox(width: 8),
                      Text(
                        'No hay cumpleaños en los próximos 2 días',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textoTerciario,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: cumpleaneros.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 16, color: AppColors.borde),
                  itemBuilder: (context, index) {
                    final m = cumpleaneros[index];
                    final dias = m.diasParaCumpleanos ?? 99;
                    final esHoy = dias == 0;
                    final esManana = dias == 1;

                    return Row(
                      children: [
                        // Avatar o iniciales
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: esHoy
                              ? AppColors.exito.withValues(alpha: 0.15)
                              : AppColors.acentoSuave,
                          backgroundImage: m.fotoUrl != null
                              ? NetworkImage(m.fotoUrl!)
                              : null,
                          child: m.fotoUrl == null
                              ? Text(
                                  m.nombreCompleto.isNotEmpty
                                      ? m.nombreCompleto[0].toUpperCase()
                                      : '?',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: esHoy
                                        ? AppColors.exito
                                        : AppColors.acento,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),

                        // Datos del cumpleañero
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      m.nombreCompleto,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textoPrimario,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  // Insignia temporal
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: esHoy
                                          ? AppColors.exito
                                          : esManana
                                              ? AppColors.advertencia
                                              : AppColors.info,
                                      borderRadius:
                                          BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      esHoy
                                          ? '¡HOY!'
                                          : esManana
                                              ? 'MAÑANA'
                                              : 'EN 2 DÍAS',
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Cumple ${m.edadQueCumple} años${m.grupoNombre != null ? " • ${m.grupoNombre}" : ""}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textoSecundario,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Acciones rápidas (WhatsApp y Teléfono)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.chat_bubble_outline,
                                  size: 19, color: AppColors.exito),
                              tooltip: 'Felicitar por WhatsApp',
                              padding: const EdgeInsets.all(6),
                              constraints: const BoxConstraints(),
                              onPressed: () => _abrirWhatsApp(context, m),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.phone_outlined,
                                  size: 19, color: AppColors.acento),
                              tooltip: 'Llamar',
                              padding: const EdgeInsets.all(6),
                              constraints: const BoxConstraints(),
                              onPressed: () => _llamar(context, m),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}
