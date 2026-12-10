// Estados disponibles para un ticket
enum EstadoTicket { abierto, enProceso, resuelto }

// Categorías de los tickets de soporte
enum CategoriaTicket {
  sinServicio,
  lentitud,
  intermitencia,
  wifi,
  equipo,
  cableadoFibra,
  otro,
}
// Extensión para obtener etiquetas y métodos
// para la enumeración de categorías
extension CategoriaTicketX on CategoriaTicket {
  String get etiqueta {
    switch (this) {
      case CategoriaTicket.sinServicio:
        return 'Sin servicio';
      case CategoriaTicket.lentitud:
        return 'Lentitud';
      case CategoriaTicket.intermitencia:
        return 'Intermitencia';
      case CategoriaTicket.wifi:
        return 'Wi-Fi';
      case CategoriaTicket.equipo:
        return 'Equipo';
      case CategoriaTicket.cableadoFibra:
        return 'Cableado o fibra';
      case CategoriaTicket.otro:
        return 'Otro';
    }
  }

  static CategoriaTicket desdeNombre(String? valor) {
    if (valor == null) return CategoriaTicket.otro;
    for (final cat in CategoriaTicket.values) {
      if (cat.name == valor) return cat;
    }
    return CategoriaTicket.otro;
  }
}
// Modelo de datos para representar un ticket
class Ticket {
  // Identificación del ticket
  final String id;
  final String folio;

  // Información del cliente y problema
  final String cliente;
  final String asunto;
  final String descripcion;

  final String? clienteUid;
  final String? servicioId;
  final String? paqueteId;
  final String? paqueteNombre;
  final String? creadoPorUid;
  final String? creadoPorRol;

  // Clasificación y estado del ticket
  final CategoriaTicket categoria;
  final EstadoTicket estado;

  // Fecha de registro
  final DateTime fechaCreacion;

  // Constructor del ticket
  const Ticket({
    required this.id,
    required this.folio,
    required this.cliente,
    required this.asunto,
    required this.descripcion,
    required this.categoria,
    required this.fechaCreacion,
    this.estado = EstadoTicket.abierto,
    this.clienteUid,
    this.servicioId,
    this.paqueteId,
    this.paqueteNombre,
    this.creadoPorUid,
    this.creadoPorRol,
  });

  Ticket copyWith({
    String? asunto,
    String? descripcion,
    CategoriaTicket? categoria,
    EstadoTicket? estado,
  }) {
    return Ticket(
      id: id,
      folio: folio,
      cliente: cliente,
      asunto: asunto ?? this.asunto,
      descripcion: descripcion ?? this.descripcion,
      categoria: categoria ?? this.categoria,
      estado: estado ?? this.estado,
      fechaCreacion: fechaCreacion,
      clienteUid: clienteUid,
      servicioId: servicioId,
      paqueteId: paqueteId,
      paqueteNombre: paqueteNombre,
      creadoPorUid: creadoPorUid,
      creadoPorRol: creadoPorRol,
    );
  }
}
