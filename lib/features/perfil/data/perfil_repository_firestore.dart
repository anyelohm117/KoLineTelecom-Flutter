import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/perfil_local.dart';
import '../models/perfil_repository.dart';

class PerfilRepositoryFirestore implements PerfilRepository {
  PerfilRepositoryFirestore({
    required FirebaseFirestore firestore,
    required User usuario,
  }) : _firestore = firestore,
       _usuario = usuario,
       _documento = firestore.collection('usuarios').doc(usuario.uid);

  final FirebaseFirestore _firestore;
  final User _usuario;
  final DocumentReference<Map<String, dynamic>> _documento;

  @override
  Future<PerfilLocal?> leer() async {
    final documento = await _documento.get();
    final datos = documento.data();
    final correo = _usuario.email ?? '';
    final nombre = _usuario.displayName ?? '';
    final perfil = PerfilLocal(
      nombre: datos?['nombre'] as String? ?? nombre,
      correo: datos?['correoContacto'] as String? ?? correo,
    );
    if (datos == null || !datos.containsKey('creadoEn')) {
      await _guardar(perfil, completar: true);
    }
    return perfil;
  }

  @override
  Future<void> guardar(PerfilLocal perfil) async {
    final nombre = perfil.nombre.trim();
    final correo = perfil.correo.trim();
    final formatoCorreo = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    if (nombre.length < 2 || !formatoCorreo.hasMatch(correo)) {
      throw ArgumentError('Introduce un nombre y un correo válidos.');
    }
    await _guardar(PerfilLocal(nombre: nombre, correo: correo));
  }

  Future<void> _guardar(PerfilLocal perfil, {bool completar = false}) {
    return _firestore.runTransaction<void>((transaccion) async {
      final actual = await transaccion.get(_documento);
      final datos = actual.data();
      if (completar && (datos?.containsKey('creadoEn') ?? false)) return;
      transaccion.set(_documento, {
        'nombre': perfil.nombre,
        'correo': _usuario.email ?? '',
        'correoContacto': perfil.correo,
        if (!actual.exists) 'rol': 'cliente',
        if (!(datos?.containsKey('creadoEn') ?? false))
          'creadoEn': FieldValue.serverTimestamp(),
        'actualizadoEn': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }
}
