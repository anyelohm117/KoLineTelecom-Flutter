import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../features/consulta_tickets/tickets_screen.dart';
import '../models/ticket.dart';
import '../providers/ticket_provider.dart';
import '../repositories/ticket_repository_local.dart';

/// Repositorio simulado exclusivo para las pruebas del Paso 05 de Vielka
List<Ticket> _ticketsSimulados() => [
      Ticket(
        id: '1',
        folio: 'TK-V01',
        cliente: 'Ana López',
        asunto: 'Sin servicio de Internet',
        descripcion:
            'El cliente reporta intermitencia total de conexión desde la mañana.',
        categoria: CategoriaTicket.values.first,
        estado: EstadoTicket.abierto,
        fechaCreacion: DateTime.now().subtract(const Duration(hours: 2)),
      ),
      Ticket(
        id: '2',
        folio: 'TK-V02',
        cliente: 'Roberto Gómez',
        asunto: 'Lentitud en la red',
        descripcion: 'Navegación lenta al consumir contenido multimedia.',
        categoria: CategoriaTicket.values.length > 1
            ? CategoriaTicket.values[1]
            : CategoriaTicket.values.first,
        estado: EstadoTicket.enProceso,
        fechaCreacion: DateTime.now().subtract(const Duration(hours: 5)),
      ),
      Ticket(
        id: '3',
        folio: 'TK-V03',
        cliente: 'Carlos Ruiz',
        asunto: 'Cambio de contraseña Wi-Fi',
        descripcion: 'Solicitud atendida y configurada exitosamente.',
        categoria: CategoriaTicket.values.last,
        estado: EstadoTicket.resuelto,
        fechaCreacion: DateTime.now().subtract(const Duration(days: 1)),
      ),
    ];

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final repositorioMock = TicketRepositoryLocal(iniciales: _ticketsSimulados());
  final ticketProvider = TicketProvider(repository: repositorioMock);
  ticketProvider.cargar();

  runApp(
    ChangeNotifierProvider.value(
      value: ticketProvider,
      child: const MaterialApp(
        title: 'Prueba Local - Vielka',
        debugShowCheckedModeBanner: false,
        home: TicketsScreen(),
      ),
    ),
  );
}
