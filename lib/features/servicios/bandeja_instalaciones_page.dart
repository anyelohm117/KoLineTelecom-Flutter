import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/firebase/koline_firebase.dart';
import 'servicios_repository.dart';

class BandejaInstalacionesPage extends StatefulWidget {
  const BandejaInstalacionesPage({
    super.key,
    required this.uid,
    required this.puedeRegularizar,
  });

  final String uid;
  final bool puedeRegularizar;

  @override
  State<BandejaInstalacionesPage> createState() =>
      _BandejaInstalacionesPageState();
}

class _BandejaInstalacionesPageState extends State<BandejaInstalacionesPage> {
  late final _repo = ServiciosRepository(KoLineFirebase.firestore, widget.uid);
  late final _solicitudes = _repo.observarBandeja();
  EstadoInstalacion? _filtro;
  String? _atendiendo;

  String _fecha(DateTime fecha) {
    final local = fecha.toLocal();
    return '${MaterialLocalizations.of(context).formatShortDate(local)} '
        '${TimeOfDay.fromDateTime(local).format(context)}';
  }

  void _avisar(String mensaje) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  Future<void> _programar(Instalacion solicitud) async {
    final ahora = DateTime.now();
    final anterior = solicitud.programadaPara?.toLocal();
    final inicial = anterior != null && anterior.isAfter(ahora)
        ? anterior
        : ahora;
    final dia = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: DateUtils.dateOnly(ahora),
      lastDate: DateTime(9999, 12, 31),
      helpText: 'Fecha de instalación',
    );
    if (!mounted || dia == null) return;

    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(inicial),
      helpText: 'Hora de instalación',
    );
    if (!mounted || hora == null) return;

    final fecha = DateTime(
      dia.year,
      dia.month,
      dia.day,
      hora.hour,
      hora.minute,
    );
    if (!fecha.isAfter(DateTime.now())) {
      _avisar('Selecciona una fecha y hora futuras.');
      return;
    }
    await _actualizar(solicitud, EstadoInstalacion.programada, fecha: fecha);
  }

  Future<void> _cancelar(Instalacion solicitud) async {
    final confirma = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: const Text('Cancelar instalación'),
        content: const Text(
          'La solicitud aparecerá como cancelada para el cliente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogo).pop(false),
            child: const Text('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogo).pop(true),
            child: const Text('Cancelar solicitud'),
          ),
        ],
      ),
    );
    if (mounted && confirma == true) {
      await _actualizar(solicitud, EstadoInstalacion.cancelada);
    }
  }

  Future<void> _actualizar(
    Instalacion solicitud,
    EstadoInstalacion estado, {
    DateTime? fecha,
  }) async {
    if (_atendiendo != null) return;
    setState(() => _atendiendo = solicitud.id);
    try {
      if (solicitud.estado == EstadoInstalacion.completada) {
        await _repo.regularizar(solicitud);
      } else {
        await _repo.atender(solicitud, estado, programadaPara: fecha);
      }
      if (mounted) {
        _avisar(
          estado == EstadoInstalacion.completada
              ? 'Instalación completada y servicio activo.'
              : 'Instalación actualizada · ${estado.etiqueta}',
        );
      }
    } on StateError catch (error) {
      if (mounted) _avisar(error.message);
    } on FirebaseException catch (error) {
      if (mounted) {
        _avisar(
          error.code == 'permission-denied'
              ? 'No se pudo aplicar el cambio. Revisa tu acceso y el estado de la solicitud.'
              : 'No se pudo actualizar la instalación. Intenta de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => _atendiendo = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Solicitudes de instalación')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                ChoiceChip(
                  label: const Text('Todas'),
                  selected: _filtro == null,
                  onSelected: (_) => setState(() => _filtro = null),
                ),
                for (final estado in EstadoInstalacion.values)
                  ChoiceChip(
                    label: Text(estado.etiqueta),
                    selected: _filtro == estado,
                    onSelected: (_) => setState(() => _filtro = estado),
                  ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Instalacion>>(
              stream: _solicitudes,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('No se pudieron consultar las instalaciones.'),
                  );
                }
                final solicitudes = snapshot.data;
                if (solicitudes == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                final visibles = solicitudes
                    .where(
                      (solicitud) =>
                          _filtro == null || solicitud.estado == _filtro,
                    )
                    .toList();
                if (visibles.isEmpty) {
                  return const Center(
                    child: Text('No hay solicitudes en esta vista.'),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  itemCount: visibles.length,
                  itemBuilder: (context, indice) => _tarjeta(visibles[indice]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _tarjeta(Instalacion solicitud) {
    final habilitada = _atendiendo == null;
    final programable = solicitud.estado?.puedeProgramarse == true;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              solicitud.paquete,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(solicitud.etiquetaEstado),
            const SizedBox(height: 8),
            Text(solicitud.domicilio),
            SelectableText(solicitud.telefono),
            if (solicitud.creadaEn case final fecha?)
              Text('Solicitada el ${_fecha(fecha)}'),
            if (solicitud.programadaPara case final fecha?)
              Text('Cita registrada · ${_fecha(fecha)}'),
            if (programable) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  FilledButton(
                    onPressed: habilitada ? () => _programar(solicitud) : null,
                    child: Text(
                      solicitud.estado == EstadoInstalacion.programada
                          ? 'Reprogramar'
                          : 'Programar',
                    ),
                  ),
                  if (solicitud.estado == EstadoInstalacion.programada)
                    OutlinedButton(
                      onPressed: habilitada
                          ? () => _actualizar(
                              solicitud,
                              EstadoInstalacion.completada,
                            )
                          : null,
                      child: const Text('Completar y activar'),
                    ),
                  TextButton(
                    onPressed: habilitada ? () => _cancelar(solicitud) : null,
                    child: const Text('Cancelar solicitud'),
                  ),
                ],
              ),
            ],
            if (solicitud.estado == EstadoInstalacion.completada)
              if (solicitud.servicioId != null)
                const Text('Servicio vinculado')
              else if (widget.puedeRegularizar)
                OutlinedButton(
                  onPressed: habilitada
                      ? () =>
                            _actualizar(solicitud, EstadoInstalacion.completada)
                      : null,
                  child: const Text('Vincular o activar servicio'),
                ),
            if (_atendiendo == solicitud.id) const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
