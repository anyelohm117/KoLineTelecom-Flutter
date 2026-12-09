import 'package:flutter/material.dart';

import '../../core/firebase/koline_firebase.dart';
import '../../core/widgets/backdrop.dart';
import '../../models/rol_usuario.dart';
import 'servicios_contratados_repository.dart';
import 'servicios_repository.dart';

class ServiciosPage extends StatefulWidget {
  const ServiciosPage({super.key, required this.uid, required this.rol});

  final String uid;
  final RolUsuario rol;

  @override
  State<ServiciosPage> createState() => _ServiciosPageState();
}

class _ServiciosPageState extends State<ServiciosPage> {
  late final _repo = ServiciosRepository(KoLineFirebase.firestore, widget.uid);
  late final _paquetes = _repo.observarPaquetes();
  late final _instalaciones = _repo.observarInstalaciones();
  late final _contratados = ServiciosContratadosRepository(
    KoLineFirebase.firestore,
  ).observarDelCliente(widget.uid);

  String _pesos(int centavos) => '${(centavos / 100).toStringAsFixed(2)} MXN';

  Future<void> _solicitar(PaqueteInternet paquete) async {
    final resultado = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _SolicitudDialog(
        paquete: paquete,
        guardar: (domicilio, telefono) =>
            _repo.solicitar(paquete, domicilio, telefono),
      ),
    );
    if (resultado == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Solicitud de instalación registrada.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final esCliente = widget.rol == RolUsuario.cliente;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          esCliente ? 'Paquetes e instalaciones' : 'Paquetes de internet',
        ),
      ),
      body: Backdrop(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (esCliente) ...[
              Text(
                'Mis servicios',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              StreamBuilder<List<ServicioContratado>>(
                stream: _contratados,
                builder: (context, snapshot) {
                  if (snapshot.hasError)
                    return const Text('No se pudieron cargar tus servicios.');
                  final servicios = snapshot.data;
                  if (servicios == null) return const LinearProgressIndicator();
                  if (servicios.isEmpty)
                    return const Text('Aún no tienes servicios contratados.');
                  return Column(
                    children: [
                      for (final servicio in servicios)
                        Card(
                          child: ListTile(
                            title: Text(servicio.paqueteNombre),
                            subtitle: Text(servicio.domicilio),
                            trailing: Text(
                              servicio.activo ? 'Activo' : 'Inactivo',
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
            ],
            Text(
              'Paquetes de internet',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            StreamBuilder<List<PaqueteInternet>>(
              stream: _paquetes,
              builder: (context, snapshot) {
                if (snapshot.hasError)
                  return const Text('No se pudo cargar el catálogo.');
                final paquetes = snapshot.data;
                if (paquetes == null) return const LinearProgressIndicator();
                if (paquetes.isEmpty)
                  return const Text('Aún no hay paquetes disponibles.');
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final paquete in paquetes)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                paquete.nombre,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(paquete.descripcion),
                              Text(
                                '${paquete.bajadaMbps} Mbps de bajada · ${paquete.subidaMbps} Mbps de subida',
                              ),
                              Text(
                                '${_pesos(paquete.precioMensualCentavos)} al mes',
                              ),
                              Text(
                                'Instalación · ${_pesos(paquete.costoInstalacionCentavos)}',
                              ),
                              if (esCliente) ...[
                                const SizedBox(height: 12),
                                FilledButton(
                                  onPressed: () => _solicitar(paquete),
                                  child: const Text('Solicitar instalación'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            if (esCliente) ...[
              const SizedBox(height: 24),
              Text(
                'Mis instalaciones',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              StreamBuilder<List<Instalacion>>(
                stream: _instalaciones,
                builder: (context, snapshot) {
                  if (snapshot.hasError)
                    return const Text('No se pudieron cargar las solicitudes.');
                  final instalaciones = snapshot.data;
                  if (instalaciones == null)
                    return const LinearProgressIndicator();
                  if (instalaciones.isEmpty)
                    return const Text('Aún no tienes solicitudes.');
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final instalacion in instalaciones)
                        Card(
                          child: ListTile(
                            title: Text(instalacion.paquete),
                            subtitle: Text(
                              instalacion.programadaPara != null &&
                                      instalacion.estado ==
                                          EstadoInstalacion.programada
                                  ? '${instalacion.etiquetaEstado} · '
                                        '${MaterialLocalizations.of(context).formatShortDate(instalacion.programadaPara!)} '
                                        '${TimeOfDay.fromDateTime(instalacion.programadaPara!).format(context)}'
                                  : instalacion.etiquetaEstado,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SolicitudDialog extends StatefulWidget {
  const _SolicitudDialog({required this.paquete, required this.guardar});

  final PaqueteInternet paquete;
  final Future<void> Function(String, String) guardar;

  @override
  State<_SolicitudDialog> createState() => _SolicitudDialogState();
}

class _SolicitudDialogState extends State<_SolicitudDialog> {
  final _formulario = GlobalKey<FormState>();
  final _domicilio = TextEditingController();
  final _telefono = TextEditingController();
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _domicilio.dispose();
    _telefono.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_enviando || !_formulario.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await widget.guardar(_domicilio.text.trim(), _telefono.text.trim());
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _error = 'No se pudo registrar la solicitud. Revisa tu conexión o si el paquete sigue disponible.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Instalación de ${widget.paquete.nombre}'),
      content: SingleChildScrollView(
        child: Form(
          key: _formulario,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _domicilio,
                enabled: !_enviando,
                maxLength: 300,
                decoration: const InputDecoration(
                  labelText: 'Domicilio de instalación',
                ),
                validator: (valor) => (valor ?? '').trim().length < 5
                    ? 'Escribe el domicilio completo.'
                    : null,
              ),
              TextFormField(
                controller: _telefono,
                enabled: !_enviando,
                maxLength: 25,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Teléfono de contacto',
                ),
                validator: (valor) {
                  final telefono = (valor ?? '').trim();
                  final digitos = telefono.replaceAll(RegExp(r'\D'), '');
                  return !RegExp(r'^\+?[0-9 ()-]+$').hasMatch(telefono) ||
                          digitos.length < 10 ||
                          digitos.length > 15
                      ? 'Escribe un teléfono válido.'
                      : null;
                },
              ),
              if (_error != null) Text(_error!),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _enviando ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _enviando ? null : _guardar,
          child: Text(_enviando ? 'Enviando…' : 'Enviar solicitud'),
        ),
      ],
    );
  }
}
