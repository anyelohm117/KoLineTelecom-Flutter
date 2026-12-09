import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/firebase/koline_firebase.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/accent_button.dart';
import '../../core/widgets/backdrop.dart';
import '../../models/rol_usuario.dart';
import '../../providers/ticket_provider.dart';
import '../acceso/password_page.dart';
import '../administracion/paquetes_admin_page.dart';
import '../administracion/usuarios_admin_page.dart';
import '../perfil/perfil_controller.dart';
import '../perfil/perfil_screen.dart';
import '../servicios/asignar_servicio_page.dart';
import '../servicios/bandeja_instalaciones_page.dart';
import '../tickets/reportes_page.dart';
import '../servicios/servicios_page.dart';
import '../servicios/servicios_contratados_repository.dart';

import '../consulta_tickets/tickets_screen.dart';

class HomePage extends StatefulWidget {
  final String uid;
  final RolUsuario rol;
  final String? nombreCuenta;
  final String? correoCuenta;
  final Future<void> Function()? onCerrarSesion;

  const HomePage({
    super.key,
    required this.uid,
    required this.rol,
    this.nombreCuenta,
    this.correoCuenta,
    this.onCerrarSesion,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selected = 0;
  late final _serviciosActivos = ServiciosContratadosRepository(
    KoLineFirebase.firestore,
  ).observarActivos();

  static const _indiceClientes = 4;

  static const _destinosBase = [
    (Icons.dashboard_outlined, 'Resumen'),
    (Icons.people_alt_outlined, 'Mi cuenta'),
    (Icons.receipt_long_outlined, 'Tickets'),
    (Icons.settings_outlined, 'Configuración'),
  ];

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.rol != RolUsuario.admin && selected == _indiceClientes) {
      selected = 0;
    }
  }

  void _abrirPerfil() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (routeContext) => PerfilScreen(
          onGuardado: () => Navigator.of(routeContext).pop(),
          perfilPersistente: true,
          nombreInicial: widget.nombreCuenta,
          correoInicial: widget.correoCuenta,
        ),
      ),
    );
  }

  Future<void> _cerrarSesion() async {
    final cerrarSesion = widget.onCerrarSesion;
    if (cerrarSesion == null) {
      Navigator.of(context).popUntil((ruta) => ruta.isFirst);
      return;
    }

    try {
      await cerrarSesion();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo cerrar la sesión.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final perfil = context.watch<PerfilController>().perfil;
    final estadoTickets = context.watch<TicketProvider>();
    final esAdmin = widget.rol == RolUsuario.admin;
    final destinos = [
      for (var i = 0; i < _destinosBase.length; i++)
        (
          _destinosBase[i].$1,
          esAdmin && i == 1 ? 'Administración' : _destinosBase[i].$2,
        ),
      if (esAdmin) (Icons.groups_outlined, 'Clientes'),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: panel,
        title: const Text.rich(
          TextSpan(
            children: [
              TextSpan(text: 'KoLine '),
              TextSpan(
                text: 'Telecom',
                style: TextStyle(color: cyan),
              ),
            ],
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Mi cuenta',
            icon: const Icon(Icons.account_circle_outlined),
            onSelected: (valor) {
              switch (valor) {
                case 'perfil':
                  _abrirPerfil();
                  break;
                case 'clave':
                  go(context, const PasswordPage());
                  break;
                case 'salir':
                  _cerrarSesion();
                  break;
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'perfil', child: Text('Mi perfil')),
              const PopupMenuItem(
                value: 'clave',
                child: Text('Cambiar contraseña'),
              ),
              const PopupMenuItem(value: 'salir', child: Text('Cerrar sesión')),
            ],
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, size) {
          return Row(
            children: [
              if (size.maxWidth > 750)
                SizedBox(
                  width: 230,
                  child: Material(
                    color: panel,
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        const SizedBox(height: 25),
                        Center(
                          child: Text(
                            widget.rol.etiqueta.toUpperCase(),
                            style: const TextStyle(
                              color: cyan,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        for (var i = 0; i < destinos.length; i++)
                          ListTile(
                            selected: selected == i,
                            selectedColor: cyan,
                            leading: Icon(destinos[i].$1),
                            title: Text(destinos[i].$2),
                            onTap: () => setState(() => selected = i),
                          ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: Backdrop(
                  child: esAdmin && selected == _indiceClientes
                      ? Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1100),
                            child: const ClientesAdminSection(),
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(25),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1100),
                            child: _content(
                              estadoTickets,
                              (perfil?.nombre.isNotEmpty ?? false)
                                  ? perfil?.nombre
                                  : widget.nombreCuenta,
                              perfil?.correo ?? widget.correoCuenta,
                            ),
                          ),
                        ),
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: MediaQuery.sizeOf(context).width <= 750
          ? NavigationBar(
              selectedIndex: selected,
              onDestinationSelected: (valor) {
                setState(() => selected = valor);
              },
              destinations: [
                for (var i = 0; i < destinos.length; i++)
                  NavigationDestination(
                    icon: Icon(destinos[i].$1),
                    label: destinos[i].$2,
                  ),
              ],
            )
          : null,
    );
  }

  Widget _content(
    TicketProvider estadoTickets,
    String? nombre,
    String? correo,
  ) {
    // Configuración del perfil.
    if (selected == 3) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Heading(
            'Configuración',
            'Tu perfil de KoLine',
          ),
          const SizedBox(height: 15),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.account_circle_outlined,
                  size: 64,
                  color: cyan,
                ),
                const SizedBox(height: 20),
                Text(
                  nombre ?? 'Sin perfil registrado',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  correo ?? 'Añade tu nombre y correo.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 24),
                AccentButton(
                  label: 'Editar perfil',
                  onPressed: _abrirPerfil,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Los datos se conservan durante esta sesión.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    // Tickets y cambio de estado.
    // Consulta, búsqueda, filtros y detalle de Vielka.
    if (selected == 2) {
      if (widget.rol.puedeReportar) {
        return ReportesPage(uid: widget.uid, rol: widget.rol, embedded: true);
      }
      return const TicketsScreen(embedded: true, puedeCambiarEstado: false);
    }

    if (selected == 1) {
      if (widget.rol == RolUsuario.admin) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Heading('Administración', 'Cuentas y catálogo de paquetes'),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => go(context, const UsuariosAdminPage()),
              icon: const Icon(Icons.people_outline),
              label: const Text('Usuarios'),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => go(context, const PaquetesAdminPage()),
              icon: const Icon(Icons.wifi),
              label: const Text('Paquetes'),
            ),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Heading('Mi cuenta', 'Perfil de usuario y rol asignado'),
          const SizedBox(height: 18),
          _Card(
            child: ListTile(
              leading: const Icon(Icons.account_circle_outlined, color: cyan),
              title: Text(nombre ?? 'Mi perfil'),
              subtitle: Text([widget.rol.etiqueta, if (correo != null) correo].join(' · ')),
              trailing: const Icon(Icons.chevron_right),
              onTap: _abrirPerfil,
            ),
          ),
        ],
      );
    }

    // Resumen con saludo personalizado.
    final tickets = _Metric(
      icon: Icons.support_agent,
      title: 'Tickets registrados',
      value: estadoTickets.cargando
          ? 'Cargando…'
          : estadoTickets.error != null
              ? 'Error'
              : estadoTickets.tickets.length.toString(),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Heading(
          nombre == null ? 'Bienvenido a KoLine' : 'Hola, $nombre',
          'Panel · ${widget.rol.etiqueta}'
          ' • KoLine Telecom',
        ),
        const SizedBox(height: 24),
        if (widget.rol == RolUsuario.admin)
          StreamBuilder<List<ServicioContratado>>(
            stream: _serviciosActivos,
            builder: (context, snapshot) {
              final servicios = snapshot.data;
              final clientes = servicios?.map((s) => s.clienteUid).toSet();
              final estado = snapshot.hasError ? 'Error' : 'Cargando…';
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  _Metric(
                    icon: Icons.people_outline,
                    title: 'Clientes activos',
                    value: snapshot.hasError
                        ? estado
                        : clientes?.length.toString() ?? estado,
                  ),
                  tickets,
                  _Metric(
                    icon: Icons.wifi,
                    title: 'Servicios activos',
                    value: snapshot.hasError
                        ? estado
                        : servicios?.length.toString() ?? estado,
                  ),
                ],
              );
            },
          )
        else
          tickets,
        const SizedBox(height: 22),
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Acciones rápidas',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => setState(() => selected = 1),
                    icon: const Icon(Icons.people_outline),
                    label: Text(widget.rol == RolUsuario.admin ? 'Administración' : 'Ver mi cuenta'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => setState(() => selected = 2),
                    icon: const Icon(Icons.receipt_long),
                    label: const Text('Ver tickets'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => go(context, ServiciosPage(uid: widget.uid, rol: widget.rol)),
                    icon: const Icon(Icons.wifi),
                    label: Text(widget.rol == RolUsuario.cliente ? 'Paquetes e instalaciones' : 'Paquetes de internet'),
                  ),
                  if (widget.rol.puedeAtenderInstalaciones)
                    OutlinedButton.icon(
                      onPressed: () => go(
                        context,
                        BandejaInstalacionesPage(
                          uid: widget.uid,
                          puedeRegularizar: widget.rol == RolUsuario.admin,
                        ),
                      ),
                      icon: const Icon(Icons.event_note_outlined),
                      label: const Text('Solicitudes de instalación'),
                    ),
                  if (widget.rol.puedeReportar)
                    OutlinedButton.icon(
                      onPressed: () => go(
                        context,
                        ReportesPage(uid: widget.uid, rol: widget.rol),
                      ),
                      icon: const Icon(Icons.add),
                      label: const Text('Nuevo reporte'),
                    ),
                  if (widget.rol == RolUsuario.admin)
                    OutlinedButton.icon(
                      onPressed: () => go(context, const AsignarServicioPage()),
                      icon: const Icon(Icons.person_add_alt_1),
                      label: const Text('Asignar paquete a cliente'),
                    ),
                  OutlinedButton.icon(
                    onPressed: _abrirPerfil,
                    icon: const Icon(Icons.person_outline),
                    label: const Text('Mi perfil'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  final String title;
  final String subtitle;

  const _Heading(this.title, this.subtitle);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(color: Colors.white60),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;

  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: panel.withValues(alpha: .92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: child,
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _Metric({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 225,
      child: _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: cyan, size: 28),
            const SizedBox(height: 17),
            Text(
              title,
              style: const TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
