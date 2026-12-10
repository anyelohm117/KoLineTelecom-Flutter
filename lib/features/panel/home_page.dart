import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/firebase/koline_firebase.dart';
import '../../core/navigation/app_navigation.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/accent_button.dart';
import '../../core/widgets/backdrop.dart';
import '../../models/rol_usuario.dart';
import '../../models/ticket.dart';
import '../../providers/ticket_provider.dart';
import '../../repositories/ticket_repository_firestore.dart';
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

  late final _conteoTicketsAdmin =
      TicketRepositoryFirestore.observarConteoClientes(
        KoLineFirebase.firestore,
      );

  late final _invitacionesPendientes = KoLineFirebase.firestore
      .collection('invitaciones_usuarios')
      .where('estado', isEqualTo: 'pendiente')
      .snapshots()
      .map((resultado) => resultado.size);
  late final _instalacionesPorProgramar = KoLineFirebase.firestore
      .collection('instalaciones')
      .where('estado', isEqualTo: 'solicitada')
      .snapshots()
      .map((resultado) => resultado.size);

  static const _indiceClientes = 4;
  static const _anchoMenuLateral = 820.0;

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
    final ordenMenu = [0, 2, if (esAdmin) _indiceClientes, 1, 3];
    final esMovil = MediaQuery.sizeOf(context).width < _anchoMenuLateral;
    final mostrarEtiquetas = MediaQuery.textScalerOf(context).scale(11) <= 15;
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        shape: const Border(bottom: BorderSide(color: Colors.white12)),
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: cyan.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.hub_outlined, size: 19, color: cyan),
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: 'KoLine '),
                    TextSpan(text: 'Telecom', style: TextStyle(color: cyan)),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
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
              if (!esMovil)
                SizedBox(
                  width: 216,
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
                        for (final i in ordenMenu)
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
                              title: Text(
                                destinos[i].$2,
                                style: TextStyle(
                                  fontWeight: selected == i
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                ),
                              ),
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
                              esMovil ? 16 : 32,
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
      bottomNavigationBar: esMovil
          ? NavigationBarTheme(
              data: NavigationBarThemeData(
                labelTextStyle: WidgetStateProperty.resolveWith(
                  (states) => tema.textTheme.labelSmall?.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color:
                        states.contains(WidgetState.selected) ? cyan : appMuted,
                  ),
                ),
                iconTheme: WidgetStateProperty.resolveWith(
                  (states) => IconThemeData(
                    size: 22,
                    color:
                        states.contains(WidgetState.selected) ? cyan : appMuted,
                  ),
                ),
              ),
              child: NavigationBar(
                height: 68,
                backgroundColor: panel,
                indicatorColor: cyan.withValues(alpha: .14),
                labelBehavior: mostrarEtiquetas
                    ? NavigationDestinationLabelBehavior.alwaysShow
                    : NavigationDestinationLabelBehavior.onlyShowSelected,
                selectedIndex: ordenMenu.indexOf(selected),
                onDestinationSelected: (index) =>
                    setState(() => selected = ordenMenu[index]),
                destinations: [
                  for (final i in ordenMenu)
                    NavigationDestination(
                      icon: Icon(destinos[i].$1),
                      tooltip: destinos[i].$2,
                      label: switch (i) {
                        1 when esAdmin => 'Gestión',
                        3 => 'Ajustes',
                        _ => destinos[i].$2,
                      },
                    ),
                ],
              ),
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
        return _administracion();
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

    if (widget.rol == RolUsuario.admin) {
      return StreamBuilder<Map<EstadoTicket, int>>(
        stream: _conteoTicketsAdmin,
        builder: (context, conteo) => _resumen(estadoTickets, nombre, conteo),
      );
    }
    return _resumen(estadoTickets, nombre, null);
  }

  Widget _resumen(
    TicketProvider estadoTickets,
    String? nombre,
    AsyncSnapshot<Map<EstadoTicket, int>>? conteoAdmin,
  ) {
    final listaTickets = estadoTickets.tickets;
    final conteo = conteoAdmin?.data;
    int contar(EstadoTicket estado) {
      if (conteoAdmin != null) {
        return conteo == null ? 0 : (conteo[estado] ?? 0);
      }
      return listaTickets.where((ticket) => ticket.estado == estado).length;
    }

    final abiertos = contar(EstadoTicket.abierto);
    final enProceso = contar(EstadoTicket.enProceso);
    final resueltos = contar(EstadoTicket.resuelto);
    final total = conteoAdmin != null
        ? abiertos + enProceso + resueltos
        : listaTickets.length;

    String valorMetrica(int cantidad) {
      if (conteoAdmin != null) {
        if (conteoAdmin.hasError) return 'Error';
        if (!conteoAdmin.hasData) return 'Cargando…';
      } else {
        if (estadoTickets.cargando) return 'Cargando…';
        if (estadoTickets.error != null) return 'Error';
      }
      return cantidad.toString();
    }

    final tickets = _Metric(
      icon: Icons.support_agent,
      title: 'Tickets registrados',
      value: valorMetrica(total),
    );
    final desgloseTickets = _MetricGroup(
      children: [
        _Metric(
          icon: Icons.mark_email_unread_outlined,
          title: 'Abiertos',
          value: valorMetrica(abiertos),
        ),
        _Metric(
          icon: Icons.autorenew_outlined,
          title: 'En proceso',
          value: valorMetrica(enProceso),
        ),
        _Metric(
          icon: Icons.check_circle_outline,
          title: 'Resueltos',
          value: valorMetrica(resueltos),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ResumenHeader(
          titulo: nombre == null ? 'Bienvenido a KoLine' : 'Hola, $nombre',
          rol: widget.rol.etiqueta,
        ),
        const SizedBox(height: 16),
        if (widget.rol == RolUsuario.admin) ...[
          StreamBuilder<List<ServicioContratado>>(
            stream: _serviciosActivos,
            builder: (context, snapshot) {
              final servicios = snapshot.data;
              final clientes = servicios?.map((s) => s.clienteUid).toSet();
              final estado = snapshot.hasError ? 'Error' : 'Cargando…';
              return _MetricGroup(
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
          ),
          const SizedBox(height: 12),
          desgloseTickets,
        ] else ...[
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: tickets,
            ),
          ),
          const SizedBox(height: 12),
          desgloseTickets,
        ],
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
              if (widget.rol.puedeReportar) ...[
                _QuickAction(
                  onPressed: () => go(
                    context,
                    ReportesPage(uid: widget.uid, rol: widget.rol),
                  ),
                  icon: Icons.add,
                  label: 'Nuevo reporte',
                  primary: true,
                ),
                const SizedBox(height: 10),
              ],
              _PanelTiles(
                minWidth: 234,
                maxColumns: 2,
                children: [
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

  Widget _administracion() {
    final tema = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Heading(
          'Administración',
          'Gestiona las cuentas, el catálogo y las instalaciones.',
        ),
        const SizedBox(height: 24),
        Text('Pendientes', style: tema.titleLarge),
        const SizedBox(height: 12),
        _PanelTiles(
          minWidth: 250,
          maxColumns: 2,
          children: [
            _IndicadorAdmin(
              icono: Icons.mark_email_unread_outlined,
              titulo: 'Invitaciones por aceptar',
              contador: _invitacionesPendientes,
            ),
            _IndicadorAdmin(
              icono: Icons.pending_actions_outlined,
              titulo: 'Instalaciones por programar',
              contador: _instalacionesPorProgramar,
            ),
          ],
        ),
        const SizedBox(height: 28),
        Text('Gestión', style: tema.titleLarge),
        const SizedBox(height: 12),
        _PanelTiles(
          minWidth: 265,
          children: [
            _AccesoAdmin(
              icono: Icons.manage_accounts_outlined,
              titulo: 'Usuarios e invitaciones',
              detalle: 'Consulta las cuentas y registra nuevas invitaciones.',
              onTap: () => go(context, const UsuariosAdminPage()),
            ),
            _AccesoAdmin(
              icono: Icons.wifi,
              titulo: 'Paquetes de internet',
              detalle: 'Administra precios, velocidades y disponibilidad.',
              onTap: () => go(context, const PaquetesAdminPage()),
            ),
            _AccesoAdmin(
              icono: Icons.event_note_outlined,
              titulo: 'Solicitudes de instalación',
              detalle: 'Programa visitas y activa los servicios instalados.',
              onTap: () => go(
                context,
                BandejaInstalacionesPage(
                  uid: widget.uid,
                  puedeRegularizar: true,
                ),
              ),
            ),
            _AccesoAdmin(
              icono: Icons.groups_outlined,
              titulo: 'Clientes',
              detalle: 'Abre las fichas y consulta sus servicios contratados.',
              onTap: () => setState(() => selected = _indiceClientes),
            ),
            _AccesoAdmin(
              icono: Icons.add_link,
              titulo: 'Asignar paquete',
              detalle: 'Da de alta un servicio para un cliente registrado.',
              onTap: () => go(context, const AsignarServicioPage()),
            ),
            _AccesoAdmin(
              icono: Icons.receipt_long_outlined,
              titulo: 'Tickets',
              detalle: 'Consulta reportes y revisa el estado de atención.',
              onTap: () => setState(() => selected = 2),
            ),
          ],
        ),
      ],
    );
  }
}

class _IndicadorAdmin extends StatelessWidget {
  const _IndicadorAdmin({
    required this.icono,
    required this.titulo,
    required this.contador,
  });

  final IconData icono;
  final String titulo;
  final Stream<int> contador;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: contador,
      builder: (context, snapshot) => _Metric(
        icon: icono,
        title: titulo,
        value: snapshot.hasError
            ? 'No disponible'
            : snapshot.data?.toString() ?? 'Cargando…',
      ),
    );
  }
}

class _AccesoAdmin extends StatelessWidget {
  const _AccesoAdmin({
    required this.icono,
    required this.titulo,
    required this.detalle,
    required this.onTap,
  });

  final IconData icono;
  final String titulo;
  final String detalle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Colors.white24),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: cyan.withValues(alpha: .12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(9),
                  child: Icon(icono, color: cyan, size: 22),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: tema.titleMedium),
                    const SizedBox(height: 5),
                    Text(
                      detalle,
                      style: tema.bodySmall?.copyWith(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, color: cyan, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResumenHeader extends StatelessWidget {
  const _ResumenHeader({required this.titulo, required this.rol});

  final String titulo;
  final String rol;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF10384D), panel],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: appOutline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(rol, style: texto.labelLarge?.copyWith(color: cyan)),
            const SizedBox(height: 5),
            Text(titulo, style: texto.headlineMedium),
          ],
        ),
      ),
    );
  }
}

class _PanelTiles extends StatelessWidget {
  const _PanelTiles({
    required this.minWidth,
    required this.children,
    this.maxColumns = 3,
  });

  final double minWidth;
  final int maxColumns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const gap = 12.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = ((width + gap) / (minWidth + gap)).floor().clamp(
              1,
              maxColumns,
            );
        final tileWidth =
            ((width - gap * (columns - 1)) / columns).floorToDouble();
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
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 5),
        Text(subtitle, style: const TextStyle(color: appMuted)),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;

  const _Card({required this.child, this.padding = 18});

  final double padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: appOutline),
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}

class _MetricGroup extends StatelessWidget {
  const _MetricGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const gap = 10.0;
    final minTileWidth = MediaQuery.textScalerOf(context).scale(98);
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontal =
            constraints.maxWidth >= minTileWidth * children.length + gap * 2;
        if (!horizontal) {
          return Column(
            spacing: gap,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          );
        }
        return IntrinsicHeight(
          child: Row(
            spacing: gap,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final child in children) Expanded(child: child)],
          ),
        );
      },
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
      padding: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: cyan, size: 21),
          const SizedBox(height: 6),
          Text(
            value,
            style: value == 'Cargando…' || value == 'Error'
                ? typography.labelLarge
                : typography.headlineSmall,
          ),
          const SizedBox(height: 3),
          Text(title, style: typography.labelMedium?.copyWith(color: appMuted)),
        ],
      ),
    );
  }
}
