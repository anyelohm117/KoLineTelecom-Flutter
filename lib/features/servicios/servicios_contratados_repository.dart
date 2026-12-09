import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/rol_usuario.dart';
import 'servicios_repository.dart';

class ServicioContratado {
  ServicioContratado.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> documento,
  ) : id = documento.id,
      clienteUid = documento.data()['clienteUid'] as String,
      clienteNombre = documento.data()['clienteNombre'] as String,
      paqueteId = documento.data()['paqueteId'] as String,
      paqueteNombre = documento.data()['paqueteNombre'] as String,
      domicilio = documento.data()['domicilio'] as String,
      activo = documento.data()['estado'] == 'activo';

  final String id;
  final String clienteUid;
  final String clienteNombre;
  final String paqueteId;
  final String paqueteNombre;
  final String domicilio;
  final bool activo;
}

class PerfilOperativo {
  const PerfilOperativo(this.uid, this.nombre);

  final String uid;
  final String nombre;
}

class ServiciosContratadosRepository {
  ServiciosContratadosRepository(FirebaseFirestore firestore)
    : _servicios = firestore.collection('servicios'),
      _usuarios = firestore.collection('usuarios');

  final CollectionReference<Map<String, dynamic>> _servicios;
  final CollectionReference<Map<String, dynamic>> _usuarios;

  Stream<List<ServicioContratado>> observarDelCliente(String uid) {
    return _servicios
        .where('clienteUid', isEqualTo: uid)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map(ServicioContratado.fromDocument).toList(),
        );
  }

  Stream<List<ServicioContratado>> observar(String uid, RolUsuario rol) {
    final query = rol == RolUsuario.admin
        ? _servicios
        : _servicios.where('tecnicosAsignados', arrayContains: uid);
    return query.snapshots().map((snapshot) {
      final servicios = snapshot.docs
          .map(ServicioContratado.fromDocument)
          .toList();
      servicios.sort((a, b) => a.clienteNombre.compareTo(b.clienteNombre));
      return servicios;
    });
  }

  Stream<List<ServicioContratado>> observarActivos() {
    return _servicios
        .where('estado', isEqualTo: 'activo')
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map(ServicioContratado.fromDocument).toList(),
        );
  }

  Future<List<PerfilOperativo>> perfiles(RolUsuario rol) async {
    final snapshot = await _usuarios.where('rol', isEqualTo: rol.name).get();
    final perfiles = snapshot.docs
        .map((documento) {
          final nombre = documento.data()['nombre'] as String?;
          return PerfilOperativo(documento.id, nombre?.trim() ?? '');
        })
        .where((perfil) => perfil.nombre.isNotEmpty)
        .toList();
    perfiles.sort((a, b) => a.nombre.compareTo(b.nombre));
    return perfiles;
  }

  Future<void> activar({
    required PerfilOperativo cliente,
    required PaqueteInternet paquete,
    required String domicilio,
    PerfilOperativo? tecnico,
  }) async {
    await _servicios.add({
      'clienteUid': cliente.uid,
      'clienteNombre': cliente.nombre,
      'paqueteId': paquete.id,
      'paqueteNombre': paquete.nombre,
      'domicilio': domicilio,
      'estado': 'activo',
      'tecnicosAsignados': [if (tecnico != null) tecnico.uid],
      'activadoEn': FieldValue.serverTimestamp(),
    });
  }
}
