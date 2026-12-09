import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/firebase/koline_firebase.dart';
import '../../core/widgets/auth_shell.dart';
import 'invitaciones_repository.dart';

class AccesoInvitado extends StatefulWidget {
  const AccesoInvitado({super.key, required this.usuario, required this.panel});

  final User usuario;
  final Widget panel;

  @override
  State<AccesoInvitado> createState() => _AccesoInvitadoState();
}

class _AccesoInvitadoState extends State<AccesoInvitado> {
  late final _repositorio = InvitacionesRepository(KoLineFirebase.firestore);
  late Future<EstadoAccesoInvitado> _estado = _repositorio.comprobar(
    widget.usuario,
  );
  bool _enviando = false;

  void _comprobar() {
    setState(() {
      _estado = () async {
        await widget.usuario.reload();
        final actual = KoLineFirebase.auth.currentUser;
        if (actual == null || actual.uid != widget.usuario.uid) {
          throw StateError('La sesión cambió.');
        }
        if (actual.emailVerified) await actual.getIdToken(true);
        return _repositorio.comprobar(actual);
      }();
    });
  }

  Future<void> _reenviar() async {
    if (_enviando) return;
    setState(() => _enviando = true);
    var mensaje = 'Correo de verificación solicitado.';
    try {
      await widget.usuario.sendEmailVerification();
    } on FirebaseAuthException catch (error) {
      mensaje = error.code == 'too-many-requests'
          ? 'Espera un momento antes de solicitar otro correo.'
          : 'No se pudo enviar el correo. Revisa tu conexión.';
    } finally {
      if (mounted) {
        setState(() => _enviando = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensaje)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<EstadoAccesoInvitado>(
      future: _estado,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.data == EstadoAccesoInvitado.activo) return widget.panel;
        final verificar = snapshot.data == EstadoAccesoInvitado.verificarCorreo;
        return AuthShell(
          title: verificar ? 'Verifica tu correo' : 'Activa tu acceso',
          children: [
            Text(
              snapshot.hasError
                  ? 'No pudimos comprobar tu acceso. Intenta de nuevo.'
                  : verificar
                  ? 'Confirma el correo ${widget.usuario.email} y vuelve aquí.'
                  : 'No encontramos una invitación disponible para '
                        '${widget.usuario.email}. Pide al administrador que invite ese correo.',
              textAlign: TextAlign.center,
            ),
            if (KoLineFirebase.esDemo && verificar)
              const Padding(
                padding: EdgeInsets.only(top: 10),
                child: Text(
                  'Abre el enlace de verificación que aparece en la terminal '
                  'del emulador de Firebase.',
                  textAlign: TextAlign.center,
                ),
              ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _comprobar,
              child: Text(
                verificar ? 'Ya verifiqué mi correo' : 'Comprobar acceso',
              ),
            ),
            if (verificar)
              TextButton(
                onPressed: _enviando ? null : _reenviar,
                child: const Text('Reenviar correo de verificación'),
              ),
            TextButton(
              onPressed: KoLineFirebase.auth.signOut,
              child: const Text('Cerrar sesión'),
            ),
          ],
        );
      },
    );
  }
}
