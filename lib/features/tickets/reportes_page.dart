import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
    _servicios = ServiciosContratadosRepository(FirebaseFirestore.instance)
        .observar(widget.uid, widget.rol);
  }

  void _abrirServicio(ServicioContratado servicio) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider(
          create: (_) => TicketProvider(
            repository: TicketRepositoryFirestore(
              firestore: FirebaseFirestore.instance,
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

  void _elegirServicio(List<ServicioContratado> servicios) {
    if (servicios.length == 1) {
      _abrirServicio(servicios.single);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      builder: (hoja) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Selecciona el servicio')),
            for (final servicio in servicios)
              ListTile(
                title: Text(servicio.paqueteNombre),
                subtitle: Text(
                  '${servicio.domicilio}${servicio.activo ? '' : ' · Inactivo'}',
                ),
                onTap: () {
                  Navigator.of(hoja).pop();
                  _abrirServicio(servicio);
                },
              ),
          ],
        ),
      ),
    );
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
                    child: ListTile(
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
            const TicketsScreen(embedded: true),
          ],
        ),
      ),
    );
  }
}
