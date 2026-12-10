import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/firebase/koline_firebase.dart';
import '../../models/rol_usuario.dart';
import 'servicios_contratados_repository.dart';
import 'servicios_repository.dart';

class AsignarServicioPage extends StatefulWidget {
  const AsignarServicioPage({super.key});

  @override
  State<AsignarServicioPage> createState() => _AsignarServicioPageState();
}

typedef _Opciones = ({
  List<PerfilOperativo> clientes,
  List<PerfilOperativo> tecnicos,
  List<PaqueteInternet> paquetes,
});

class _AsignarServicioPageState extends State<AsignarServicioPage> {
  final _formulario = GlobalKey<FormState>();
  final _domicilio = TextEditingController();
  late final _repositorio = ServiciosContratadosRepository(
    KoLineFirebase.firestore,
  );
  late Future<_Opciones> _opciones = _cargar();
  late Stream<List<ServicioContratado>> _activos = _repositorio
      .observarActivos();
  PerfilOperativo? _cliente;
  PerfilOperativo? _tecnico;
  PaqueteInternet? _paquete;
  bool _guardando = false;

  Future<_Opciones> _cargar() async {
    final clientes = _repositorio.perfiles(RolUsuario.cliente);
    final tecnicos = _repositorio.perfiles(RolUsuario.tecnico);
    final paquetes = ServiciosRepository.observarCatalogo(
      KoLineFirebase.firestore.collection('paquetes_internet'),
    ).first;
    final (listaClientes, listaTecnicos, listaPaquetes) = await (
      clientes,
      tecnicos,
      paquetes,
    ).wait;
    return (
      clientes: listaClientes,
      tecnicos: listaTecnicos,
      paquetes: listaPaquetes,
    );
  }

  @override
  void dispose() {
    _domicilio.dispose();
    super.dispose();
  }

  Future<void> _guardar(PerfilOperativo cliente) async {
    if (_guardando || !_formulario.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      await _repositorio.activar(
        cliente: cliente,
        paquete: _paquete!,
        domicilio: _domicilio.text.trim(),
        tecnico: _tecnico,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Servicio activado y vinculado al cliente.'),
        ),
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is StateError
                ? error.message
                : 'No se pudo activar el servicio.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Asignar paquete a cliente')),
      body: FutureBuilder<_Opciones>(
        future: _opciones,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() => _opciones = _cargar()),
                child: const Text(
                  'No se pudieron cargar los datos. Reintentar',
                ),
              ),
            );
          }
          final opciones = snapshot.data;
          if (opciones == null)
            return const Center(child: CircularProgressIndicator());
          return StreamBuilder<List<ServicioContratado>>(
            stream: _activos,
            builder: (context, servicios) {
              if (servicios.hasError) {
                return Center(
                  child: TextButton(
                    onPressed: () => setState(
                      () => _activos = _repositorio.observarActivos(),
                    ),
                    child: const Text(
                      'No se pudieron consultar los servicios. Reintentar',
                    ),
                  ),
                );
              }
              final activos = servicios.data;
              if (activos == null) {
                return const Center(child: CircularProgressIndicator());
              }
              final conPaquete = activos
                  .map((servicio) => servicio.clienteUid)
                  .toSet();
              final disponibles = opciones.clientes
                  .where((cliente) => !conPaquete.contains(cliente.uid))
                  .toList();
              return _construirFormulario(opciones, disponibles);
            },
          );
        },
      ),
    );
  }

  Widget _construirFormulario(
    _Opciones opciones,
    List<PerfilOperativo> disponibles,
  ) {
    if (disponibles.isEmpty || opciones.paquetes.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Text(
          disponibles.isEmpty
              ? 'No hay clientes disponibles sin un paquete activo.'
              : 'No hay paquetes activos para asignar.',
        ),
      );
    }
    final clienteSeleccionado = disponibles.contains(_cliente)
        ? _cliente
        : null;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formulario,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<PerfilOperativo>(
              key: ValueKey(clienteSeleccionado),
              initialValue: clienteSeleccionado,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Cliente'),
              items: [
                for (final cliente in disponibles)
                  DropdownMenuItem(
                    value: cliente,
                    child: Text(
                      '${cliente.nombre} · ${cliente.uid}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: _guardando
                  ? null
                  : (valor) => setState(() => _cliente = valor),
              validator: (valor) =>
                  valor == null ? 'Selecciona al cliente.' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<PaqueteInternet>(
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Paquete'),
              items: [
                for (final paquete in opciones.paquetes)
                  DropdownMenuItem(value: paquete, child: Text(paquete.nombre)),
              ],
              onChanged: _guardando ? null : (valor) => _paquete = valor,
              validator: (valor) =>
                  valor == null ? 'Selecciona un paquete.' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _domicilio,
              enabled: !_guardando,
              maxLength: 300,
              decoration: const InputDecoration(
                labelText: 'Domicilio del servicio',
              ),
              validator: (valor) => (valor ?? '').trim().length < 5
                  ? 'Escribe el domicilio completo.'
                  : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<PerfilOperativo>(
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Técnico asignado'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Sin asignar')),
                for (final tecnico in opciones.tecnicos)
                  DropdownMenuItem(
                    value: tecnico,
                    child: Text(
                      '${tecnico.nombre} · ${tecnico.uid}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: _guardando ? null : (valor) => _tecnico = valor,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _guardando || clienteSeleccionado == null
                  ? null
                  : () => _guardar(clienteSeleccionado),
              child: Text(_guardando ? 'Activando…' : 'Activar servicio'),
            ),
          ],
        ),
      ),
    );
  }
}
