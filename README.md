# KoLineTelecom — Flutter

Proyecto académico en desarrollo para adaptar las interfaces de **KoLineTelecom** a Flutter. Su propósito es facilitar la consulta y el seguimiento de solicitudes de soporte técnico en una empresa de telecomunicaciones.

La propuesta parte del [proyecto original en PHP](https://github.com/anyelohm117/KoLineTelecom) y busca construir una interfaz que pueda evolucionar hacia una aplicación para web y dispositivos móviles.

## Estado del proyecto

KoLine está configurado para Android y web con el proyecto Firebase
`kolinetelecom`. El registro, el inicio y el cierre de sesión utilizan Firebase
Authentication. Al abrir la aplicación sin sesión o al cerrar sesión, se muestra
el formulario de acceso. La personalización está disponible desde **Mi perfil**
en el panel.

El perfil editable y los tickets viven en memoria y se reinician al cambiar de
sesión o reiniciar la aplicación. La persistencia en Firestore, los roles con
permisos reales, la recuperación y el cambio de contraseña siguen pendientes.

## Ejecución local

Usa el SDK que admite el archivo de dependencias bloqueado (Flutter 3.44 o
superior y Dart 3.13 o superior). Desde la raíz del repositorio:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d edge
```

Para probar en Android, usa `flutter devices` y ejecuta
`flutter run -d <id-del-dispositivo>` con el identificador que muestra Flutter.
Para generar e instalar un APK de prueba, ejecuta
`flutter build apk --debug` y luego `flutter install -d <id-del-dispositivo>`.

## Prueba de Firebase Authentication

En Firebase Console, confirma que Correo electrónico/contraseña está habilitado
en el proyecto `kolinetelecom`. Usa una cuenta de prueba.

1. En la pantalla de acceso, elige **Regístrate aquí**.
   Crea una cuenta y confirma que aparece en **Authentication → Usuarios**.
2. Confirma que el registro abre el panel. Recarga la app y verifica que la
   sesión se restaura.
3. En el menú de la cuenta, elige **Mi perfil** para editar tus datos. Luego
   elige **Cerrar sesión** y confirma que se abre el formulario de acceso.
4. Comprueba que una contraseña incorrecta se rechaza
   y que la contraseña correcta abre el panel.
5. Repite el recorrido con otra cuenta y confirma que su lista local
   comienza vacía.

Las pruebas de widgets verifican la validación de formularios sin contactar a
Firebase. Registra por separado los resultados de la prueba manual en Edge y
Android.

## Colaboración

Consulta [la guía de colaboración](CONTRIBUTING.md). Cada integrante desarrolla y prueba su función en una rama y abre un pull request hacia `main`. Las tareas están en el [checklist del proyecto final](docs/CHECKLIST_PROYECTO_FINAL.md).

La procedencia de la beta y el apoyo de IA se registran en [AI_LOG.md](AI_LOG.md). El equipo debe revisar con el docente su reutilización y redactar su documentación final conforme a la rúbrica.

Evita subir contraseñas, tokens, archivos `.env`, datos reales de clientes o archivos generados de compilación. Conserva el `.gitignore` del proyecto Flutter.

## Autor

**Alberto Anyelo Hernández Martínez**  
[anyelohm117](https://github.com/anyelohm117)

Proyecto académico de Ingeniería en Tecnologías de la Información, Universidad Politécnica Metropolitana de Hidalgo.

