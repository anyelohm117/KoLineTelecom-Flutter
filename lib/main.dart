import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'features/panel/home_page.dart';
import 'features/perfil/data/perfil_repository_local.dart';
import 'features/perfil/inicio_page.dart';
import 'features/perfil/perfil_controller.dart';
import 'firebase_options.dart';
import 'providers/ticket_provider.dart';
import 'repositories/ticket_repository_local.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const KoLineApp());
}

class KoLineApp extends StatefulWidget {
  const KoLineApp({super.key});

  @override
  State<KoLineApp> createState() => _KoLineAppState();
}

class _KoLineAppState extends State<KoLineApp> {
  final _sesion = FirebaseAuth.instance.userChanges();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _sesion,
      builder: (context, snapshot) {
        final usuario = snapshot.data;

        // Al cambiar de usuario, se descartan las rutas y los datos en memoria.
        return MultiProvider(
          key: ValueKey<String?>(usuario?.uid),
          providers: [
            ChangeNotifierProvider<TicketProvider>(
              create: (_) => TicketProvider(
                repository: TicketRepositoryLocal(),
              )..cargar(),
            ),
            ChangeNotifierProvider<PerfilController>(
              create: (_) => PerfilController(
                repository: PerfilRepositoryLocal(),
              )..cargar(),
            ),
          ],
          child: MaterialApp(
            title: 'KoLine Telecom',
            debugShowCheckedModeBanner: false,
            theme: appTheme,
            home: snapshot.hasError
                ? const Scaffold(
                    body: Center(
                      child: Text('No se pudo comprobar la sesión.'),
                    ),
                  )
                : snapshot.connectionState == ConnectionState.waiting
                    ? const Scaffold(
                        body: Center(child: CircularProgressIndicator()),
                      )
                    : usuario == null
                        ? const InicioPage()
                        : HomePage(
                            admin: false,
                            nombreCuenta: usuario.displayName,
                            correoCuenta: usuario.email,
                            onCerrarSesion: FirebaseAuth.instance.signOut,
                          ),
          ),
        );
      },
    );
  }
}
