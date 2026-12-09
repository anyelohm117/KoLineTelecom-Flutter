import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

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
    FirebaseFirestore.instance,
  );
  late Future<_Opciones> _opciones = _cargar();
  PerfilOperativo? _cliente;
  PerfilOperativo? _tecnico;
  PaqueteInternet? _paquete;
  bool _guardando = false;

  Future<_Opciones> _cargar() async {
    final clientes = _repositorio.perfiles(RolUsuario.cliente);
    final tecnicos = _repositorio.perfiles(RolUsuario.tecnico);
    final paquetes = ServiciosRepository.observarCatalogo(
      FirebaseFirestore.instance.collection('paquetes_internet'),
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

  Future<void> _guardar() async {
    if (_guardando || !_formulario.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      await _repositorio.activar(
        cliente: _cliente!,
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
    } catch (_) {
      if (!mounted) return;
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo activar el servicio.')),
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
          if (opciones.clientes.isEmpty || opciones.paquetes.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Se necesita un cliente con perfil registrado y un paquete activo.',
              ),
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formulario,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<PerfilOperativo>(
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Cliente'),
                    items: [
                      for (final cliente in opciones.clientes)
                        DropdownMenuItem(
                          value: cliente,
                          child: Text(
                            '${cliente.nombre} · ${cliente.uid}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: _guardando ? null : (valor) => _cliente = valor,
                    validator: (valor) =>
                        valor == null ? 'Selecciona al cliente.' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<PaqueteInternet>(
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Paquete'),
                    items: [
                      for (final paquete in opciones.paquetes)
                        DropdownMenuItem(
                          value: paquete,
                          child: Text(paquete.nombre),
                        ),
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
                    decoration: const InputDecoration(
                      labelText: 'Técnico asignado',
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Sin asignar'),
                      ),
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
                    onPressed: _guardando ? null : _guardar,
                    child: Text(_guardando ? 'Activando…' : 'Activar servicio'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
