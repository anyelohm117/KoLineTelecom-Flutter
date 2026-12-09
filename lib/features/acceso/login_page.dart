import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/firebase/koline_firebase.dart';
import '../../core/theme/app_colors.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/widgets/auth_shell.dart';
import '../../core/widgets/accent_button.dart';

import 'register_page.dart';
import 'recovery_page.dart';

// Pantalla principal de inicio de sesión
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // Controladores y clave del formulario
  final formKey = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();

  // Control de visibilidad de la contraseña
  bool obscured = true;
  bool _enviando = false;

  Future<void> _iniciarSesion() async {
    if (_enviando || !(formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _enviando = true);
    try {
      await KoLineFirebase.auth.signInWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      final mensaje = switch (error.code) {
        'invalid-credential' || 'wrong-password' || 'user-not-found' =>
          'El correo o la contraseña son incorrectos.',
        'invalid-email' => 'Introduce un correo válido.',
        'network-request-failed' => 'Revisa tu conexión e inténtalo de nuevo.',
        'too-many-requests' => 'Espera un momento antes de volver a intentar.',
        _ => 'No se pudo iniciar sesión (${error.code}).',
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mensaje)),
      );
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: '',
      children: [
        // Formulario de inicio de sesión
        Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Campo de correo electrónico
              const _Label('CORREO ELECTRÓNICO'),

              TextFormField(
                controller: email,
                enabled: !_enviando,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.email_outlined),
                  hintText: 'usuario@koline.com',
                ),
                validator: (v) {
                  return v == null || !v.contains('@')
                      ? 'Introduce un correo válido'
                      : null;
                },
              ),

              const SizedBox(height: 20),

              // Campo de contraseña
              const _Label('CONTRASEÑA'),

              TextFormField(
                controller: password,
                enabled: !_enviando,
                obscureText: obscured,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.lock_outline),
                  hintText: '••••••••',

                  // Mostrar u ocultar contraseña
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscured
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () {
                      setState(() {
                        obscured = !obscured;
                      });
                    },
                  ),
                ),
                validator: (v) {
                  return v == null || v.isEmpty
                      ? 'Introduce la contraseña'
                      : null;
                },
              ),

              const SizedBox(height: 25),

              // Botón de inicio de sesión
              AccentButton(
                label: _enviando ? 'Ingresando…' : 'Iniciar sesión →',
                onPressed: _enviando ? null : _iniciarSesion,
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),
        const Divider(color: Colors.white12),

        // Opción para registrar una cuenta
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              '¿No tienes cuenta?',
              style: TextStyle(
                color: Colors.white60,
              ),
            ),

            TextButton(
              onPressed: () {
                go(context, const RegisterPage());
              },
              child: const Text(
                'Regístrate aquí',
                style: TextStyle(
                  color: cyan,
                ),
              ),
            ),
          ],
        ),

        // Recuperación de contraseña
        TextButton(
          onPressed: () {
            go(context, const RecoveryPage());
          },
          child: const Text(
            'Olvidé mi contraseña',
            style: TextStyle(
              color: Colors.white54,
            ),
          ),
        ),
      ],
    );
  }
}

// Etiqueta personalizada para los campos del formulario
class _Label extends StatelessWidget {
  final String text;

  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Text(
        text,
        style: const TextStyle(
          color: cyan,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1,
        ),
      ),
    );
  }
}
