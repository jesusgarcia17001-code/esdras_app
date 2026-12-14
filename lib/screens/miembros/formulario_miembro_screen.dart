import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/miembro_model.dart';
import '../../services/firestore_service.dart';
import '../../services/storage_service.dart';
import '../../theme/app_theme.dart';

class FormularioMiembroScreen extends StatefulWidget {
  final Miembro? miembro;
  final Future<String?> Function(Miembro) onGuardar;

  const FormularioMiembroScreen(
      {super.key, this.miembro, required this.onGuardar});

  @override
  State<FormularioMiembroScreen> createState() =>
      _FormularioMiembroScreenState();
}

class _FormularioMiembroScreenState
    extends State<FormularioMiembroScreen> {
  final _storageService = StorageService();
  final _firestoreService = FirestoreService();
  bool _cargando = false;
  File? _fotoSeleccionada;
  String? _fotoUrlExistente;

  final _nombre = TextEditingController();
  final _cedula = TextEditingController();
  final _email = TextEditingController();
  final _telefono = TextEditingController();
  final _direccion = TextEditingController();
  final _profesion = TextEditingController();
  final _lugarTrabajo = TextEditingController();
  final _notas = TextEditingController();

  String _genero = 'Masculino';
  String _estadoCivil = 'Soltero';
  String _estado = 'Activo';
  bool _bautizado = false;
  bool _trabaja = false;
  bool _esLider = false;
  String _rolLider = 'Pastor';
  DateTime? _fechaNacimiento;
  DateTime _fechaIngreso = DateTime.now();
  List<String> _ministerios = [];

  // Redes desde Firestore (multi-selección)
  List<String> _redesIdsSel = [];
  List<String> _redesSel = [];
  List<Map<String, dynamic>> _redesDisponibles = [];

  // Grupo desde Firestore (preservado si ya lo tenía)
  String? _grupoId;
  String _grupoNombre = '';

  String _prefijoCedula = 'V';

  final List<String> _ministeriosDisponibles = [
    'Alabanza', 'Ujieres', 'Danza', 'Teatro',
    'Medios audiovisuales', 'Niños', 'Jóvenes',
    'Intercesión', 'Evangelismo', 'Administración',
  ];

  @override
  void initState() {
    super.initState();
    _cargarRedes();
    if (widget.miembro != null) {
      final m = widget.miembro!;
      _nombre.text = m.nombreCompleto;
      if (m.cedula.contains('-')) {
        final partes = m.cedula.split('-');
        _prefijoCedula = partes[0];
        _cedula.text = partes.length > 1 ? partes[1] : '';
      } else {
        _cedula.text = m.cedula;
      }
      _email.text = m.email;
      _telefono.text = m.telefono;
      _direccion.text = m.direccion;
      _profesion.text = m.profesion;
      _lugarTrabajo.text = m.lugarTrabajo;
      _notas.text = m.notas;
      _genero = m.genero;
      _estadoCivil = m.estadoCivil;
      _estado = m.estado;
      _bautizado = m.bautizado;
      _trabaja = m.trabaja;
      _esLider = m.esLider;
      _rolLider = m.rolLider.isEmpty ? 'Pastor' : m.rolLider;
      _fechaNacimiento = m.fechaNacimiento;
      _fechaIngreso = m.fechaIngreso;
      _ministerios = List.from(m.ministerios);
      _fotoUrlExistente = m.fotoUrl;
      _redesIdsSel = List.from(m.redesIds);
      _redesSel = List.from(m.redesNombres);
      _grupoId = m.grupoId;
      _grupoNombre = m.grupoNombre ?? '';
    }
  }

  Future<void> _cargarRedes() async {
    _firestoreService.getRedes().listen((redes) {
      if (!mounted) return;
      setState(() {
        _redesDisponibles = redes
            .map((r) => {
                  'id': r.id ?? '',
                  'nombre': r.nombre,
                  'tipo': r.tipo,
                })
            .toList();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondoPrincipal,
      appBar: AppBar(
        backgroundColor: AppColors.fondoPrincipal,
        title: Text(widget.miembro == null
            ? 'Nuevo miembro'
            : 'Editar miembro'),
        actions: [
          TextButton(
            onPressed: _cargando ? null : _guardar,
            child: _cargando
                ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Text('Guardar',
                    style: TextStyle(
                        color: AppColors.textoPrimario,
                        fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Foto
            Center(
              child: GestureDetector(
                onTap: _seleccionarFoto,
                child: Stack(
                  children: [
                    Container(
                      width: 90, height: 90,
                      decoration: BoxDecoration(
                        color: AppColors.fondoTarjeta,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                            color: AppColors.bordeActivo),
                      ),
                      child: _fotoSeleccionada != null
                          ? ClipRRect(
                              borderRadius:
                                  BorderRadius.circular(23),
                              child: Image.file(
                                  _fotoSeleccionada!,
                                  fit: BoxFit.cover))
                          : _fotoUrlExistente != null
                              ? ClipRRect(
                                  borderRadius:
                                      BorderRadius.circular(23),
                                  child: Image.network(
                                      _fotoUrlExistente!,
                                      fit: BoxFit.cover))
                              : const Icon(
                                  Icons.person_outline,
                                  color: AppColors.textoSecundario,
                                  size: 36),
                    ),
                    Positioned(
                      bottom: 0, right: 0,
                      child: Container(
                        width: 26, height: 26,
                        decoration: BoxDecoration(
                          color: AppColors.textoPrimario,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.camera_alt,
                            color: AppColors.fondoPrincipal,
                            size: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            _tituloSeccion('DATOS PERSONALES'),
            _campo('Nombre completo *', _nombre),
            _campoCedula(),
            _campo('Teléfono', _telefono,
                tipo: TextInputType.phone),
            _campo('Correo electrónico', _email,
                tipo: TextInputType.emailAddress),
            _campo('Dirección', _direccion),
            _selector('Género', ['Masculino', 'Femenino'],
                _genero, (v) => setState(() => _genero = v)),
            _selector(
                'Estado civil',
                ['Soltero', 'Casado', 'Viudo', 'Divorciado'],
                _estadoCivil,
                (v) => setState(() => _estadoCivil = v)),
            _fechaSelector('Fecha de nacimiento',
                _fechaNacimiento,
                (d) => setState(() => _fechaNacimiento = d)),

            const SizedBox(height: 8),
            _tituloSeccion('INFORMACIÓN ESPIRITUAL'),
            _selectorRed(),
            _switchCampo('Bautizado', _bautizado,
                (v) => setState(() => _bautizado = v)),
            _tituloSeccion('MINISTERIOS'),
            _ministeriosSelector(),

            const SizedBox(height: 8),
            _tituloSeccion('INFORMACIÓN LABORAL'),
            _switchCampo('Trabaja actualmente', _trabaja,
                (v) => setState(() => _trabaja = v)),
            if (_trabaja) ...[
              _campo('Profesión', _profesion),
              _campo('Lugar de trabajo', _lugarTrabajo),
            ],

            const SizedBox(height: 8),
            _tituloSeccion('MEMBRESÍA'),
            _selector('Estado', ['Activo', 'Inactivo'],
                _estado, (v) => setState(() => _estado = v)),
            _fechaSelector('Fecha de ingreso', _fechaIngreso,
                (d) => setState(() => _fechaIngreso = d)),
            _switchCampo('Es líder', _esLider,
                (v) => setState(() => _esLider = v)),
            if (_esLider)
              _selector(
                  'Rol de liderazgo',
                  ['Pastor', 'Líder principal',
                    'Líder de línea', 'Líder de cédula'],
                  _rolLider,
                  (v) => setState(() => _rolLider = v)),

            const SizedBox(height: 8),
            _tituloSeccion('NOTAS ADICIONALES'),
            _campoMultilinea('Observaciones', _notas),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _tituloSeccion(String texto) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 4),
      child: Text(texto,
          style: const TextStyle(
              color: AppColors.textoTerciario,
              fontSize: 10,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w600)),
    );
  }

  Widget _campoCedula() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Cédula',
            style: TextStyle(
                color: AppColors.textoSecundario,
                fontSize: 11,
                letterSpacing: 0.8)),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: AppColors.fondoTarjeta,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borde),
          ),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _prefijoCedula,
                    dropdownColor: AppColors.fondoSecundario,
                    style: const TextStyle(
                        color: AppColors.textoPrimario,
                        fontSize: 14),
                    items: ['V', 'E']
                        .map((p) => DropdownMenuItem(
                            value: p,
                            child: Text('$p-')))
                        .toList(),
                    onChanged: (p) => setState(
                        () => _prefijoCedula = p!),
                  ),
                ),
              ),
              Container(
                  width: 0.5,
                  height: 40,
                  color: AppColors.borde),
              Expanded(
                child: TextField(
                  controller: _cedula,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(
                      color: AppColors.textoPrimario,
                      fontSize: 14),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                        horizontal: 12),
                    hintText: '12345678',
                    hintStyle: TextStyle(
                        color: AppColors.textoSecundario),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _campo(String label, TextEditingController ctrl,
      {TextInputType tipo = TextInputType.text}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppColors.textoSecundario,
                fontSize: 11,
                letterSpacing: 0.8)),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: AppColors.fondoTarjeta,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borde),
          ),
          child: TextField(
            controller: ctrl,
            keyboardType: tipo,
            style: const TextStyle(
                color: AppColors.textoPrimario, fontSize: 14),
            decoration: const InputDecoration(
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(
                  horizontal: 16, vertical: 14),
            ),
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _campoMultilinea(
      String label, TextEditingController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppColors.textoSecundario,
                fontSize: 11,
                letterSpacing: 0.8)),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: AppColors.fondoTarjeta,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borde),
          ),
          child: TextField(
            controller: ctrl,
            maxLines: 3,
            style: const TextStyle(
                color: AppColors.textoPrimario, fontSize: 14),
            decoration: const InputDecoration(
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(
                  horizontal: 16, vertical: 14),
            ),
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _selector(String label, List<String> opciones,
      String valor, Function(String) onChange) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppColors.textoSecundario,
                fontSize: 11,
                letterSpacing: 0.8)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.fondoTarjeta,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borde),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: opciones.contains(valor)
                  ? valor
                  : opciones.first,
              isExpanded: true,
              dropdownColor: AppColors.fondoSecundario,
              style: const TextStyle(
                  color: AppColors.textoPrimario,
                  fontSize: 14),
              items: opciones
                  .map((o) => DropdownMenuItem(
                      value: o, child: Text(o)))
                  .toList(),
              onChanged: (v) => onChange(v!),
            ),
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _switchCampo(String label, bool valor,
      Function(bool) onChange) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(
          horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.fondoTarjeta,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borde),
      ),
      child: Row(
        children: [
          Text(label,
              style: const TextStyle(
                  color: AppColors.textoPrimario,
                  fontSize: 14)),
          const Spacer(),
          Switch(
            value: valor,
            onChanged: onChange,
            activeThumbColor: AppColors.textoPrimario,
            activeTrackColor: AppColors.bordeActivo,
          ),
        ],
      ),
    );
  }

  Widget _fechaSelector(String label, DateTime? valor,
      Function(DateTime) onChange) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppColors.textoSecundario,
                fontSize: 11,
                letterSpacing: 0.8)),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: valor ?? DateTime(2000),
              firstDate: DateTime(1920),
              lastDate: DateTime.now(),
              builder: (_, child) => Theme(
                data: ThemeData.dark().copyWith(
                  colorScheme: const ColorScheme.dark(
                      primary: Colors.white),
                ),
                child: child!,
              ),
            );
            if (d != null) onChange(d);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.fondoTarjeta,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borde),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today_outlined,
                    color: AppColors.textoSecundario,
                    size: 16),
                const SizedBox(width: 10),
                Text(
                  valor != null
                      ? DateFormat('dd/MM/yyyy').format(valor)
                      : 'Seleccionar fecha',
                  style: TextStyle(
                      color: valor != null
                          ? AppColors.textoPrimario
                          : AppColors.textoSecundario,
                      fontSize: 14),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _ministeriosSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _ministeriosDisponibles.map((min) {
            final sel = _ministerios.contains(min);
            return GestureDetector(
              onTap: () => setState(() {
                if (sel) {
                  _ministerios.remove(min);
                } else {
                  _ministerios.add(min);
                }
              }),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: sel
                      ? AppColors.textoPrimario
                      : AppColors.fondoTarjeta,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: sel
                          ? AppColors.textoPrimario
                          : AppColors.borde),
                ),
                child: Text(min,
                    style: TextStyle(
                        color: sel
                            ? AppColors.fondoPrincipal
                            : AppColors.textoSecundario,
                        fontSize: 12)),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _selectorRed() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('RED',
            style: TextStyle(
                color: AppColors.textoSecundario,
                fontSize: 11,
                letterSpacing: 0.8)),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () => _mostrarSelectorRed(),
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.fondoTarjeta,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borde),
            ),
            child: Row(
              children: [
                const Icon(Icons.hub_outlined,
                    color: AppColors.textoSecundario,
                    size: 16),
                const SizedBox(width: 10),
                Expanded(
                  child: _redesSel.isEmpty
                      ? const Text(
                          'Seleccionar redes',
                          style: TextStyle(
                              color: AppColors.textoSecundario,
                              fontSize: 14),
                        )
                      : Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _redesSel
                              .map((nombre) => Container(
                                    padding:
                                        const EdgeInsets
                                            .symmetric(
                                            horizontal: 10,
                                            vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors
                                          .acentoSuave,
                                      borderRadius:
                                          BorderRadius
                                              .circular(20),
                                    ),
                                    child: Text(
                                      nombre,
                                      style: const TextStyle(
                                          color: AppColors
                                              .acento,
                                          fontSize: 12,
                                          fontWeight:
                                              FontWeight
                                                  .w600),
                                    ),
                                  ))
                              .toList(),
                        ),
                ),
                if (_redesSel.isNotEmpty)
                  GestureDetector(
                    onTap: () => setState(() {
                      _redesIdsSel.clear();
                      _redesSel.clear();
                    }),
                    child: const Icon(Icons.close,
                        color: AppColors.textoSecundario,
                        size: 16),
                  )
                else
                  const Icon(Icons.chevron_right,
                      color: AppColors.textoTerciario,
                      size: 16),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  void _mostrarSelectorRed() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.fondoSecundario,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          child: SingleChildScrollView(
            child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                    color: AppColors.borde,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
              children: [
                const Text('Seleccionar redes',
                    style: TextStyle(
                        color: AppColors.textoPrimario,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
                TextButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context)
                        .showSnackBar(
                      const SnackBar(
                        content: Text(
                            'Ve al módulo Redes para crear una nueva red'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  icon: const Icon(Icons.add,
                      size: 16,
                      color: AppColors.textoPrimario),
                  label: const Text('Nueva red',
                      style: TextStyle(
                          color: AppColors.textoPrimario,
                          fontSize: 12)),
                ),
              ],
            ),
            const Text(
                'Un miembro puede pertenecer a varias redes',
                style: TextStyle(
                    color: AppColors.textoSecundario,
                    fontSize: 12)),
            const SizedBox(height: 12),
            if (_redesDisponibles.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.fondoTarjeta,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borde),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.hub_outlined,
                        color: AppColors.textoSecundario,
                        size: 32),
                    SizedBox(height: 8),
                    Text('No hay redes creadas',
                        style: TextStyle(
                            color: AppColors.textoSecundario,
                            fontSize: 14)),
                    SizedBox(height: 4),
                    Text('Ve al módulo Redes para crear una',
                        style: TextStyle(
                            color: AppColors.textoTerciario,
                            fontSize: 12)),
                  ],
                ),
              )
            else ...[
              ...(_redesDisponibles.map((r) {
                final sel = _redesIdsSel.contains(r['id']);
                final emoji =
                    r['tipo'] == 'Hombres' ? '👨' :
                    r['tipo'] == 'Mujeres' ? '👩' :
                    r['tipo'] == 'Jóvenes' ? '🧑' :
                    r['tipo'] == 'Niños' ? '👦' :
                    r['tipo'] == 'Adultos mayores' ? '👴' : '👥';
                return GestureDetector(
                  onTap: () {
                    setS(() {
                      setState(() {
                        if (sel) {
                          _redesIdsSel.remove(r['id']);
                          _redesSel.remove(r['nombre']);
                        } else {
                          _redesIdsSel.add(r['id']);
                          _redesSel.add(r['nombre']);
                        }
                      });
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: sel
                          ? AppColors.acentoSuave
                          : AppColors.fondoTarjeta,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: sel
                              ? AppColors.bordeActivo
                              : AppColors.borde),
                    ),
                    child: Row(
                      children: [
                        Text(emoji,
                            style: const TextStyle(
                                fontSize: 20)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(r['nombre'],
                                  style: const TextStyle(
                                      color: AppColors
                                          .textoPrimario,
                                      fontSize: 14,
                                      fontWeight:
                                          FontWeight.w500)),
                              Text('Red de ${r['tipo']}',
                                  style: const TextStyle(
                                      color: AppColors
                                          .textoSecundario,
                                      fontSize: 12)),
                            ],
                          ),
                        ),
                        Icon(
                          sel
                              ? Icons.check_box
                              : Icons
                                  .check_box_outline_blank,
                          color: sel
                              ? AppColors.acento
                              : AppColors.textoTerciario,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                );
              })),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Confirmar'),
                ),
              ),
            ],
          ],
            ),
          ),
        ),
        ),
      ),
    );
  }

  Future<void> _seleccionarFoto() async {
    final foto = await _storageService.seleccionarFoto();
    if (foto != null) setState(() => _fotoSeleccionada = foto);
  }

  Future<void> _guardar() async {
    if (_nombre.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El nombre es obligatorio'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() => _cargando = true);

    String? fotoUrl = _fotoUrlExistente;
    if (_fotoSeleccionada != null) {
      final tempId =
          DateTime.now().millisecondsSinceEpoch.toString();
      fotoUrl = await _storageService.subirFotoMiembro(
          _fotoSeleccionada!, tempId);
    }

    final cedulaCompleta = _cedula.text.isNotEmpty
        ? '$_prefijoCedula-${_cedula.text.trim()}'
        : '';

    final miembro = Miembro(
      nombreCompleto: _nombre.text.trim(),
      cedula: cedulaCompleta,
      email: _email.text.trim(),
      telefono: _telefono.text.trim(),
      direccion: _direccion.text.trim(),
      fotoUrl: fotoUrl,
      fechaNacimiento: _fechaNacimiento,
      genero: _genero,
      estadoCivil: _estadoCivil,
      bautizado: _bautizado,
      redesIds: _redesIdsSel,
      redesNombres: _redesSel,
      ministerios: _ministerios,
      rolIglesia: _esLider ? _rolLider : '',
      trabaja: _trabaja,
      profesion: _profesion.text.trim(),
      lugarTrabajo: _lugarTrabajo.text.trim(),
      estado: _estado,
      fechaIngreso: _fechaIngreso,
      grupoId: _grupoId,
      grupoNombre:
          _grupoNombre.isEmpty ? null : _grupoNombre,
      notas: _notas.text.trim(),
      esLider: _esLider,
      rolLider: _esLider ? _rolLider : '',
      fechaRegistro:
          widget.miembro?.fechaRegistro ?? DateTime.now(),
    );

    // Nota: NO hace falta sincronizar manualmente al miembro con sus
    // Redes aquí. onGuardar ya llama a agregarMiembro()/actualizarMiembro()
    // en FirestoreService, y esos métodos sincronizan automáticamente al
    // miembro con la lista de miembros/líderes de cada Red que se le
    // haya asignado (ver _sincronizarRedesDeMiembro en firestore_service.dart).
    await widget.onGuardar(miembro);

    if (!mounted) return;
    setState(() => _cargando = false);

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Miembro guardado correctamente'),
        backgroundColor: AppColors.exito,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
