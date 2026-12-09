import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/firebase/koline_firebase.dart';
import 'core/theme/app_theme.dart';
import 'features/acceso/acceso_invitado.dart';
import 'features/acceso/login_page.dart';
import 'features/panel/home_page.dart';
import 'features/perfil/data/perfil_repository_firestore.dart';
import 'features/perfil/data/perfil_repository_local.dart';
import 'features/perfil/perfil_controller.dart';
import 'models/rol_usuario.dart';
import 'providers/ticket_provider.dart';
import 'repositories/ticket_repository_firestore.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await KoLineFirebase.inicializar();
  runApp(const KoLineApp());
}

class KoLineApp extends StatefulWidget {
  const KoLineApp({super.key});

  @override
  State<KoLineApp> createState() => _KoLineAppState();
}

class _KoLineAppState extends State<KoLineApp> {
  final _sesion = KoLineFirebase.auth.userChanges();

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
            if (usuario != null)
              ChangeNotifierProvider<TicketProvider>(
                create: (_) => TicketProvider(
                  repository: TicketRepositoryFirestore(
                    firestore: KoLineFirebase.firestore,
                    uid: usuario.uid,
                  ),
                )..cargar(),
              ),
            ChangeNotifierProvider<PerfilController>(
              create: (_) => PerfilController(
                repository: usuario == null
                    ? PerfilRepositoryLocal()
                    : PerfilRepositoryFirestore(
                        firestore: KoLineFirebase.firestore,
                        usuario: usuario,
                      ),
              )..cargar(),
            ),
          ],
          child: MaterialApp(
            title: KoLineFirebase.esDemo ? 'KoLine Telecom · Demo local' : 'KoLine Telecom',
            debugShowCheckedModeBanner: false,
            theme: appTheme,
            builder: KoLineFirebase.esDemo
                ? (context, child) => Banner(
                    message: 'DEMO LOCAL',
                    location: BannerLocation.topEnd,
                    child: child!,
                  )
                : null,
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
                ? const LoginPage()
                : AccesoInvitado(
                    usuario: usuario,
                    panel: PanelAutenticado(user: usuario),
                  ),
          ),
        );
      },
    );
  }
}

class PanelAutenticado extends StatefulWidget {
  const PanelAutenticado({super.key, required this.user});

  final User user;

  @override
  State<PanelAutenticado> createState() => _PanelAutenticadoState();
}

class _PanelAutenticadoState extends State<PanelAutenticado> {
  late final _perfil = KoLineFirebase.firestore
      .collection('usuarios')
      .doc(widget.user.uid)
      .snapshots();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _perfil,
      builder: (context, snapshot) {
        final rol = switch (snapshot.data?.data()?['rol']) {
          'admin' => RolUsuario.admin,
          'tecnico' => RolUsuario.tecnico,
          'empleado' => RolUsuario.empleado,
          _ => RolUsuario.cliente,
        };
        return HomePage(
          uid: widget.user.uid,
          rol: rol,
          nombreCuenta: widget.user.displayName,
          correoCuenta: widget.user.email,
          onCerrarSesion: KoLineFirebase.auth.signOut,
        );
      },
    );
  }
}
