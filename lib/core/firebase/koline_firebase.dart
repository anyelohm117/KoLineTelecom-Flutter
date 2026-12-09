import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';

abstract final class KoLineFirebase {
  static const esDemo = bool.fromEnvironment('KOLINE_DEMO');
  static const _proyectoDemo = 'demo-koline';
  static const _host = '127.0.0.1';

  static late final FirebaseAuth auth;
  static late final FirebaseFirestore firestore;

  static Future<void> inicializar() async {
    if (esDemo) {
      if (kReleaseMode) {
        throw StateError('El modo demo solo está disponible en compilaciones de prueba.');
      }
      final app = await Firebase.initializeApp(demoProjectId: _proyectoDemo);
      final authDemo = FirebaseAuth.instanceFor(app: app);
      final firestoreDemo = FirebaseFirestore.instanceFor(app: app);
      await authDemo.useAuthEmulator(_host, 9099);
      firestoreDemo.useFirestoreEmulator(_host, 8080);
      auth = authDemo;
      firestore = firestoreDemo;
      return;
    }

    final app = await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    auth = FirebaseAuth.instanceFor(app: app);
    firestore = FirebaseFirestore.instanceFor(app: app);
  }
}
