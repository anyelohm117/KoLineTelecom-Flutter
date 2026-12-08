# KoLineTelecom — Flutter

Proyecto académico en desarrollo para adaptar las interfaces de **KoLineTelecom** a Flutter. Su propósito es facilitar la consulta y el seguimiento de solicitudes de soporte técnico en una empresa de telecomunicaciones.

La propuesta parte del [proyecto original en PHP](https://github.com/anyelohm117/KoLineTelecom) y busca construir una interfaz que pueda evolucionar hacia una aplicación para web y dispositivos móviles.

## Estado del proyecto

KoLine está configurado para Android y web con el proyecto Firebase
`kolinetelecom`. El registro, el inicio y el cierre de sesión utilizan Firebase
Authentication. Al abrir la aplicación sin sesión o al cerrar sesión, se muestra
el formulario de acceso. La personalización está disponible desde **Mi perfil**
en el panel.

Los perfiles y los tickets se guardan en Firestore por UID. El panel muestra el
rol guardado en el perfil. El catálogo de paquetes y las solicitudes de
instalación se abren desde **Paquetes e instalaciones** en el panel.
La gestión interna de instalaciones y la recuperación y cambio de contraseña
siguen pendientes.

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

Las pruebas de widgets verifican la validación de formularios sin contactar a
Firebase. Registra por separado los resultados de la prueba manual en Edge y
Android.

## Prueba de tickets en Cloud Firestore

En el proyecto `kolinetelecom`, habilita la base de datos predeterminada de
Cloud Firestore en modo producción si aún no existe. Publica las reglas de
`firestore.rules` desde Firebase Console o desde la raíz del repositorio con
Firebase CLI:

```powershell
firebase deploy --only firestore:rules --project kolinetelecom
```

Si el proyecto ya tiene reglas para otras colecciones, conserva sus bloques
y añade el bloque de tickets antes de publicar.

1. Inicia sesión con una cuenta de prueba, crea un ticket y comprueba que
   aparece en el listado.
2. Recarga la aplicación y confirma que el ticket se conserva. Cambia su estado
   y recarga de nuevo para comprobar que el cambio también se conserva.
3. Inicia sesión con otra cuenta y confirma que el ticket anterior no aparece.
   En el simulador de reglas, verifica que el segundo UID recibe una denegación
   al intentar leer o actualizar la ruta del ticket de la primera cuenta.
4. Verifica el documento en la pestaña **Datos** de Firestore dentro de
   `usuarios/{uid}/tickets`.

## Estructura de Cloud Firestore

| Ruta | Campos |
| --- | --- |
| `roles/{rol}` | `nombre`. Los IDs admitidos son `admin`, `cliente`, `tecnico`, `empleado`. |
| `usuarios/{uid}` | `nombre`, `correo` de Authentication, `correoContacto`, `rol`, `creadoEn` y `actualizadoEn`. |
| `usuarios/{uid}/tickets/{id}` | `folio`, `cliente`, `asunto`, `descripcion`, `categoria`, `estado` y `fechaCreacion`. |
| `paquetes_internet/{id}` | `nombre`, `descripcion`, `bajadaMbps`, `subidaMbps`, `precioMensualCentavos`, `costoInstalacionCentavos` y `activo`. |
| `instalaciones/{id}` | `usuarioUid`, `paqueteId`, `paqueteNombre`, `domicilio`, `telefono`, `estado` y `creadaEn`. |

Los nuevos perfiles reciben `cliente`. Una cuenta con permisos de
administración en Firebase puede cambiar el rol de un perfil desde la consola.
Los roles guardados se muestran en la app, y las reglas conservan el acceso por
titular para los tickets y las instalaciones.

Para cargar un paquete desde Firebase Console, usa un ID con letras, números,
guiones o guiones bajos, velocidades enteras expresadas en Mbps, importes
enteros en centavos de MXN y `activo` de tipo booleano. Actívalo cuando el
precio, las velocidades y el costo estén confirmados.

Para verificar el flujo, publica las reglas y entra con dos cuentas de prueba.
Comprueba que el perfil persiste al recargar. Con un paquete activo, solicita
una instalación con datos de prueba y confirma que solo la primera cuenta
puede consultarla. Repite la prueba con los tickets.

## Colaboración

Consulta [la guía de colaboración](CONTRIBUTING.md). Cada integrante desarrolla y prueba su función en una rama y abre un pull request hacia `main`. Las tareas están en el [checklist del proyecto final](docs/CHECKLIST_PROYECTO_FINAL.md).

La procedencia de la beta y el apoyo de IA se registran en [AI_LOG.md](AI_LOG.md). El equipo debe revisar con el docente su reutilización y redactar su documentación final conforme a la rúbrica.

Evita subir contraseñas, tokens, archivos `.env`, datos reales de clientes o archivos generados de compilación. Conserva el `.gitignore` del proyecto Flutter.

## Autor

**Alberto Anyelo Hernández Martínez**  
[anyelohm117](https://github.com/anyelohm117)

Proyecto académico de Ingeniería en Tecnologías de la Información, Universidad Politécnica Metropolitana de Hidalgo.

