import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/firebase/koline_firebase.dart';
import '../../models/rol_usuario.dart';
import '../acceso/invitaciones_repository.dart';
import '../servicios/servicios_contratados_repository.dart';

class UsuariosAdminPage extends StatefulWidget {
  const UsuariosAdminPage({super.key});

  @override
  State<UsuariosAdminPage> createState() => _UsuariosAdminPageState();
}

class _UsuariosAdminPageState extends State<UsuariosAdminPage> {
  late final _usuarios = KoLineFirebase.firestore
      .collection('usuarios')
      .where('rol', whereIn: ['cliente', 'tecnico', 'empleado'])
      .snapshots();
  late final _invitaciones = InvitacionesRepository(KoLineFirebase.firestore)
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

class ClientesAdminSection extends StatefulWidget {
  const ClientesAdminSection({super.key});

  @override
  State<ClientesAdminSection> createState() => _ClientesAdminSectionState();
}

class _ClientesAdminSectionState extends State<ClientesAdminSection> {
  late final _clientes = KoLineFirebase.firestore
      .collection('usuarios')
      .where('rol', isEqualTo: RolUsuario.cliente.name)
      .snapshots();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(25, 25, 25, 0),
          child: Text(
            'Clientes',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        Expanded(child: _ListaUsuarios(stream: _clientes, soloClientes: true)),
      ],
    );
  }
}

class _ListaUsuarios extends StatelessWidget {
  const _ListaUsuarios({
    required this.stream,
    this.invitaciones = false,
    this.soloClientes = false,
  });

  final Stream<QuerySnapshot<Map<String, dynamic>>> stream;
  final bool invitaciones;
  final bool soloClientes;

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
                      : soloClientes
                      ? 'Aún no hay clientes registrados.'
                      : 'Aún no hay clientes, técnicos o empleados registrados.',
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
                onTap: !invitaciones && documento.data()['rol'] == 'cliente'
                    ? () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => _ServiciosClientePage(
                            uid: documento.id,
                            nombre:
                                documento.data()['nombre'] as String? ??
                                'Servicios del cliente',
                          ),
                        ),
                      )
                    : null,
                trailing: soloClientes
                    ? const Icon(Icons.chevron_right)
                    : Text(switch (documento.data()['rol']) {
                        'tecnico' => 'Técnico',
                        'empleado' => 'Empleado',
                        _ => 'Cliente',
                      }),
              ),
          ],
        );
      },
    );
  }
}

class _ServiciosClientePage extends StatefulWidget {
  const _ServiciosClientePage({required this.uid, required this.nombre});

  final String uid;
  final String nombre;

  @override
  State<_ServiciosClientePage> createState() => _ServiciosClientePageState();
}

class _ServiciosClientePageState extends State<_ServiciosClientePage> {
  late final _servicios = ServiciosContratadosRepository(
    KoLineFirebase.firestore,
  ).observarDelCliente(widget.uid);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.nombre)),
      body: StreamBuilder<List<ServicioContratado>>(
        stream: _servicios,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('No se pudieron cargar los servicios.'),
            );
          }
          final servicios = snapshot.data;
          if (servicios == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (servicios.isEmpty) {
            return const Center(
              child: Text('Este cliente aún no tiene servicios.'),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final servicio in servicios)
                ListTile(
                  leading: const Icon(Icons.wifi),
                  title: Text(servicio.paqueteNombre),
                  subtitle: Text(servicio.domicilio),
                  trailing: Text(servicio.activo ? 'Activo' : 'Inactivo'),
                ),
            ],
          );
        },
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
  late final _repositorio = InvitacionesRepository(KoLineFirebase.firestore);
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
    final sesion = KoLineFirebase.auth.currentUser;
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
