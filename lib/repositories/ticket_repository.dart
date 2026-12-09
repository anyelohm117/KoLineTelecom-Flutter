import '../models/ticket.dart';

// Contrato para la administración de tickets
abstract class TicketRepository {
  // Obtener todos los tickets registrados
  Future<List<Ticket>> obtenerTodos();

  // Guardar un nuevo ticket
  Future<void> guardar(Ticket ticket);

  // Actualizar el estado de un ticket existente
  Future<void> cambiarEstado(
    String id,
    EstadoTicket nuevoEstado,
  );

  Future<void> editar(
    String id, {
    required String asunto,
    required String descripcion,
    required CategoriaTicket categoria,
  });

  Future<void> eliminar(String id);
}

void validarEdicionTicket(String id, String asunto, String descripcion) {
  validarIdTicket(id);
  if (asunto.trim().isEmpty || asunto.trim().runes.length > 150) {
    throw ArgumentError('El asunto debe tener entre 1 y 150 caracteres.');
  }
  if (descripcion.trim().isEmpty || descripcion.trim().runes.length > 2000) {
    throw ArgumentError('La descripción debe tener entre 1 y 2000 caracteres.');
  }
}

void validarIdTicket(String id) {
  if (id.trim().isEmpty || id.contains('/')) {
    throw ArgumentError('El identificador del ticket es inválido.');
  }
}
