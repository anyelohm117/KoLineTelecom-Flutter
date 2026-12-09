import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koline_telecom/core/theme/app_theme.dart';
import 'package:koline_telecom/features/panel/home_page.dart';
import 'package:koline_telecom/features/perfil/data/perfil_repository_local.dart';
import 'package:koline_telecom/features/perfil/perfil_controller.dart';
import 'package:koline_telecom/models/rol_usuario.dart';
import 'package:koline_telecom/providers/ticket_provider.dart';
import 'package:koline_telecom/repositories/ticket_repository_local.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('El menú adapta el ancho y conserva la sección seleccionada', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 680);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) =>
                PerfilController(repository: PerfilRepositoryLocal()),
          ),
          ChangeNotifierProvider(
            create: (_) => TicketProvider(repository: TicketRepositoryLocal()),
          ),
        ],
        child: MaterialApp(
          theme: appTheme,
          home: const HomePage(
            uid: 'empleado-test',
            rol: RolUsuario.empleado,
            nombreCuenta: 'Empleado de prueba',
          ),
        ),
      ),
    );

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Hola, Empleado de prueba'), findsOneWidget);

    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    expect(find.text('Editar perfil'), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(1100, 720);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.widgetWithText(ListTile, 'Configuración'), findsOneWidget);
    expect(find.text('Editar perfil'), findsOneWidget);

    await tester.tap(find.widgetWithText(ListTile, 'Resumen'));
    await tester.pumpAndSettle();
    expect(find.text('Hola, Empleado de prueba'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
