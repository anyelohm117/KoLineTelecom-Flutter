import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/ticket.dart';
import '../../models/rol_usuario.dart';
import '../servicios/servicios_contratados_repository.dart';
import '../../providers/ticket_provider.dart';

class TicketFormPage extends StatefulWidget {
  const TicketFormPage({
    super.key,
    required this.servicio,
    required this.uid,
    required this.rol,
  });

  final ServicioContratado servicio;
  final String uid;
  final RolUsuario rol;

  @override
  State<TicketFormPage> createState() => _TicketFormPageState();
}

class _TicketFormPageState extends State<TicketFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final _id = FirebaseFirestore.instance
      .collection('usuarios')
      .doc(widget.servicio.clienteUid)
      .collection('tickets')
      .doc()
      .id;
  final _asuntoController = TextEditingController();
  final _descripcionController = TextEditingController();

  CategoriaTicket _categoria = CategoriaTicket.sinServicio;

  @override
  void dispose() {
    _asuntoController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final provider = context.read<TicketProvider>();

    if (provider.cargando || !_formKey.currentState!.validate()) {
      return;
    }

    final ticket = Ticket(
      id: _id,
      folio: 'TK-$_id',
      cliente: widget.servicio.clienteNombre,
      clienteUid: widget.servicio.clienteUid,
      servicioId: widget.servicio.id,
      paqueteId: widget.servicio.paqueteId,
      paqueteNombre: widget.servicio.paqueteNombre,
      creadoPorUid: widget.uid,
      creadoPorRol: widget.rol.name,
      asunto: _asuntoController.text.trim(),
      descripcion: _descripcionController.text.trim(),
      categoria: _categoria,
      fechaCreacion: DateTime.now(),
    );

    final guardado = await provider.registrar(ticket);

    if (!mounted) return;

    if (guardado) {
      Navigator.pop(context, ticket.folio);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.error ?? 'No se pudo guardar el ticket.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final estadoTickets = context.watch<TicketProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo reporte')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cliente · ${widget.servicio.clienteNombre}'),
              Text('Paquete · ${widget.servicio.paqueteNombre}'),
              Text('Domicilio · ${widget.servicio.domicilio}'),
              const SizedBox(height: 16),
              TextFormField(
                controller: _asuntoController,
                maxLength: 150,
                enabled: !estadoTickets.cargando,
                decoration: const InputDecoration(labelText: 'Asunto'),
                validator: (valor) => valor == null || valor.trim().isEmpty
                    ? 'Completa este campo'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descripcionController,
                maxLength: 2000,
                enabled: !estadoTickets.cargando,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Descripción'),
                validator: (valor) => valor == null || valor.trim().isEmpty
                    ? 'Completa este campo'
                    : null,
              ),
              const SizedBox(height: 16),
              const Text('Categoría'),
              DropdownButton<CategoriaTicket>(
                value: _categoria,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(
                    value: CategoriaTicket.sinServicio,
                    child: Text('Sin servicio'),
                  ),
                  DropdownMenuItem(
                    value: CategoriaTicket.lentitud,
                    child: Text('Lentitud'),
                  ),
                  DropdownMenuItem(
                    value: CategoriaTicket.otro,
                    child: Text('Otro'),
                  ),
                ],
                onChanged: estadoTickets.cargando
                    ? null
                    : (valor) {
                        if (valor != null) {
                          setState(() => _categoria = valor);
                        }
                      },
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: estadoTickets.cargando ? null : _guardar,
                  child: Text(
                    estadoTickets.cargando ? 'Guardando...' : 'Guardar reporte',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
