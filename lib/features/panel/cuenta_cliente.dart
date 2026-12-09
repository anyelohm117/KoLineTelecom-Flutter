import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/firebase/koline_firebase.dart';
import '../../core/theme/app_colors.dart';
import '../../models/ticket.dart';
import '../../providers/ticket_provider.dart';
import '../servicios/servicios_contratados_repository.dart';
import '../servicios/servicios_repository.dart';

class CuentaCliente extends StatefulWidget {
  const CuentaCliente({
    super.key,
    required this.uid,
    required this.nombre,
    required this.correo,
    required this.editarPerfil,
    required this.cambiarClave,
    required this.abrirServicios,
    required this.abrirTickets,
  });

  final String uid;
  final String? nombre;
  final String? correo;
  final VoidCallback editarPerfil;
  final VoidCallback cambiarClave;
  final VoidCallback abrirServicios;
  final VoidCallback abrirTickets;

  @override
  State<CuentaCliente> createState() => _CuentaClienteState();
}

class _CuentaClienteState extends State<CuentaCliente> {
  late final _servicios = ServiciosContratadosRepository(
    KoLineFirebase.firestore,
  ).observarDelCliente(widget.uid);
  late final _instalaciones = ServiciosRepository(
    KoLineFirebase.firestore,
    widget.uid,
  ).observarInstalaciones();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    final tickets = context.watch<TicketProvider>();
    final nombre = widget.nombre?.trim();
    final correo = widget.correo?.trim();
    final pendientes = tickets.tickets
        .where((ticket) => ticket.estado != EstadoTicket.resuelto)
        .length;

    final servicios = _SeccionCuenta(
      titulo: 'Mis servicios',
      icono: Icons.wifi,
      accion: TextButton(
        onPressed: widget.abrirServicios,
        child: const Text('Ver paquetes e instalaciones'),
      ),
      contenido: StreamBuilder<List<ServicioContratado>>(
        stream: _servicios,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Text('No se pudieron cargar tus servicios.');
          }
          final datos = snapshot.data;
          if (datos == null) return const LinearProgressIndicator();
          if (datos.isEmpty) {
            return const Text('Aún no tienes servicios contratados.');
          }
          return Column(
            children: [
              for (final servicio in datos.take(3))
                _FilaCuenta(
                  titulo: servicio.paqueteNombre,
                  detalle: servicio.domicilio,
                  estado: servicio.activo ? 'Activo' : 'Inactivo',
                  destacado: servicio.activo,
                ),
            ],
          );
        },
      ),
    );

    final instalaciones = _SeccionCuenta(
      titulo: 'Mis instalaciones',
      icono: Icons.event_note_outlined,
      contenido: StreamBuilder<List<Instalacion>>(
        stream: _instalaciones,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Text('No se pudieron cargar tus instalaciones.');
          }
          final datos = snapshot.data;
          if (datos == null) return const LinearProgressIndicator();
          if (datos.isEmpty) return const Text('Aún no tienes solicitudes.');
          return Column(
            children: [
              for (final instalacion in datos.take(3))
                _FilaCuenta(
                  titulo: instalacion.paquete,
                  detalle: _cita(context, instalacion) ?? instalacion.domicilio,
                  estado: instalacion.etiquetaEstado,
                  destacado: instalacion.estado == EstadoInstalacion.programada,
                ),
            ],
          );
        },
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Mi cuenta', style: tema.headlineMedium),
        const SizedBox(height: 20),
        _SeccionCuenta(
          titulo: 'Mi perfil',
          icono: Icons.person_outline,
          contenido: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                nombre == null || nombre.isEmpty ? 'Nombre pendiente' : nombre,
                style: tema.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                correo == null || correo.isEmpty ? 'Correo pendiente' : correo,
                style: tema.bodyMedium?.copyWith(color: Colors.white70),
              ),
            ],
          ),
          accion: Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: widget.editarPerfil,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Editar perfil'),
              ),
              OutlinedButton.icon(
                onPressed: widget.cambiarClave,
                icon: const Icon(Icons.lock_outline),
                label: const Text('Cambiar contraseña'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 700) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  servicios,
                  const SizedBox(height: 16),
                  instalaciones,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: servicios),
                const SizedBox(width: 16),
                Expanded(child: instalaciones),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        _SeccionCuenta(
          titulo: 'Soporte',
          icono: Icons.support_agent_outlined,
          contenido: Text(
            tickets.cargando
                ? 'Consultando tus tickets…'
                : tickets.error != null
                ? 'No se pudo consultar el estado de tus tickets.'
                : pendientes == 0
                ? 'No tienes tickets pendientes.'
                : pendientes == 1
                ? 'Tienes 1 ticket pendiente.'
                : 'Tienes $pendientes tickets pendientes.',
          ),
          accion: TextButton(
            onPressed: widget.abrirTickets,
            child: const Text('Ver mis tickets'),
          ),
        ),
      ],
    );
  }

  String? _cita(BuildContext context, Instalacion instalacion) {
    final fecha = instalacion.programadaPara?.toLocal();
    if (fecha == null || instalacion.estado != EstadoInstalacion.programada) {
      return null;
    }
    final dia = MaterialLocalizations.of(context).formatShortDate(fecha);
    final hora = TimeOfDay.fromDateTime(fecha).format(context);
    return '$dia · $hora';
  }
}

class _SeccionCuenta extends StatelessWidget {
  const _SeccionCuenta({
    required this.titulo,
    required this.icono,
    required this.contenido,
    this.accion,
  });

  final String titulo;
  final IconData icono;
  final Widget contenido;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      color: panel,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Colors.white24),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: cyan.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Icon(icono, color: cyan, size: 21),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    titulo,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            contenido,
            if (accion case final boton?) ...[
              const SizedBox(height: 12),
              boton,
            ],
          ],
        ),
      ),
    );
  }
}

class _FilaCuenta extends StatelessWidget {
  const _FilaCuenta({
    required this.titulo,
    required this.detalle,
    required this.estado,
    required this.destacado,
  });

  final String titulo;
  final String detalle;
  final String estado;
  final bool destacado;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(titulo),
      subtitle: Text(
        '$estado · $detalle',
        style: TextStyle(color: destacado ? cyan : Colors.white70),
      ),
    );
  }
}
