import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/firebase/koline_firebase.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/backdrop.dart';
import '../../models/rol_usuario.dart';
import '../../models/ticket.dart';
import '../../providers/ticket_provider.dart';
import '../servicios/servicios_contratados_repository.dart';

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

  late final _id = KoLineFirebase.firestore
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
    final guardando = context.watch<TicketProvider>().cargando;
    final servicio = widget.servicio;
    final contextoServicio = _SeccionReporte(
      titulo: 'Servicio seleccionado',
      icono: Icons.wifi,
      hijos: [
        _DatoServicio(etiqueta: 'Cliente', valor: servicio.clienteNombre),
        const Divider(height: 24, color: Colors.white12),
        _DatoServicio(etiqueta: 'Paquete', valor: servicio.paqueteNombre),
        const SizedBox(height: 12),
        _DatoServicio(etiqueta: 'Domicilio', valor: servicio.domicilio),
      ],
    );
    final formulario = _SeccionReporte(
      titulo: 'Detalles del reporte',
      icono: Icons.edit_note,
      hijos: [
        TextFormField(
          controller: _asuntoController,
          maxLength: 150,
          enabled: !guardando,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Asunto'),
          validator: _campoObligatorio,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _descripcionController,
          maxLength: 2000,
          enabled: !guardando,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          minLines: 3,
          maxLines: 6,
          decoration: const InputDecoration(
            labelText: 'Descripción',
            alignLabelWithHint: true,
          ),
          validator: _campoObligatorio,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<CategoriaTicket>(
          initialValue: _categoria,
          isExpanded: true,
          dropdownColor: field,
          decoration: const InputDecoration(labelText: 'Categoría'),
          items: const [
            DropdownMenuItem(
              value: CategoriaTicket.sinServicio,
              child: Text('Sin servicio'),
            ),
            DropdownMenuItem(
              value: CategoriaTicket.lentitud,
              child: Text('Lentitud'),
            ),
            DropdownMenuItem(value: CategoriaTicket.otro, child: Text('Otro')),
          ],
          onChanged: guardando
              ? null
              : (valor) {
                  if (valor != null) setState(() => _categoria = valor);
                },
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: guardando ? null : _guardar,
          style: FilledButton.styleFrom(
            backgroundColor: cyan,
            foregroundColor: navy,
            minimumSize: const Size(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: guardando
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_outlined),
          label: Text(guardando ? 'Guardando…' : 'Guardar reporte'),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: panel,
        title: const Text('Nuevo reporte'),
        shape: const Border(bottom: BorderSide(color: Colors.white12)),
      ),
      body: Backdrop(
        child: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final amplio = constraints.maxWidth >= 840;
              return ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.all(amplio ? 28 : 16),
                children: [
                  Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1050),
                      child: Form(
                        key: _formKey,
                        child: amplio
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(flex: 2, child: contextoServicio),
                                  const SizedBox(width: 18),
                                  Expanded(flex: 3, child: formulario),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  contextoServicio,
                                  const SizedBox(height: 16),
                                  formulario,
                                ],
                              ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  String? _campoObligatorio(String? valor) {
    return (valor ?? '').trim().isEmpty ? 'Completa este campo' : null;
  }
}

class _SeccionReporte extends StatelessWidget {
  const _SeccionReporte({
    required this.titulo,
    required this.icono,
    required this.hijos,
  });

  final String titulo;
  final IconData icono;
  final List<Widget> hijos;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: panel,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Colors.white24),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: cyan.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icono, size: 20, color: cyan),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    titulo,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...hijos,
          ],
        ),
      ),
    );
  }
}

class _DatoServicio extends StatelessWidget {
  const _DatoServicio({required this.etiqueta, required this.valor});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final estilo = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etiqueta,
          style: estilo.labelMedium?.copyWith(color: Colors.white70),
        ),
        const SizedBox(height: 3),
        Text(valor, style: estilo.titleSmall),
      ],
    );
  }
}
