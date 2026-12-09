import 'package:flutter_test/flutter_test.dart';
import 'package:koline_telecom/models/ticket.dart';
import 'package:koline_telecom/providers/ticket_provider.dart';
import 'package:koline_telecom/repositories/ticket_repository_local.dart';

void main() {
  final original = Ticket(
    id: 'uno',
    folio: 'TK-uno',
    cliente: 'Cliente de prueba',
    asunto: 'Sin conexión',
    descripcion: 'Antes',
    categoria: CategoriaTicket.sinServicio,
    estado: EstadoTicket.enProceso,
    fechaCreacion: DateTime.utc(2026, 12, 1),
    clienteUid: 'cliente',
    servicioId: 'servicio',
    paqueteId: 'basico',
    paqueteNombre: 'Básico',
    creadoPorUid: 'tecnico',
    creadoPorRol: 'tecnico',
  );

  test('Editar cambia el contenido y conserva los datos del ticket', () async {
    final repo = TicketRepositoryLocal(iniciales: [original]);
    final provider = TicketProvider(repository: repo);
    addTearDown(provider.dispose);
    await provider.cargar();

    expect(
        await provider.editar(
          original.id,
          asunto: '  Intermitencia  ',
          descripcion: '  Después  ',
          categoria: CategoriaTicket.otro,
        ),
        isTrue);

    final ticket = provider.tickets.single;
    expect(ticket.asunto, 'Intermitencia');
    expect(ticket.descripcion, 'Después');
    expect(ticket.categoria, CategoriaTicket.otro);
    expect(ticket.folio, original.folio);
    expect(ticket.clienteUid, original.clienteUid);
    expect(ticket.servicioId, original.servicioId);
    expect(ticket.paqueteId, original.paqueteId);
    expect(ticket.creadoPorUid, original.creadoPorUid);
    expect(ticket.fechaCreacion, original.fechaCreacion);
    expect(ticket.estado, original.estado);
    expect((await repo.obtenerTodos()).single.asunto, ticket.asunto);
  });

  test('Valida los campos y conserva la lista si la edición falla', () async {
    final repo = TicketRepositoryLocal(iniciales: [original]);
    final provider = TicketProvider(repository: repo);
    addTearDown(provider.dispose);
    await provider.cargar();

    expect(
        await provider.editar(
          original.id,
          asunto: ' ',
          descripcion: 'Descripción',
          categoria: CategoriaTicket.otro,
        ),
        isFalse);
    expect(provider.error, contains('asunto'));
    expect(provider.tickets.single, original);

    expect(await provider.eliminar(original.id), isTrue);
    expect(await provider.eliminar(original.id), isTrue);
    expect(provider.error, isNull);
    expect(provider.tickets, isEmpty);
    expect(await repo.obtenerTodos(), isEmpty);
  });
}
