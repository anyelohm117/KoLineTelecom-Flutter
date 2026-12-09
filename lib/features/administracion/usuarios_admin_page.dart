import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../models/rol_usuario.dart';

class UsuariosAdminPage extends StatefulWidget {
  const UsuariosAdminPage({super.key});

  @override
  State<UsuariosAdminPage> createState() => _UsuariosAdminPageState();
}

class _UsuariosAdminPageState extends State<UsuariosAdminPage> {
  late final _usuarios = FirebaseFirestore.instance
      .collection('usuarios')
      .where('rol', whereIn: ['cliente', 'empleado']).snapshots();

  Future<void> _nuevoUsuario() async {
    final correo = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const _NuevoUsuarioPage()),
    );
    if (correo != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                'Cuenta creada. Se solicitó el envío del enlace a $correo.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Administración · Usuarios')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _usuarios,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
                child: Text('No se pudo cargar la lista de usuarios.'));
          }
          final documentos = snapshot.data?.docs.toList();
          if (documentos == null) {
            return const Center(child: CircularProgressIndicator());
          }
          documentos
              .sort((a, b) => (a.data()['nombre'] as String? ?? '').compareTo(
                    b.data()['nombre'] as String? ?? '',
                  ));
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
            children: [
              if (documentos.isEmpty)
                const ListTile(
                    title:
                        Text('Aún no hay clientes o empleados registrados.')),
              for (final usuario in documentos)
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: Text(usuario.data()['nombre'] as String? ??
                      'Nombre pendiente'),
                  subtitle: Text(usuario.data()['correo'] as String? ??
                      'Correo pendiente'),
                  trailing: Text(
                    usuario.data()['rol'] == 'empleado'
                        ? 'Empleado'
                        : 'Cliente',
                  ),
                ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nuevoUsuario,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Nuevo usuario'),
      ),
    );
  }
}

class _NuevoUsuarioPage extends StatefulWidget {
  const _NuevoUsuarioPage();

  @override
  State<_NuevoUsuarioPage> createState() => _NuevoUsuarioPageState();
}

class _NuevoUsuarioPageState extends State<_NuevoUsuarioPage> {
  final _formulario = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  RolUsuario _rol = RolUsuario.cliente;
  bool _ocupado = false;
  String? _correoCuentaCreada;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_ocupado || !(_formulario.currentState?.validate() ?? false)) return;

    setState(() {
      _ocupado = true;
      _error = null;
    });
    final correo = _correoCuentaCreada ?? _correo.text.trim().toLowerCase();
    try {
      if (_correoCuentaCreada == null) {
        await FirebaseFunctions.instance.httpsCallable('crearUsuario').call({
          'nombre': _nombre.text.trim(),
          'correo': correo,
          'rol': _rol.name,
        });
        if (!mounted) return;
        setState(() => _correoCuentaCreada = correo);
      }
      try {
        await FirebaseAuth.instance.sendPasswordResetEmail(email: correo);
      } on FirebaseAuthException {
        if (mounted) {
          setState(() {
            _error = 'La cuenta se creó. No se pudo enviar el enlace. '
                'Puedes reintentar el envío.';
          });
        }
        return;
      }
      if (mounted) Navigator.of(context).pop(correo);
    } on FirebaseFunctionsException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = switch (error.code) {
          'already-exists' ||
          'invalid-argument' ||
          'permission-denied' =>
            error.message ?? 'No se pudo crear la cuenta.',
          'not-found' => 'El servicio de alta todavía no está configurado.',
          _ => 'No se pudo completar el alta. Revisa tu conexión y reintenta.',
        };
      });
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editable = !_ocupado && _correoCuentaCreada == null;
    return PopScope(
      canPop: !_ocupado,
      child: Scaffold(
        appBar: AppBar(title: const Text('Nuevo usuario')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Form(
              key: _formulario,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _nombre,
                    enabled: editable,
                    maxLength: 150,
                    textCapitalization: TextCapitalization.words,
                    decoration:
                        const InputDecoration(labelText: 'Nombre completo'),
                    validator: (valor) => (valor ?? '').trim().length < 2
                        ? 'Introduce un nombre válido.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _correo,
                    enabled: editable,
                    maxLength: 254,
                    keyboardType: TextInputType.emailAddress,
                    decoration:
                        const InputDecoration(labelText: 'Correo electrónico'),
                    validator: (valor) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                            .hasMatch((valor ?? '').trim())
                        ? null
                        : 'Introduce un correo válido.',
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<RolUsuario>(
                    initialValue: _rol,
                    decoration: const InputDecoration(labelText: 'Rol'),
                    items: [
                      for (final rol in [
                        RolUsuario.cliente,
                        RolUsuario.empleado
                      ])
                        DropdownMenuItem(value: rol, child: Text(rol.etiqueta)),
                    ],
                    onChanged: editable
                        ? (rol) {
                            if (rol != null) setState(() => _rol = rol);
                          }
                        : null,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                      'La persona recibirá un enlace para definir su contraseña.'),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style:
                          TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _ocupado ? null : _guardar,
                    child: Text(
                      _ocupado
                          ? 'Procesando…'
                          : _correoCuentaCreada == null
                              ? 'Crear y enviar enlace'
                              : 'Reintentar envío',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
