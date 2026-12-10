import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/ticket.dart';
import 'ticket_repository.dart';

class TicketRepositoryFirestore implements TicketRepository {
  TicketRepositoryFirestore({
    required FirebaseFirestore firestore,
    required String uid,
    this.creadoPorUid,
    this.servicioId,
  }) : _tickets =
            firestore.collection('usuarios').doc(uid).collection('tickets');

  final String? creadoPorUid;
  final String? servicioId;
  final CollectionReference<Map<String, dynamic>> _tickets;

  static Stream<Map<EstadoTicket, int>> observarConteoClientes(
    FirebaseFirestore firestore,
  ) {
    final clientes = firestore
        .collection('usuarios')
        .where('rol', isEqualTo: 'cliente');
    return Stream<Map<EstadoTicket, int>>.multi((salida) {
      final suscripciones =
          <String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>{};
      final estadosPorCliente = <String, Map<String, int>>{};

      void emitirConteo() {
        if (estadosPorCliente.length != suscripciones.length) return;
        final conteo = {for (final estado in EstadoTicket.values) estado: 0};
        for (final estados in estadosPorCliente.values) {
          for (final estado in EstadoTicket.values) {
            conteo.update(
              estado,
              (total) => total + (estados[estado.name] ?? 0),
            );
          }
        }
        salida.add(conteo);
      }

      final suscripcionClientes = clientes.snapshots().listen((resultado) {
        final ids = resultado.docs.map((cliente) => cliente.id).toSet();
        for (final uid in suscripciones.keys.toList()) {
          if (!ids.contains(uid)) {
            unawaited(suscripciones.remove(uid)!.cancel());
            estadosPorCliente.remove(uid);
          }
        }
        for (final cliente in resultado.docs) {
          final uid = cliente.id;
          suscripciones.putIfAbsent(uid, () {
            return cliente.reference
                .collection('tickets')
                .snapshots()
                .listen(
                  (tickets) {
                    final estados = <String, int>{};
                    for (final ticket in tickets.docs) {
                      final estado = ticket.data()['estado'];
                      if (estado is String) {
                        estados.update(
                          estado,
                          (total) => total + 1,
                          ifAbsent: () => 1,
                        );
                      }
                    }
                    estadosPorCliente[uid] = estados;
                    emitirConteo();
                  },
                  onError: (Object error, StackTrace stackTrace) {
                    estadosPorCliente.remove(uid);
                    salida.addError(error, stackTrace);
                  },
                );
          });
        }
        emitirConteo();
      }, onError: salida.addError);

      salida.onCancel = () async {
        await Future.wait([
          suscripcionClientes.cancel(),
          for (final suscripcion in suscripciones.values) suscripcion.cancel(),
        ]);
      };
    });
  }

  @override
  Future<List<Ticket>> obtenerTodos() async {
    final query = creadoPorUid != null
        ? _tickets.where('creadoPorUid', isEqualTo: creadoPorUid)
        : _tickets;
    final resultado = await query.get();
    final tickets = resultado.docs.where((documento) {
      return servicioId == null || documento.data()['servicioId'] == servicioId;
    }).map((documento) {
      final datos = documento.data();
      return Ticket(
        id: documento.id,
        folio: datos['folio'] as String,
        cliente: datos['cliente'] as String,
        asunto: datos['asunto'] as String,
        descripcion: datos['descripcion'] as String,
        categoria: CategoriaTicketX.desdeNombre(
          datos['categoria'] as String?,
        ),
        estado: EstadoTicket.values.byName(datos['estado'] as String),
        fechaCreacion: (datos['fechaCreacion'] as Timestamp).toDate(),
        clienteUid: datos['clienteUid'] as String?,
        servicioId: datos['servicioId'] as String?,
        paqueteId: datos['paqueteId'] as String?,
        paqueteNombre: datos['paqueteNombre'] as String?,
        creadoPorUid: datos['creadoPorUid'] as String?,
        creadoPorRol: datos['creadoPorRol'] as String?,
      );
    }).toList();
    tickets.sort((a, b) => b.fechaCreacion.compareTo(a.fechaCreacion));
    return tickets;
  }

  @override
  Future<void> guardar(Ticket ticket) async {
    final campos = [
      ticket.id,
      ticket.cliente,
      ticket.asunto,
      ticket.descripcion,
    ];
    if (campos.any((campo) => campo.trim().isEmpty)) {
      throw ArgumentError('Completa los campos obligatorios.');
    }
    if (ticket.id.contains('/') || ticket.folio != 'TK-${ticket.id}') {
      throw ArgumentError(
        'El identificador o el folio del ticket es inválido.',
      );
    }

    await _tickets.doc(ticket.id).set({
      'folio': ticket.folio,
      'cliente': ticket.cliente,
      'asunto': ticket.asunto,
      'descripcion': ticket.descripcion,
      'categoria': ticket.categoria.name,
      'estado': ticket.estado.name,
      'fechaCreacion': FieldValue.serverTimestamp(),
      'clienteUid': ticket.clienteUid,
      'servicioId': ticket.servicioId,
      'paqueteId': ticket.paqueteId,
      'paqueteNombre': ticket.paqueteNombre,
      'creadoPorUid': ticket.creadoPorUid,
      'creadoPorRol': ticket.creadoPorRol,
    });
  }

  @override
  Future<void> cambiarEstado(String id, EstadoTicket nuevoEstado) {
    return _tickets.doc(id).update({'estado': nuevoEstado.name});
  }

  @override
  Future<void> editar(
    String id, {
    required String asunto,
    required String descripcion,
    required CategoriaTicket categoria,
  }) {
    validarEdicionTicket(id, asunto, descripcion);
    return _tickets.doc(id).update({
      'asunto': asunto.trim(),
      'descripcion': descripcion.trim(),
      'categoria': categoria.name,
    });
  }

  @override
  Future<void> eliminar(String id) {
    validarIdTicket(id);
    return _tickets.doc(id).delete();
  }
}
