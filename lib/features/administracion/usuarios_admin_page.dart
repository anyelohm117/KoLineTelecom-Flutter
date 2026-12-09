import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../models/rol_usuario.dart';
import '../acceso/invitaciones_repository.dart';

class UsuariosAdminPage extends StatefulWidget {
  const UsuariosAdminPage({super.key});

  @override
  State<UsuariosAdminPage> createState() => _UsuariosAdminPageState();
}

class _UsuariosAdminPageState extends State<UsuariosAdminPage> {
  late final _usuarios = FirebaseFirestore.instance
      .collection('usuarios')
      .where('rol', whereIn: ['cliente', 'empleado'])
      .snapshots();
  late final _invitaciones = InvitacionesRepository(FirebaseFirestore.instance)
      .observar();

  Future<void> _nuevoUsuario() async {
    final correo = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const _NuevoUsuarioPage()),
    );
    if (correo != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Invitación guardada. La persona puede registrarse con $correo.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Administración · Usuarios'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Usuarios'),
              Tab(text: 'Invitaciones'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _ListaUsuarios(stream: _usuarios),
            _ListaUsuarios(stream: _invitaciones, invitaciones: true),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _nuevoUsuario,
          icon: const Icon(Icons.person_add_alt_1),
          label: const Text('Nuevo usuario'),
        ),
      ),
    );
  }
}

class _ListaUsuarios extends StatelessWidget {
  const _ListaUsuarios({required this.stream, this.invitaciones = false});

  final Stream<QuerySnapshot<Map<String, dynamic>>> stream;
  final bool invitaciones;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('No se pudo cargar la lista.'));
        }
        final documentos = snapshot.data?.docs.toList();
        if (documentos == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!invitaciones) {
          documentos.sort(
            (a, b) => (a.data()['nombre'] as String? ?? '').compareTo(
              b.data()['nombre'] as String? ?? '',
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
          children: [
            if (documentos.isEmpty)
              ListTile(
                title: Text(
                  invitaciones
                      ? 'Aún no hay invitaciones.'
                      : 'Aún no hay clientes o empleados registrados.',
                ),
              ),
            for (final documento in documentos)
              ListTile(
                leading: Icon(
                  invitaciones ? Icons.mail_outline : Icons.person_outline,
                ),
                title: Text(
                  documento.data()['nombre'] as String? ?? 'Nombre pendiente',
                ),
                subtitle: Text(
                  [
                    documento.data()['correo'] as String? ?? 'Correo pendiente',
                    if (invitaciones)
                      documento.data()['estado'] == 'aceptada'
                          ? 'Aceptada'
                          : 'Pendiente',
                  ].join(' · '),
                ),
                trailing: Text(
                  documento.data()['rol'] == 'empleado'
                      ? 'Empleado'
                      : 'Cliente',
                ),
              ),
          ],
        );
      },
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
  late final _repositorio = InvitacionesRepository(FirebaseFirestore.instance);
  RolUsuario _rol = RolUsuario.cliente;
  bool _ocupado = false;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_ocupado || !_formulario.currentState!.validate()) return;
    final sesion = FirebaseAuth.instance.currentUser;
    if (sesion == null) return;

    setState(() {
      _ocupado = true;
      _error = null;
    });
    final correo = _correo.text.trim().toLowerCase();
    try {
      final guardada = await _repositorio.invitar(
        nombre: _nombre.text.trim(),
        correo: correo,
        rol: _rol,
        adminUid: sesion.uid,
      );
      if (!mounted) return;
      if (guardada) {
        Navigator.of(context).pop(correo);
      } else {
        setState(() => _error = 'Ya existe una invitación para ese correo.');
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.code == 'permission-denied'
              ? 'Se requiere permiso de administrador.'
              : 'No se pudo guardar la invitación. Intenta de nuevo.';
        });
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_ocupado,
      child: Scaffold(
        appBar: AppBar(title: const Text('Invitar usuario')),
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
                    enabled: !_ocupado,
                    maxLength: 150,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nombre completo',
                    ),
                    validator: (valor) => (valor ?? '').trim().length < 2
                        ? 'Introduce un nombre válido.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _correo,
                    enabled: !_ocupado,
                    maxLength: 254,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Correo electrónico',
                    ),
                    validator: (valor) =>
                        RegExp(r'^[^\s@/]+@[^\s@/]+\.[^\s@/]+$')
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
                        RolUsuario.empleado,
                      ])
                        DropdownMenuItem(value: rol, child: Text(rol.etiqueta)),
                    ],
                    onChanged: _ocupado
                        ? null
                        : (rol) {
                            if (rol != null) setState(() => _rol = rol);
                          },
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Indícale a la persona que se registre en KoLineTelecom con este correo. '
                    'Recibirá la verificación al crear su cuenta.',
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _ocupado ? null : _guardar,
                    child: Text(_ocupado ? 'Guardando…' : 'Guardar invitación'),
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
