import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koline_telecom/features/acceso/login_page.dart';
import 'package:koline_telecom/features/acceso/register_page.dart';

void main() {
  testWidgets('El registro rechaza campos vacíos', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterPage()));
    final boton = find.text('REGISTRARME');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(find.textContaining('Escribe tu nombre, un correo válido'), findsOneWidget);
  });

  testWidgets('El acceso exige correo y contraseña', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
    final boton = find.text('INICIAR SESIÓN →');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(find.text('Introduce un correo válido'), findsOneWidget);
    expect(find.text('Introduce la contraseña'), findsOneWidget);
  });
}
