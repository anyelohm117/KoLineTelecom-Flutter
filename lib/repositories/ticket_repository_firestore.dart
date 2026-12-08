import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/ticket.dart';
import 'ticket_repository.dart';

class TicketRepositoryFirestore implements TicketRepository {
  TicketRepositoryFirestore({
    required FirebaseFirestore firestore,
    required String uid,
  }) : _firestore = firestore,
       _tickets = firestore.collection('usuarios').doc(uid).collection('tickets');

  final FirebaseFirestore _firestore;
  final CollectionReference<Map<String, dynamic>> _tickets;

  @override
  Future<List<Ticket>> obtenerTodos() async {
    final resultado = await _tickets.orderBy('fechaCreacion').get();
    return resultado.docs.map((documento) {
      final datos = documento.data();
      return Ticket(
        id: documento.id,
        folio: datos['folio'] as String,
        cliente: datos['cliente'] as String,
        asunto: datos['asunto'] as String,
        descripcion: datos['descripcion'] as String,
        categoria: CategoriaTicket.values.byName(datos['categoria'] as String),
        estado: EstadoTicket.values.byName(datos['estado'] as String),
        fechaCreacion: (datos['fechaCreacion'] as Timestamp).toDate(),
      );
    }).toList(growable: false);
  }

  @override
  Future<void> guardar(Ticket ticket) async {
    final campos = [ticket.id, ticket.cliente, ticket.asunto, ticket.descripcion];
    if (campos.any((campo) => campo.trim().isEmpty)) {
      throw ArgumentError('Completa los campos obligatorios.');
    }
    if (ticket.id.contains('/') || ticket.folio != 'TK-${ticket.id}') {
      throw ArgumentError('El identificador o el folio del ticket es inválido.');
    }

    final documento = _tickets.doc(ticket.id);
    await _firestore.runTransaction<void>((transaccion) async {
      final existente = await transaccion.get(documento);
      if (existente.exists) {
        throw ArgumentError('Ya existe un ticket con ese identificador o folio.');
      }
      transaccion.set(documento, {
        'folio': ticket.folio,
        'cliente': ticket.cliente,
        'asunto': ticket.asunto,
        'descripcion': ticket.descripcion,
        'categoria': ticket.categoria.name,
        'estado': ticket.estado.name,
        'fechaCreacion': Timestamp.fromDate(ticket.fechaCreacion),
      });
    });
  }

  @override
  Future<void> cambiarEstado(String id, EstadoTicket nuevoEstado) {
    return _tickets.doc(id).update({'estado': nuevoEstado.name});
  }
}
