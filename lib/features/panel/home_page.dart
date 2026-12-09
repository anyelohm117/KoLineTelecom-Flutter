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
import 'cuenta_cliente.dart';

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
        elevation: 0,
        shape: const Border(bottom: BorderSide(color: Colors.white12)),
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
                    shape: const Border(
                      right: BorderSide(color: Colors.white12),
                    ),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(12, 24, 12, 16),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
                          child: Text(
                            widget.rol.etiqueta,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        for (var i = 0; i < destinos.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              selected: selected == i,
                              selectedColor: cyan,
                              selectedTileColor: cyan.withValues(alpha: .10),
                              leading: Icon(destinos[i].$1, size: 22),
                              title: Text(destinos[i].$2),
                              onTap: () => setState(() => selected = i),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: SizedBox.expand(
                  child: Backdrop(
                    child: esAdmin && selected == _indiceClientes
                        ? Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1100),
                              child: const ClientesAdminSection(),
                            ),
                          )
                        : SingleChildScrollView(
                            padding: EdgeInsets.all(
                              size.maxWidth > 750 ? 32 : 16,
                            ),
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 1100,
                                ),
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
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: MediaQuery.sizeOf(context).width <= 750
          ? NavigationBar(
              backgroundColor: panel,
              indicatorColor: cyan.withValues(alpha: .16),
              labelBehavior:
                  NavigationDestinationLabelBehavior.onlyShowSelected,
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
          const _Heading('Configuración', 'Tu perfil de KoLine'),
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
                AccentButton(label: 'Editar perfil', onPressed: _abrirPerfil),
                const SizedBox(height: 16),
                const Text(
                  'Los datos se conservan durante esta sesión.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54, fontSize: 12),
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
      if (widget.rol == RolUsuario.cliente) {
        return CuentaCliente(
          key: ValueKey(widget.uid),
          uid: widget.uid,
          nombre: nombre,
          correo: correo,
          editarPerfil: _abrirPerfil,
          cambiarClave: () => go(context, const PasswordPage()),
          abrirServicios: () =>
              go(context, ServiciosPage(uid: widget.uid, rol: widget.rol)),
          abrirTickets: () => setState(() => selected = 2),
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
              subtitle: Text(
                [widget.rol.etiqueta, if (correo != null) correo].join(' · '),
              ),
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
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(
          nombre == null ? 'Bienvenido a KoLine' : 'Hola, $nombre',
          widget.rol.etiqueta,
        ),
        const SizedBox(height: 26),
        if (widget.rol == RolUsuario.admin)
          StreamBuilder<List<ServicioContratado>>(
            stream: _serviciosActivos,
            builder: (context, snapshot) {
              final servicios = snapshot.data;
              final clientes = servicios?.map((s) => s.clienteUid).toSet();
              final estado = snapshot.hasError ? 'Error' : 'Cargando…';
              return _PanelTiles(
                minWidth: 200,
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
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: tickets,
            ),
          ),
        const SizedBox(height: 24),
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Acciones rápidas',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              _PanelTiles(
                minWidth: 240,
                children: [
                  if (widget.rol.puedeReportar)
                    _QuickAction(
                      onPressed: () => go(
                        context,
                        ReportesPage(uid: widget.uid, rol: widget.rol),
                      ),
                      icon: Icons.add,
                      label: 'Nuevo reporte',
                      primary: true,
                    ),
                  _QuickAction(
                    onPressed: () => setState(() => selected = 2),
                    icon: Icons.receipt_long,
                    label: 'Ver tickets',
                  ),
                  if (widget.rol.puedeAtenderInstalaciones)
                    _QuickAction(
                      onPressed: () => go(
                        context,
                        BandejaInstalacionesPage(
                          uid: widget.uid,
                          puedeRegularizar: widget.rol == RolUsuario.admin,
                        ),
                      ),
                      icon: Icons.event_note_outlined,
                      label: 'Solicitudes de instalación',
                    ),
                  _QuickAction(
                    onPressed: () => go(
                      context,
                      ServiciosPage(uid: widget.uid, rol: widget.rol),
                    ),
                    icon: Icons.wifi,
                    label: widget.rol == RolUsuario.cliente
                        ? 'Paquetes e instalaciones'
                        : 'Paquetes de internet',
                  ),
                  if (widget.rol == RolUsuario.admin)
                    _QuickAction(
                      onPressed: () => go(context, const AsignarServicioPage()),
                      icon: Icons.person_add_alt_1,
                      label: 'Asignar paquete a cliente',
                    ),
                  _QuickAction(
                    onPressed: () => setState(() => selected = 1),
                    icon: Icons.people_outline,
                    label: widget.rol == RolUsuario.admin
                        ? 'Administración'
                        : 'Ver mi cuenta',
                  ),
                  _QuickAction(
                    onPressed: _abrirPerfil,
                    icon: Icons.person_outline,
                    label: 'Mi perfil',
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

class _PanelTiles extends StatelessWidget {
  const _PanelTiles({required this.minWidth, required this.children});

  final double minWidth;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const gap = 12.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = ((width + gap) / (minWidth + gap)).floor().clamp(1, 3);
        final tileWidth = ((width - gap * (columns - 1)) / columns)
            .floorToDouble();
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children)
              SizedBox(width: tileWidth, child: child),
          ],
        );
      },
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.primary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    const padding = EdgeInsets.symmetric(horizontal: 14, vertical: 12);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    final child = Row(
      children: [
        ExcludeSemantics(
          child: Icon(icon, size: 21, color: primary ? navy : cyan),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(label)),
        const Icon(Icons.chevron_right, size: 18),
      ],
    );
    if (primary) {
      return FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: cyan,
          foregroundColor: navy,
          minimumSize: const Size(0, 56),
          padding: padding,
          shape: shape,
        ),
        child: child,
      );
    }

    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: field,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 56),
        padding: padding,
        side: const BorderSide(color: Colors.white24),
        shape: shape,
      ),
      child: child,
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
          style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 5),
        Text(subtitle, style: const TextStyle(color: Colors.white60)),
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
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}

class _Metric extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _Metric({required this.icon, required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    final typography = Theme.of(context).textTheme;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: cyan.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Icon(icon, color: cyan, size: 24),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: typography.titleSmall?.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: typography.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
