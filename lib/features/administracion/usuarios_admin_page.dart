import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/firebase/koline_firebase.dart';
import '../../core/theme/app_colors.dart';
import '../../models/rol_usuario.dart';
import '../acceso/invitaciones_repository.dart';
import '../servicios/servicios_contratados_repository.dart';
import '../servicios/servicios_repository.dart';

class UsuariosAdminPage extends StatefulWidget {
  const UsuariosAdminPage({super.key});

  @override
  State<UsuariosAdminPage> createState() => _UsuariosAdminPageState();
}

class _UsuariosAdminPageState extends State<UsuariosAdminPage> {
  late final _usuarios = KoLineFirebase.firestore
      .collection('usuarios')
      .where('rol', whereIn: ['cliente', 'tecnico', 'empleado']).snapshots();
  late final _invitaciones =
      InvitacionesRepository(KoLineFirebase.firestore).observar();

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
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _clientes,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(
                  child: Text('No se pudieron cargar los clientes.'),
                );
              }
              final clientes = snapshot.data?.docs.toList();
              if (clientes == null) {
                return const Center(child: CircularProgressIndicator());
              }
              if (clientes.isEmpty) {
                return const Center(
                  child: Text('Aún no hay clientes registrados.'),
                );
              }
              clientes.sort(
                (a, b) => _nombreCliente(a)
                    .toLowerCase()
                    .compareTo(_nombreCliente(b).toLowerCase()),
              );
              return _TarjetasClientes(clientes: clientes);
            },
          ),
        ),
      ],
    );
  }
}

String _nombreCliente(QueryDocumentSnapshot<Map<String, dynamic>> cliente) {
  final nombre = cliente.data()['nombre'];
  return nombre is String && nombre.trim().isNotEmpty
      ? nombre.trim()
      : 'Nombre pendiente';
}

void _abrirServiciosCliente(
  BuildContext context,
  QueryDocumentSnapshot<Map<String, dynamic>> cliente,
) {
  Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => _ServiciosClientePage(
        uid: cliente.id,
        nombre: _nombreCliente(cliente),
      ),
    ),
  );
}

class _TarjetasClientes extends StatelessWidget {
  const _TarjetasClientes({required this.clientes});

  final List<QueryDocumentSnapshot<Map<String, dynamic>>> clientes;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const margen = 25.0;
        const espacio = 16.0;
        final ancho = constraints.maxWidth - margen * 2;
        final columnas = ancho >= 3 * 280 + 2 * espacio
            ? 3
            : ancho >= 2 * 280 + espacio
                ? 2
                : 1;
        final anchoTarjeta = (ancho - (columnas - 1) * espacio) / columnas;
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(margen, 20, margen, 25),
          itemCount: (clientes.length + columnas - 1) ~/ columnas,
          itemBuilder: (context, fila) {
            final inicio = fila * columnas;
            return Padding(
              padding: const EdgeInsets.only(bottom: espacio),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final cliente
                      in clientes.skip(inicio).take(columnas)) ...[
                    if (cliente != clientes[inicio])
                      const SizedBox(width: espacio),
                    SizedBox(
                      width: anchoTarjeta,
                      child: _TarjetaCliente(
                        cliente: cliente,
                        onTap: () => _abrirServiciosCliente(context, cliente),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _TarjetaCliente extends StatelessWidget {
  const _TarjetaCliente({required this.cliente, required this.onTap});

  final QueryDocumentSnapshot<Map<String, dynamic>> cliente;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final datos = cliente.data();
    final nombre = _nombreCliente(cliente);
    final correo = datos['correo']?.toString().trim();
    final iniciales = nombre
        .split(RegExp(r'\s+'))
        .take(2)
        .map((palabra) => palabra.characters.first.toUpperCase())
        .join();
    final tema = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      color: panel,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Colors.white24),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: CircleAvatar(
                  radius: 23,
                  backgroundColor: cyan.withValues(alpha: .14),
                  foregroundColor: cyan,
                  child: Text(
                    iniciales,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(nombre, style: tema.titleMedium),
              const SizedBox(height: 4),
              Text(
                correo == null || correo.isEmpty ? 'Correo pendiente' : correo,
                style: tema.bodyMedium?.copyWith(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              const Divider(height: 1, color: Colors.white24),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Ver servicios',
                      style: tema.labelLarge?.copyWith(color: cyan),
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 20, color: cyan),
                ],
              ),
            ],
          ),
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
                    ? () => _abrirServiciosCliente(context, documento)
                    : null,
                trailing: Text(switch (documento.data()['rol']) {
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
  late final _repositorio = ServiciosContratadosRepository(
    KoLineFirebase.firestore,
  );
  late final _servicios = _repositorio.observarDelCliente(widget.uid);
  bool _cambiandoPaquete = false;

  Future<void> _editarPaquete(ServicioContratado servicio) async {
    setState(() => _cambiandoPaquete = true);
    try {
      final paquete = await showDialog<PaqueteInternet>(
        context: context,
        builder: (_) => _CambiarPaqueteDialog(servicio: servicio),
      );
      if (!mounted || paquete == null) return;
      await _repositorio.cambiarPaquete(servicio: servicio, paquete: paquete);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Paquete actualizado.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is StateError
                ? error.message
                : error is FirebaseException &&
                        error.code == 'permission-denied'
                    ? 'Firestore rechazó el cambio. Verifica el acceso de administrador y las reglas publicadas.'
                    : 'No se pudo cambiar el paquete. Intenta de nuevo.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _cambiandoPaquete = false);
    }
  }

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
                  trailing: servicio.activo
                      ? IconButton(
                          tooltip: 'Cambiar paquete',
                          onPressed: _cambiandoPaquete
                              ? null
                              : () => _editarPaquete(servicio),
                          icon: const Icon(Icons.edit_outlined),
                        )
                      : const Text('Inactivo'),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CambiarPaqueteDialog extends StatefulWidget {
  const _CambiarPaqueteDialog({required this.servicio});

  final ServicioContratado servicio;

  @override
  State<_CambiarPaqueteDialog> createState() => _CambiarPaqueteDialogState();
}

class _CambiarPaqueteDialogState extends State<_CambiarPaqueteDialog> {
  late final _catalogo = ServiciosRepository.observarCatalogo(
    KoLineFirebase.firestore.collection('paquetes_internet'),
  ).first;
  PaqueteInternet? _seleccion;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<PaqueteInternet>>(
      future: _catalogo,
      builder: (context, snapshot) {
        final paquetes = snapshot.data
            ?.where((paquete) => paquete.id != widget.servicio.paqueteId)
            .toList();
        return AlertDialog(
          title: const Text('Cambiar paquete'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Paquete actual: ${widget.servicio.paqueteNombre}'),
              const SizedBox(height: 16),
              if (snapshot.hasError)
                const Text('No se pudo cargar el catálogo de paquetes.')
              else if (paquetes == null)
                const LinearProgressIndicator()
              else if (paquetes.isEmpty)
                const Text('No hay otro paquete activo disponible.')
              else
                DropdownButtonFormField<PaqueteInternet>(
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Nuevo paquete'),
                  items: [
                    for (final paquete in paquetes)
                      DropdownMenuItem(
                        value: paquete,
                        child: Text(
                          paquete.nombre,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (valor) => setState(() => _seleccion = valor),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: _seleccion == null
                  ? null
                  : () => Navigator.of(context).pop(_seleccion),
              child: const Text('Guardar cambio'),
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
  final _domicilio = TextEditingController();
  final _uidFirebase = TextEditingController();
  late final _repositorio = InvitacionesRepository(KoLineFirebase.firestore);
  late final _catalogo = ServiciosRepository.observarCatalogo(
    KoLineFirebase.firestore.collection('paquetes_internet'),
  ).first;
  PaqueteInternet? _paquete;
  RolUsuario _rol = RolUsuario.cliente;
  bool _ocupado = false;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _domicilio.dispose();
    _uidFirebase.dispose();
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
    final paquete = _rol == RolUsuario.cliente ? _paquete : null;
    final uid = _uidFirebase.text.trim();
    try {
      final guardada = await _repositorio.invitar(
        nombre: _nombre.text.trim(),
        correo: correo,
        rol: _rol,
        adminUid: sesion.uid,
        uidFirebase: _rol == RolUsuario.cliente && uid.isNotEmpty ? uid : null,
        servicio: paquete == null
            ? null
            : (
                paqueteId: paquete.id,
                paqueteNombre: paquete.nombre,
                domicilio: _domicilio.text.trim(),
              ),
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
              ? 'Firestore rechazó la invitación. Verifica el acceso, el paquete y las reglas publicadas.'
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
                  if (_rol == RolUsuario.cliente) ...[
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _uidFirebase,
                      enabled: !_ocupado,
                      maxLength: 128,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'UID de Firebase Authentication (opcional)',
                        helperText:
                            'Pega el UID de la cuenta creada en Firebase para activarla sin correo de verificación.',
                        helperMaxLines: 3,
                      ),
                      validator: (valor) {
                        final uid = (valor ?? '').trim();
                        return uid.isNotEmpty &&
                                !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(uid)
                            ? 'Introduce un UID válido.'
                            : null;
                      },
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    FutureBuilder<List<PaqueteInternet>>(
                      future: _catalogo,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return const Text(
                            'No se pudo cargar el catálogo. Puedes guardar la invitación sin paquete.',
                          );
                        }
                        final paquetes = snapshot.data;
                        if (paquetes == null)
                          return const LinearProgressIndicator();
                        return DropdownButtonFormField<PaqueteInternet>(
                          initialValue: _paquete,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Paquete de internet (opcional)',
                          ),
                          items: [
                            const DropdownMenuItem(child: Text('Sin asignar')),
                            for (final paquete in paquetes)
                              DropdownMenuItem(
                                value: paquete,
                                child: Text(paquete.nombre,
                                    overflow: TextOverflow.ellipsis),
                              ),
                          ],
                          onChanged: _ocupado
                              ? null
                              : (paquete) => setState(() => _paquete = paquete),
                        );
                      },
                    ),
                    if (_paquete != null) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _domicilio,
                        enabled: !_ocupado,
                        maxLength: 300,
                        decoration: const InputDecoration(
                          labelText: 'Domicilio del servicio',
                          helperText:
                              'El paquete se activa al aceptar la invitación.',
                          helperMaxLines: 2,
                        ),
                        validator: (valor) => (valor ?? '').trim().length < 5
                            ? 'Escribe el domicilio completo.'
                            : null,
                      ),
                    ],
                  ],
                  const SizedBox(height: 12),
                  Text(
                    _rol == RolUsuario.cliente &&
                            _uidFirebase.text.trim().isNotEmpty
                        ? 'Usa el correo exacto de Firebase Authentication. El cliente iniciará sesión con la cuenta existente.'
                        : 'Indícale a la persona que se registre en KoLineTelecom con este correo. '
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
