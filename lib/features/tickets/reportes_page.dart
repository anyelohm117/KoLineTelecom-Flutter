import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/firebase/koline_firebase.dart';
import '../../core/theme/app_colors.dart';
import '../../models/rol_usuario.dart';
import '../../providers/ticket_provider.dart';
import '../../repositories/ticket_repository_firestore.dart';
import '../consulta_tickets/tickets_screen.dart';
import '../servicios/servicios_contratados_repository.dart';
import 'ticket_form_page.dart';

class ReportesPage extends StatefulWidget {
  const ReportesPage({
    super.key,
    required this.uid,
    required this.rol,
    this.embedded = false,
  });

  final String uid;
  final RolUsuario rol;
  final bool embedded;

  @override
  State<ReportesPage> createState() => _ReportesPageState();
}

class _ReportesPageState extends State<ReportesPage> {
  late Stream<List<ServicioContratado>> _servicios;
  String _busqueda = '';

  @override
  void initState() {
    super.initState();
    _cargarServicios();
  }

  @override
  void didUpdateWidget(covariant ReportesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rol != widget.rol || oldWidget.uid != widget.uid) {
      _cargarServicios();
    }
  }

  void _cargarServicios() {
    _servicios = ServiciosContratadosRepository(KoLineFirebase.firestore)
        .observar(widget.uid, widget.rol);
  }

  void _abrirServicio(ServicioContratado servicio) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider(
          create: (_) => TicketProvider(
            repository: TicketRepositoryFirestore(
              firestore: KoLineFirebase.firestore,
              uid: servicio.clienteUid,
              servicioId: servicio.id,
              creadoPorUid: widget.rol == RolUsuario.tecnico
                  ? widget.uid
                  : null,
            ),
          )..cargar(),
          child: _ReportesServicio(
            servicio: servicio,
            uid: widget.uid,
            rol: widget.rol,
          ),
        ),
      ),
    );
  }

  Future<void> _elegirServicio(List<ServicioContratado> servicios) async {
    if (servicios.length == 1) {
      _abrirServicio(servicios.single);
      return;
    }

    final servicio = await showDialog<ServicioContratado>(
      context: context,
      builder: (_) => _SelectorServicio(servicios: servicios),
    );
    if (mounted && servicio != null) _abrirServicio(servicio);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.rol.puedeReportar) {
      return const Text('Tu cuenta no tiene permiso para generar reportes.');
    }
    final contenido = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Selecciona al cliente',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: const InputDecoration(
            labelText: 'Buscar por cliente o ID de servicio',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (valor) =>
              setState(() => _busqueda = valor.trim().toLowerCase()),
        ),
        const SizedBox(height: 12),
        StreamBuilder<List<ServicioContratado>>(
          stream: _servicios,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text(
                'No pudimos consultar los servicios de tu cuenta.',
              );
            }
            final servicios = snapshot.data;
            if (servicios == null) return const LinearProgressIndicator();
            if (servicios.isEmpty) {
              return const Text(
                'Aún no tienes servicios disponibles para reportar.',
              );
            }
            final grupos = <String, List<ServicioContratado>>{};
            for (final servicio in servicios) {
              (grupos[servicio.clienteUid] ??= []).add(servicio);
            }
            final clientes = grupos.values.where((serviciosCliente) {
              return serviciosCliente.first.clienteNombre
                      .toLowerCase()
                      .contains(_busqueda) ||
                  serviciosCliente.any(
                    (servicio) => servicio.id.toLowerCase().contains(_busqueda),
                  );
            }).toList();
            if (clientes.isEmpty)
              return const Text('No se encontraron clientes.');
            return Column(
              children: [
                for (final serviciosCliente in clientes)
                  Card(
                    color: panel,
                    child: ListTile(
                      leading: const Icon(Icons.person_outline, color: cyan),
                      title: Text(serviciosCliente.first.clienteNombre),
                      subtitle: Text(
                        'Servicios activos: ${serviciosCliente.where((s) => s.activo).length}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _elegirServicio(serviciosCliente),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
    if (widget.embedded) return contenido;
    return Scaffold(
      appBar: AppBar(title: const Text('Reportes de clientes')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: contenido,
      ),
    );
  }
}

class _SelectorServicio extends StatelessWidget {
  const _SelectorServicio({required this.servicios});

  final List<ServicioContratado> servicios;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Dialog(
      backgroundColor: panel,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      constraints: const BoxConstraints(maxWidth: 560, maxHeight: 600),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Colors.white24),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Selecciona el servicio', style: texto.titleLarge),
                      const SizedBox(height: 4),
                      Text(
                        servicios.first.clienteNombre,
                        style: texto.bodyMedium?.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Cerrar selector',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: servicios.length,
                separatorBuilder: (context, index) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final servicio = servicios[index];
                  final colorEstado = servicio.activo ? cyan : Colors.white70;
                  return Card(
                    margin: EdgeInsets.zero,
                    elevation: 0,
                    color: field,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: Colors.white24),
                    ),
                    child: ListTile(
                      leading: Icon(Icons.wifi, color: colorEstado),
                      title: Text(servicio.paqueteNombre),
                      subtitle: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(servicio.domicilio),
                          Text(
                            servicio.activo ? 'Activo' : 'Inactivo',
                            style: TextStyle(color: colorEstado),
                          ),
                          Text('ID: ${servicio.id}', style: texto.bodySmall),
                        ],
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).pop(servicio),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportesServicio extends StatelessWidget {
  const _ReportesServicio({
    required this.servicio,
    required this.uid,
    required this.rol,
  });

  final ServicioContratado servicio;
  final String uid;
  final RolUsuario rol;

  Future<void> _nuevo(BuildContext context) async {
    final provider = context.read<TicketProvider>();
    final folio = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: TicketFormPage(servicio: servicio, uid: uid, rol: rol),
        ),
      ),
    );
    if (folio != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Reporte registrado · $folio')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(servicio.clienteNombre)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              servicio.paqueteNombre,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(servicio.domicilio),
            Text('Servicio ${servicio.id}'),
            const SizedBox(height: 12),
            if (servicio.activo)
              FilledButton.icon(
                onPressed: context.watch<TicketProvider>().cargando
                    ? null
                    : () => _nuevo(context),
                icon: const Icon(Icons.add),
                label: const Text('Nuevo reporte'),
              )
            else
              const Text(
                'El servicio está inactivo. Puedes consultar su historial.',
              ),
            const SizedBox(height: 24),
            TicketsScreen(
              embedded: true,
              puedeModificar: rol == RolUsuario.admin,
            ),
          ],
        ),
      ),
    );
  }
}
