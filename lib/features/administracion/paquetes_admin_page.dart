import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/firebase/koline_firebase.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/backdrop.dart';
import '../servicios/catalogo_paquetes.dart';
import '../servicios/servicios_repository.dart';

const _paquetesSugeridos = [
  (
    id: 'koline-esencial-30',
    nombre: 'Esencial 30',
    descripcion: 'Para navegar, estudiar y usar redes sociales.',
    bajada: 30,
    subida: 10,
    mensualidad: 29900,
  ),
  (
    id: 'koline-conecta-75',
    nombre: 'Conecta 75',
    descripcion: 'Para videollamadas y entretenimiento en varios dispositivos.',
    bajada: 75,
    subida: 25,
    mensualidad: 39900,
  ),
  (
    id: 'koline-plus-150',
    nombre: 'Plus 150',
    descripcion:
        'Para hogares con teletrabajo, juegos y video en alta definición.',
    bajada: 150,
    subida: 50,
    mensualidad: 54900,
  ),
  (
    id: 'koline-ultra-300',
    nombre: 'Ultra 300',
    descripcion: 'Para hogares con varios dispositivos y uso intensivo.',
    bajada: 300,
    subida: 100,
    mensualidad: 74900,
  ),
];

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

  bool _publicandoSugeridos = false;

  Future<void> _publicarSugeridos() async {
    if (_publicandoSugeridos) return;
    setState(() => _publicandoSugeridos = true);
    try {
      await KoLineFirebase.firestore.runTransaction((tx) async {
        final documentos = <DocumentSnapshot<Map<String, dynamic>>>[];
        for (final paquete in _paquetesSugeridos) {
          documentos.add(await tx.get(_coleccion.doc(paquete.id)));
        }

        for (var i = 0; i < documentos.length; i++) {
          final documento = documentos[i];
          final paquete = _paquetesSugeridos[i];
          if (!documento.exists) {
            tx.set(documento.reference, {
              'nombre': paquete.nombre,
              'descripcion': paquete.descripcion,
              'bajadaMbps': paquete.bajada,
              'subidaMbps': paquete.subida,
              'precioMensualCentavos': paquete.mensualidad,
              'costoInstalacionCentavos': 60000,
              'activo': true,
            });
          } else if (documento.data()?['activo'] != true) {
            tx.update(documento.reference, {'activo': true});
          }
        }
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Los cuatro paquetes ya están publicados.'),
        ),
      );
    } on FirebaseException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se pudieron publicar los paquetes. Revisa tu acceso o edita los datos incompletos.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _publicandoSugeridos = false);
    }
  }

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
            final idsActivos = documentos
                .where((doc) => doc.data()['activo'] == true)
                .map((doc) => doc.id)
                .toSet();
            final faltanSugeridos = _paquetesSugeridos.any(
              (paquete) => !idsActivos.contains(paquete.id),
            );
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 96),
              children: [
                if (faltanSugeridos) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: _publicandoSugeridos
                          ? null
                          : _publicarSugeridos,
                      icon: const Icon(Icons.playlist_add),
                      label: Text(
                        _publicandoSugeridos
                            ? 'Publicando…'
                            : 'Publicar los 4 paquetes sugeridos',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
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
