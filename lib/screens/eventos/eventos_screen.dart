import 'package:flutter/material.dart';
import '../../models/evento_model.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';
import 'formulario_evento_screen.dart';
import 'detalle_evento_screen.dart';
import 'package:intl/intl.dart';

class EventosScreen extends StatefulWidget {
  const EventosScreen({super.key});

  @override
  State<EventosScreen> createState() => _EventosScreenState();
}

class _EventosScreenState extends State<EventosScreen> {
  final _service = FirestoreService();
  String _filtroTipo = 'todos'; // todos, encuentro, abiertos, finalizados
  String _busqueda = '';
  Map<String, dynamic>? _perfilUsuario;

  @override
  void initState() {
    super.initState();
    _cargarPerfil();
  }

  Future<void> _cargarPerfil() async {
    final u = await _service.getUsuarioActual();
    if (mounted) setState(() => _perfilUsuario = u);
  }

  bool get _puedeCrearEvento {
    final nivel = _perfilUsuario?['nivelRol'] as int? ?? 99;
    final permisos = List<String>.from(_perfilUsuario?['permisos'] ?? []);
    return nivel <= 3 || permisos.contains('editar_eventos') || permisos.contains('control_total');
  }

  String _formatearFecha(DateTime fecha) {
    try {
      return DateFormat('dd MMM yyyy', 'es').format(fecha);
    } catch (_) {
      return DateFormat('dd/MM/yyyy').format(fecha);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondoPrincipal,
      appBar: AppBar(
        title: const Text('Eventos y Encuentros',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        elevation: 0,
        actions: [
          if (_puedeCrearEvento)
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: 'Crear Evento o Encuentro',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const FormularioEventoScreen(),
                  ),
                );
              },
            ),
        ],
      ),
      body: Column(
        children: [
          // Barra de búsqueda y chips de filtro
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: AppColors.fondoTarjeta,
            child: Column(
              children: [
                TextField(
                  onChanged: (v) => setState(() => _busqueda = v),
                  decoration: InputDecoration(
                    hintText: 'Buscar evento, retiro o congreso...',
                    prefixIcon:
                        const Icon(Icons.search, color: AppColors.textoSecundario),
                    filled: true,
                    fillColor: AppColors.fondoInput,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _chipFiltro('todos', 'Todos los eventos'),
                      const SizedBox(width: 8),
                      _chipFiltro(TipoEvento.encuentro, '⛺ Encuentros'),
                      const SizedBox(width: 8),
                      _chipFiltro(TipoEvento.conferencia, '🎤 Conferencias'),
                      const SizedBox(width: 8),
                      _chipFiltro(TipoEvento.campamento, '🔥 Campamentos'),
                      const SizedBox(width: 8),
                      _chipFiltro('finalizados', '📁 Historial'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Lista reactiva de eventos
          Expanded(
            child: StreamBuilder<List<Evento>>(
              stream: _service.getEventos(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                      child: CircularProgressIndicator(color: AppColors.acento));
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline,
                              size: 44, color: AppColors.error),
                          const SizedBox(height: 12),
                          const Text(
                            'Error al cargar los eventos',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textoPrimario,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: AppColors.textoSecundario, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final todos = snapshot.data ?? [];

                final filtrados = todos.where((ev) {
                  if (_filtroTipo == 'finalizados') {
                    if (ev.estado != EstadoEvento.finalizado) return false;
                  } else if (_filtroTipo != 'todos') {
                    if (ev.tipo != _filtroTipo) return false;
                  } else {
                    // Por defecto en 'todos', ocultar cancelados o finalizados antiguos a menos que se busquen
                    if (ev.estado == EstadoEvento.cancelado) return false;
                  }

                  if (_busqueda.isNotEmpty) {
                    final q = _busqueda.toLowerCase();
                    final coincide = ev.titulo.toLowerCase().contains(q) ||
                        (ev.lugar?.toLowerCase().contains(q) ?? false) ||
                        TipoEvento.nombre(ev.tipo).toLowerCase().contains(q);
                    if (!coincide) return false;
                  }

                  return true;
                }).toList();

                if (filtrados.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 70,
                            height: 70,
                            decoration: BoxDecoration(
                              color: AppColors.fondoTarjeta,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.borde),
                            ),
                            child: const Center(
                              child: Text('⛺', style: TextStyle(fontSize: 32)),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text('No hay eventos en esta sección',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textoPrimario)),
                          const SizedBox(height: 6),
                          const Text(
                            'Crea un nuevo Encuentro Espiritual o Actividad para comenzar las postulaciones de células.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: AppColors.textoSecundario, fontSize: 13),
                          ),
                          if (_puedeCrearEvento) ...[
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const FormularioEventoScreen(),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.add),
                              label: const Text('Crear Primer Evento'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.acento,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtrados.length,
                  itemBuilder: (context, index) {
                    final evento = filtrados[index];
                    return _tarjetaEvento(evento);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: _puedeCrearEvento
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const FormularioEventoScreen(),
                  ),
                );
              },
              backgroundColor: AppColors.acento,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Nuevo Evento',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            )
          : null,
    );
  }

  Widget _chipFiltro(String key, String etiqueta) {
    final sel = _filtroTipo == key;
    return ChoiceChip(
      label: Text(etiqueta),
      selected: sel,
      selectedColor: AppColors.acento.withValues(alpha: 0.15),
      labelStyle: TextStyle(
        color: sel ? AppColors.acento : AppColors.textoPrimario,
        fontWeight: sel ? FontWeight.bold : FontWeight.normal,
        fontSize: 12,
      ),
      onSelected: (v) {
        if (v) setState(() => _filtroTipo = key);
      },
    );
  }

  Widget _tarjetaEvento(Evento evento) {
    final esEncuentro = evento.tipo == TipoEvento.encuentro;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.fondoTarjeta,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: esEncuentro
              ? AppColors.acento.withValues(alpha: 0.3)
              : AppColors.borde,
          width: esEncuentro ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DetalleEventoScreen(evento: evento),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Fila superior: Tipo, Modalidad y Estado
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text(TipoEvento.icono(evento.tipo),
                          style: const TextStyle(fontSize: 20)),
                      const SizedBox(width: 8),
                      Text(
                        TipoEvento.nombre(evento.tipo).toUpperCase(),
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.acento,
                            letterSpacing: 0.5),
                      ),
                    ],
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: evento.modalidad ==
                              ModalidadAdmision.postulacionCelular
                          ? Colors.purple.withValues(alpha: 0.12)
                          : AppColors.acento.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      evento.modalidad == ModalidadAdmision.postulacionCelular
                          ? 'Postulación Celular'
                          : 'Abierto',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: evento.modalidad ==
                                ModalidadAdmision.postulacionCelular
                            ? Colors.purple
                            : AppColors.acento,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Título
              Text(
                evento.titulo,
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textoPrimario),
              ),
              const SizedBox(height: 6),

              // Fecha y Lugar
              Row(
                children: [
                  const Icon(Icons.calendar_month,
                      size: 15, color: AppColors.textoSecundario),
                  const SizedBox(width: 6),
                  Text(
                    _formatearFecha(evento.fechaInicio),
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textoSecundario),
                  ),
                  if (evento.lugar != null && evento.lugar!.isNotEmpty) ...[
                    const SizedBox(width: 12),
                    const Icon(Icons.place_outlined,
                        size: 15, color: AppColors.textoSecundario),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        evento.lugar!,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.textoSecundario),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),

              // Barra de Métricas Rápidas: Confirmados y Recaudación
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.check_circle_outline,
                          size: 16, color: AppColors.exito),
                      const SizedBox(width: 4),
                      Text(
                        evento.tieneCupoLimite
                            ? '${evento.totalConfirmados} / ${evento.aforoMaximo} confirmados'
                            : '${evento.totalConfirmados} confirmados (Sí van)',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ],
                  ),
                  Text(
                    evento.esGratuito
                        ? 'Gratis'
                        : '\$${evento.costo.toStringAsFixed(0)} p/p',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: evento.esGratuito
                          ? AppColors.exito
                          : AppColors.textoPrimario,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Botón de acción al pie
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DetalleEventoScreen(evento: evento),
                      ),
                    );
                  },
                  icon: const Icon(Icons.visibility, size: 16),
                  label: const Text('TABLERO & POSTULACIÓN DE CÉLULAS'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.acento,
                    side: const BorderSide(color: AppColors.acento),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
