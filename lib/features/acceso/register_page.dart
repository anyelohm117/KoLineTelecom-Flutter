import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/widgets/auth_shell.dart';
import '../../core/widgets/accent_button.dart';

// Pantalla para registrar nuevos usuarios
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  Future<void> _registrar() async {
    if (_enviando) return;

    final nombre = _nombre.text.trim();
    final correo = _correo.text.trim();
    final contrasena = _contrasena.text;

    if (nombre.length < 2 ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(correo) ||
        contrasena.length < 6) {
      _aviso('Escribe tu nombre, un correo válido y al menos 6 caracteres de contraseña.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _enviando = true);
    try {
      final credencial = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: correo, password: contrasena);
      try {
        await credencial.user?.updateDisplayName(nombre);
      } on FirebaseAuthException {
        if (mounted) _aviso('Cuenta creada. Puedes completar tu nombre en Mi perfil.');
      }
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      final mensaje = switch (error.code) {
        'email-already-in-use' => 'Ese correo ya está registrado.',
        'invalid-email' => 'Introduce un correo válido.',
        'weak-password' => 'Elige una contraseña más segura.',
        'network-request-failed' => 'Revisa tu conexión e inténtalo de nuevo.',
        _ => 'No se pudo crear la cuenta.',
      };
      _aviso(mensaje);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  void _aviso(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Crear cuenta',
      children: [
        // Campo de nombre completo
        TextField(
          controller: _nombre,
          enabled: !_enviando,
          decoration: const InputDecoration(
            labelText: 'Nombre completo',
            prefixIcon: Icon(
              Icons.person_outline,
            ),
          ),
        ),

        const SizedBox(height: 14),

        // Campo de correo electrónico
        TextField(
          controller: _correo,
          enabled: !_enviando,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Correo electrónico',
            prefixIcon: Icon(
              Icons.email_outlined,
            ),
          ),
        ),

        const SizedBox(height: 14),

        // Campo de contraseña
        TextField(
          controller: _contrasena,
          enabled: !_enviando,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Contraseña',
            prefixIcon: Icon(
              Icons.lock_outline,
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Botón para registrar una cuenta
        AccentButton(
          label: _enviando ? 'Registrando…' : 'Registrarme',
          onPressed: _enviando ? null : _registrar,
        ),

        // Botón para regresar al inicio de sesión
        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },
          child: const Text(
            'Volver al inicio de sesión',
          ),
        ),
      ],
    );
  }
}
