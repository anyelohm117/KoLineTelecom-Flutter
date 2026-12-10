import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/firebase/koline_firebase.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/backdrop.dart';
import '../../models/rol_usuario.dart';
import '../../models/ticket.dart';
import '../../providers/ticket_provider.dart';
import '../servicios/servicios_contratados_repository.dart';

// Clase auxiliar para representar un asunto sugerido con su categoría asociada
class _AsuntoSugerido {
  const _AsuntoSugerido(this.asunto, this.categoria);

  final String asunto;
  final CategoriaTicket categoria;
}

// Lista de asuntos comunes con sus categorías correspondientes
const List<_AsuntoSugerido> _asuntosComunes = [
  _AsuntoSugerido('Sin conexión a internet', CategoriaTicket.sinServicio),
  _AsuntoSugerido('Internet lento', CategoriaTicket.lentitud),
  _AsuntoSugerido(
    'La conexión se corta con frecuencia',
    CategoriaTicket.intermitencia,
  ),
  _AsuntoSugerido('El dispositivo no conecta al Wi-Fi', CategoriaTicket.wifi),
  _AsuntoSugerido('El módem o router no enciende', CategoriaTicket.equipo),
  _AsuntoSugerido(
    'Posible corte de fibra óptica',
    CategoriaTicket.cableadoFibra,
  ),
];

class TicketFormPage extends StatefulWidget {
  // Modo nuevo reporte
  const TicketFormPage({
    super.key,
    required ServicioContratado this.servicio,
    required String this.uid,
    required RolUsuario this.rol,
  }) : ticket = null;

  // Modo edición de un ticket existente
  const TicketFormPage.editar({
    super.key,
    required Ticket this.ticket,
  })  : servicio = null,
        uid = null,
        rol = null;

  final ServicioContratado? servicio;
  final String? uid;
  final RolUsuario? rol;
  final Ticket? ticket;

  @override
  State<TicketFormPage> createState() => _TicketFormPageState();
}

class _TicketFormPageState extends State<TicketFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final _id = KoLineFirebase.firestore
      .collection('usuarios')
      .doc(widget.servicio!.clienteUid)
      .collection('tickets')
      .doc()
      .id;
  final _asuntoController = TextEditingController();
  final _descripcionController = TextEditingController();

  CategoriaTicket _categoria = CategoriaTicket.sinServicio;

  @override
  void initState() {
    super.initState();
    final existente = widget.ticket;
    if (existente != null) {
      _asuntoController.text = existente.asunto;
      _descripcionController.text = existente.descripcion;
      _categoria = existente.categoria;
    }
  }

  @override
  void dispose() {
    _asuntoController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  void _aplicarSugerencia(_AsuntoSugerido sugerencia) {
    setState(() {
      _asuntoController.text = sugerencia.asunto;
      _asuntoController.selection = TextSelection.fromPosition(
        TextPosition(offset: _asuntoController.text.length),
      );
      _categoria = sugerencia.categoria;
    });
  }

  Future<void> _guardar() async {
    final provider = context.read<TicketProvider>();

    if (provider.cargando || !_formKey.currentState!.validate()) {
      return;
    }

    // Edición de un ticket existente
    final existente = widget.ticket;
    if (existente != null) {
      final editado = await provider.editar(
        existente.id,
        asunto: _asuntoController.text,
        descripcion: _descripcionController.text,
        categoria: _categoria,
      );

      if (!mounted) return;

      if (editado) {
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              provider.error ?? 'No se pudo actualizar el ticket.',
            ),
          ),
        );
      }
      return;
    }

    // Nuevo reporte
    final servicio = widget.servicio!;
    final ticket = Ticket(
      id: _id,
      folio: 'TK-$_id',
      cliente: servicio.clienteNombre,
      clienteUid: servicio.clienteUid,
      servicioId: servicio.id,
      paqueteId: servicio.paqueteId,
      paqueteNombre: servicio.paqueteNombre,
      creadoPorUid: widget.uid,
      creadoPorRol: widget.rol!.name,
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
    final editando = widget.ticket;
    final servicio = widget.servicio;
    final contextoServicio = _SeccionReporte(
      titulo: editando != null ? editando.folio : 'Servicio seleccionado',
      icono: Icons.wifi,
      hijos: [
        _DatoServicio(
          etiqueta: 'Cliente',
          valor: editando?.cliente ?? servicio!.clienteNombre,
        ),
        const Divider(height: 24, color: Colors.white12),
        _DatoServicio(
          etiqueta: 'Paquete',
          valor: editando?.paqueteNombre ??
              servicio?.paqueteNombre ??
              'Sin paquete',
        ),
        if (servicio != null) ...[
          const SizedBox(height: 12),
          _DatoServicio(etiqueta: 'Domicilio', valor: servicio.domicilio),
        ],
      ],
    );
    final formulario = _SeccionReporte(
      titulo: 'Detalles del reporte',
      icono: Icons.edit_note,
      hijos: [
        Text(
          'Problemas frecuentes (opcional)',
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(color: Colors.white70),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _asuntosComunes.map((sugerencia) {
            final seleccionado =
                _asuntoController.text.trim() == sugerencia.asunto;
            return ChoiceChip(
              label: Text(sugerencia.asunto),
              selected: seleccionado,
              selectedColor: cyan.withValues(alpha: .22),
              backgroundColor: field,
              side: BorderSide(
                color: seleccionado ? cyan : Colors.white24,
              ),
              labelStyle: TextStyle(
                color: seleccionado ? cyan : Colors.white,
                fontSize: 13,
              ),
              onSelected: guardando
                  ? null
                  : (_) => _aplicarSugerencia(sugerencia),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _asuntoController,
          maxLength: 150,
          enabled: !guardando,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Asunto',
            hintText: 'Elige una sugerencia o escribe tu propio asunto',
          ),
          onChanged: (_) => setState(() {}),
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
          key: ValueKey(_categoria),
          initialValue: _categoria,
          isExpanded: true,
          dropdownColor: field,
          decoration: const InputDecoration(labelText: 'Categoría'),
          items: CategoriaTicket.values
              .map(
                (cat) => DropdownMenuItem(
                  value: cat,
                  child: Text(cat.etiqueta),
                ),
              )
              .toList(),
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
          label: Text(
            guardando
                ? 'Guardando…'
                : (editando != null ? 'Guardar cambios' : 'Guardar reporte'),
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: panel,
        title: Text(editando != null ? 'Editar reporte' : 'Nuevo reporte'),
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
