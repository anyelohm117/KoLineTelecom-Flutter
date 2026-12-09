import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/rol_usuario.dart';

enum EstadoAccesoInvitado { activo, verificarCorreo, sinInvitacion }

class InvitacionesRepository {
  InvitacionesRepository(FirebaseFirestore firestore)
    : _firestore = firestore,
      _invitaciones = firestore.collection('invitaciones_usuarios'),
      _usuarios = firestore.collection('usuarios');

  final FirebaseFirestore _firestore;
  final CollectionReference<Map<String, dynamic>> _invitaciones;
  final CollectionReference<Map<String, dynamic>> _usuarios;

  Stream<QuerySnapshot<Map<String, dynamic>>> observar() {
    return _invitaciones.orderBy('creadaEn', descending: true).snapshots();
  }

  Future<bool> invitar({
    required String correo,
    required String nombre,
    required RolUsuario rol,
    required String adminUid,
  }) {
    final referencia = _invitaciones.doc(correo);
    return _firestore.runTransaction((transaccion) async {
      if ((await transaccion.get(referencia)).exists) return false;
      transaccion.set(referencia, {
        'correo': correo,
        'nombre': nombre,
        'rol': rol.name,
        'creadaPorUid': adminUid,
        'creadaEn': FieldValue.serverTimestamp(),
        'estado': 'pendiente',
      });
      return true;
    });
  }

  Future<EstadoAccesoInvitado> comprobar(User usuario) async {
    final perfil = _usuarios.doc(usuario.uid);
    if ((await perfil.get()).exists) return EstadoAccesoInvitado.activo;

    final correo = usuario.email;
    if (correo == null) return EstadoAccesoInvitado.sinInvitacion;
    if (!usuario.emailVerified) return EstadoAccesoInvitado.verificarCorreo;

    final referencia = _invitaciones.doc(correo.trim().toLowerCase());
    return _firestore.runTransaction((transaccion) async {
      if ((await transaccion.get(perfil)).exists) {
        return EstadoAccesoInvitado.activo;
      }
      final invitacion = (await transaccion.get(referencia)).data();
      if (invitacion == null || invitacion['estado'] != 'pendiente') {
        return EstadoAccesoInvitado.sinInvitacion;
      }

      transaccion.set(perfil, {
        'nombre': invitacion['nombre'],
        'correo': correo,
        'correoContacto': correo,
        'rol': invitacion['rol'],
        'creadoEn': FieldValue.serverTimestamp(),
        'actualizadoEn': FieldValue.serverTimestamp(),
      });
      transaccion.update(referencia, {
        'estado': 'aceptada',
        'aceptadaPorUid': usuario.uid,
        'aceptadaEn': FieldValue.serverTimestamp(),
      });
      return EstadoAccesoInvitado.activo;
    });
  }
}
