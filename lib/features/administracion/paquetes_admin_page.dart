import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/firebase/koline_firebase.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/backdrop.dart';
import '../servicios/catalogo_paquetes.dart';
import '../servicios/servicios_repository.dart';

class PaquetesAdminPage extends StatefulWidget {
  const PaquetesAdminPage({super.key});

  @override
  State<PaquetesAdminPage> createState() => _PaquetesAdminPageState();
}

class _PaquetesAdminPageState extends State<PaquetesAdminPage> {
  late final _coleccion = KoLineFirebase.firestore.collection(
    'paquetes_internet',
  );
  late final _paquetes = _coleccion.snapshots();

  void _editar([QueryDocumentSnapshot<Map<String, dynamic>>? documento]) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PaqueteDialog(
        datos: documento?.data(),
        guardar: (datos) async {
          if (documento == null) {
            await _coleccion.add(datos);
          } else {
            await documento.reference.update(datos);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: panel,
        title: const Text('Administración · Paquetes'),
      ),
      body: Backdrop(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _paquetes,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Text('No se pudo consultar el catálogo.'),
              );
            }
            final documentos = snapshot.data?.docs;
            if (documentos == null) {
              return const Center(child: CircularProgressIndicator());
            }
            if (documentos.isEmpty) {
              return const Center(child: Text('Aún no hay paquetes.'));
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 96),
              children: [
                CuadriculaPaquetes(
                  tarjetas: [
                    for (final documento in documentos) _tarjeta(documento),
                  ],
                ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _editar,
        backgroundColor: cyan,
        foregroundColor: navy,
        icon: const Icon(Icons.add),
        label: const Text('Nuevo paquete'),
      ),
    );
  }

  Widget _tarjeta(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final datos = doc.data();
    final paquete = PaqueteInternet.desdeFirestore(doc.id, datos);
    return TarjetaPaquete(
      nombre: paquete?.nombre ?? datos['nombre']?.toString() ?? doc.id,
      paquete: paquete,
      estado: paquete == null
          ? 'Requiere revisión'
          : datos['activo'] == true
          ? 'Activo'
          : 'Inactivo',
      accion: OutlinedButton.icon(
        onPressed: () => _editar(doc),
        icon: const Icon(Icons.edit_outlined),
        label: const Text('Editar paquete'),
      ),
    );
  }
}

class _PaqueteDialog extends StatefulWidget {
  const _PaqueteDialog({this.datos, required this.guardar});

  final Map<String, dynamic>? datos;
  final Future<void> Function(Map<String, dynamic>) guardar;

  @override
  State<_PaqueteDialog> createState() => _PaqueteDialogState();
}

class _PaqueteDialogState extends State<_PaqueteDialog> {
  final _formulario = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: _texto('nombre'));
  late final _descripcion = TextEditingController(text: _texto('descripcion'));
  late final _bajada = TextEditingController(
    text: _entero('bajadaMbps')?.toString(),
  );
  late final _subida = TextEditingController(
    text: _entero('subidaMbps')?.toString(),
  );
  late final _mensualidad = TextEditingController(
    text: _pesos('precioMensualCentavos'),
  );
  late final _instalacion = TextEditingController(
    text: _pesos('costoInstalacionCentavos'),
  );
  late bool _activo = widget.datos?['activo'] == true;
  bool _guardando = false;
  String? _error;

  String? _texto(String campo) {
    final dato = widget.datos?[campo];
    return dato is String ? dato : null;
  }

  int? _entero(String campo) => PaqueteInternet.entero(widget.datos?[campo]);

  String? _pesos(String campo) {
    final centavos = _entero(campo);
    return centavos == null ? null : (centavos / 100).toStringAsFixed(2);
  }

  int? _centavos(String? texto) {
    final valor = (texto ?? '').trim().replaceAll(',', '.');
    if (!RegExp(r'^\d{1,7}(\.\d{1,2})?$').hasMatch(valor)) return null;
    final partes = valor.split('.');
    return int.parse(partes.first) * 100 +
        (partes.length == 1 ? 0 : int.parse(partes.last.padRight(2, '0')));
  }

  @override
  void dispose() {
    for (final controlador in [
      _nombre,
      _descripcion,
      _bajada,
      _subida,
      _mensualidad,
      _instalacion,
    ]) {
      controlador.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_guardando || !_formulario.currentState!.validate()) return;
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await widget.guardar({
        'nombre': _nombre.text.trim(),
        'descripcion': _descripcion.text.trim(),
        'bajadaMbps': int.parse(_bajada.text.trim()),
        'subidaMbps': int.parse(_subida.text.trim()),
        'precioMensualCentavos': _centavos(_mensualidad.text)!,
        'costoInstalacionCentavos': _centavos(_instalacion.text)!,
        'activo': _activo,
      });
      if (mounted) Navigator.of(context).pop();
    } on FirebaseException catch (error) {
      if (!mounted) return;
      setState(() {
        _guardando = false;
        _error = error.code == 'permission-denied'
            ? 'Tu cuenta requiere permisos para editar el catálogo.'
            : 'No se pudo guardar el paquete. Intenta de nuevo.';
      });
    }
  }

  Widget _campo(
    TextEditingController controlador,
    String etiqueta, {
    TextInputType? teclado,
    String? Function(String?)? validar,
    int? maxLength,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controlador,
        enabled: !_guardando,
        maxLength: maxLength,
        keyboardType: teclado,
        decoration: InputDecoration(labelText: etiqueta),
        validator:
            validar ??
            (valor) =>
                (valor ?? '').trim().isEmpty ? 'Completa este campo.' : null,
      ),
    );
  }

  String? _velocidad(String? texto) {
    final valor = int.tryParse((texto ?? '').trim());
    return valor != null && valor > 0 && valor <= 1000000
        ? null
        : 'Escribe un número entero entre 1 y 1,000,000.';
  }

  String? _importe(String? texto) => _centavos(texto) == null
      ? 'Escribe un importe con hasta dos decimales.'
      : null;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_guardando,
      child: AlertDialog(
        title: Text(widget.datos == null ? 'Nuevo paquete' : 'Editar paquete'),
        content: SingleChildScrollView(
          child: Form(
            key: _formulario,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _campo(_nombre, 'Nombre', maxLength: 120),
                _campo(_descripcion, 'Descripción', maxLength: 1000),
                _campo(
                  _bajada,
                  'Bajada en Mbps',
                  teclado: TextInputType.number,
                  validar: _velocidad,
                ),
                _campo(
                  _subida,
                  'Subida en Mbps',
                  teclado: TextInputType.number,
                  validar: _velocidad,
                ),
                _campo(
                  _mensualidad,
                  'Mensualidad en MXN',
                  teclado: const TextInputType.numberWithOptions(decimal: true),
                  validar: _importe,
                ),
                _campo(
                  _instalacion,
                  'Instalación en MXN',
                  teclado: const TextInputType.numberWithOptions(decimal: true),
                  validar: _importe,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Disponible en el catálogo'),
                  value: _activo,
                  onChanged: _guardando
                      ? null
                      : (valor) => setState(() => _activo = valor),
                ),
                if (_error != null) Text(_error!),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _guardando ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: _guardando ? null : _guardar,
            child: Text(_guardando ? 'Guardando…' : 'Guardar paquete'),
          ),
        ],
      ),
    );
  }
}
