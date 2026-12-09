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
   Registra primero una invitación para ese correo. Crea la cuenta y confirma
   que aparece en **Authentication → Usuarios**.
2. Verifica el correo y confirma que el panel se abre al aceptar la invitación.
   Recarga la app y verifica que la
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

1. Registra cuentas de prueba. Entra con cada una y confirma que tenga un
   nombre guardado en **Mi perfil**.
   Con una cuenta autorizada en Firebase Console, asigna `rol: admin` y
   `rol: tecnico` a las cuentas de personal. Conserva `cliente` en la cuenta
   del titular. Invita las cuentas nuevas desde el panel administrativo.
2. Con un paquete activo, entra como administrador y abre **Asignar paquete a
   cliente**. Selecciona a un cliente, el paquete y el técnico, escribe el
   domicilio y activa el servicio.
3. Como técnico asignado, elige al cliente y su servicio en **Nuevo reporte**.
   Registra la falla y abre su detalle. Confirma que aparecen el folio, el
   paquete y el rol de quien lo registró.
4. Entra como cliente y comprueba que su ticket aparece en **Tickets**.
   Comprueba que otra cuenta cliente no puede abrirlo y que un técnico ajeno
   al servicio no puede levantar un reporte para ese cliente.
5. Confirma que el documento se guardó bajo `usuarios/{uid}/tickets` y que
   `clienteUid` y `creadoPorUid` identifican cuentas distintas.

Los tickets anteriores se conservan para su consulta. La selección por servicio
usa los tickets vinculados al servicio a partir de este flujo.

## Estructura de Cloud Firestore

| Ruta | Campos |
| --- | --- |
| `roles/{rol}` | `nombre`. Los IDs admitidos son `admin`, `cliente`, `tecnico`, `empleado`. |
| `usuarios/{uid}` | `nombre`, `correo` de Authentication, `correoContacto`, `rol`, `creadoEn` y `actualizadoEn`. |
| `servicios/{id}` | `clienteUid`, `clienteNombre`, `paqueteId`, `paqueteNombre`, `domicilio`, `estado`, `tecnicosAsignados` y `activadoEn`. |
| `usuarios/{uid}/tickets/{id}` | `folio`, `cliente`, `clienteUid`, `servicioId`, `paqueteId`, `paqueteNombre`, `creadoPorUid`, `creadoPorRol`, `asunto`, `descripcion`, `categoria`, `estado` y `fechaCreacion`. |
| `paquetes_internet/{id}` | `nombre`, `descripcion`, `bajadaMbps`, `subidaMbps`, `precioMensualCentavos`, `costoInstalacionCentavos` y `activo`. |
| `instalaciones/{id}` | Solicitud con `usuarioUid`, `paqueteId`, `paqueteNombre`, `domicilio`, `telefono`, `estado` y `creadaEn`. La atención añade `gestionadaPorUid`, `actualizadaEn` y `programadaPara` cuando hay cita. |

Los nuevos perfiles reciben `cliente`. Una cuenta con permisos de
administración en Firebase puede cambiar el rol de un perfil desde la consola.
Los clientes consultan sus propios tickets e instalaciones. El administrador
puede activar servicios y levantar reportes. El técnico puede levantar reportes
en servicios asignados y consultar los que registró. El empleado no puede
levantar reportes.

Para cargar un paquete desde Firebase Console, usa un ID con letras, números,
guiones o guiones bajos, velocidades enteras expresadas en Mbps, importes
enteros en centavos de MXN y `activo` de tipo booleano. Actívalo cuando el
precio, las velocidades y el costo estén confirmados.

Para probar instalaciones, solicita una desde la cuenta cliente. Desde una
cuenta con rol `admin` o `empleado`, abre **Solicitudes de instalación** en
el panel. Programa una cita, reprograma si cambia la fecha y luego completa
o cancela la solicitud. El cliente puede ver el estado y la cita en
**Paquetes e instalaciones → Mis instalaciones**. **Completar y activar**
registra el servicio y cierra la solicitud en una sola transacción. El cliente
ve el paquete en **Mis servicios**. En el dashboard de administración,
**Servicios activos** cuenta los contratos activos y **Clientes activos**
cuenta sus titulares únicos. Abre un cliente en **Administración → Usuarios**
para consultar sus servicios.

Para una solicitud antigua ya completada, un administrador puede usar
**Vincular o activar servicio**. Si hay un único servicio activo sin vínculo
para el mismo cliente, paquete y domicilio, se vincula. Si no hay uno, se crea.
Si hay varias coincidencias, se detiene la operación para revisión.

## Prueba con Firestore en Firebase Spark

1. Publica las reglas de `firestore.rules` en `kolinetelecom`. Conserva los
   permisos de otras colecciones que hayas configurado directamente en Firebase.
2. Revisa en Firebase Console que tus cuentas del administrador y del cliente
   existan en Authentication y que su UID coincida con el documento de
   `usuarios/{uid}`. El perfil incluye el nombre, correo y rol.
3. Desde la rama `feature/tickets-firestore`, ejecuta `flutter pub get` y
   `flutter run -d edge`. La app usa el proyecto `kolinetelecom`.
4. Como administrador, abre **Administración → Paquetes**. Completa el nombre,
   la descripción, ambas velocidades, la mensualidad y el costo de instalación.
   Captura los importes confirmados en pesos. El formulario los guarda como
   enteros en centavos. Marca **Disponible en el catálogo** para publicarlo.
5. Abre **Administración → Usuarios** y verifica los perfiles. Luego asigna
   el paquete al cliente desde **Asignar paquete a cliente**.
6. Inicia sesión como cliente y abre **Paquetes e instalaciones**. Confirma
   que el catálogo muestre el paquete activo y **Mis servicios** muestre
   la asignación. Entra como técnico asignado para revisar el servicio en
   **Nuevo reporte**. Una cuenta de empleado puede consultar su perfil y
   el catálogo activo.

Los registros de roles pueden verificarse en Firestore. Las cuentas ficticias
preparadas en Firebase Console con un perfil existente entran con su correo y
contraseña. Para las invitaciones de cuentas nuevas se usa un correo que la
persona pueda verificar.

## Invitaciones desde Administración en Spark

1. Publica `firestore.rules` en el proyecto `kolinetelecom`. Conserva las
   reglas de otras colecciones que hayas añadido en Firebase Console.
2. Con el acceso por correo y contraseña habilitado, entra con una cuenta que
   ya tenga `rol: admin` en su perfil. Abre **Administración → Usuarios →
   Nuevo usuario**, escribe el nombre y correo, elige **Cliente** o **Empleado**
   y guarda. La invitación aparecerá como **Pendiente**.
3. Indícale a la persona que abra la app y seleccione **Regístrate aquí**.
   Debe usar el correo invitado, elegir su contraseña y confirmar el correo
   de verificación enviado por Firebase Authentication.
4. Tras confirmarlo, pulsa **Ya verifiqué mi correo**. La invitación debe
   mostrar **Aceptada**, y el usuario debe ver el rol asignado en su panel.

Las invitaciones se guardan bajo `invitaciones_usuarios/{correo}` y se canjean
una vez. Firestore valida el correo verificado y crea el perfil al aceptar
la invitación en la misma transacción. Los perfiles que ya existen conservan
su rol y acceso. Guardar una invitación registra la autorización; el correo
de verificación se envía cuando la persona se registra. El flujo usa
Authentication y Firestore, disponibles en Spark.

## Colaboración

Consulta [la guía de colaboración](CONTRIBUTING.md). Cada integrante desarrolla y prueba su función en una rama y abre un pull request hacia `main`. Las tareas están en el [checklist del proyecto final](docs/CHECKLIST_PROYECTO_FINAL.md).

La procedencia de la beta y el apoyo de IA se registran en [AI_LOG.md](AI_LOG.md). El equipo debe revisar con el docente su reutilización y redactar su documentación final conforme a la rúbrica.

Evita subir contraseñas, tokens, archivos `.env`, datos reales de clientes o archivos generados de compilación. Conserva el `.gitignore` del proyecto Flutter.

## Autor

**Alberto Anyelo Hernández Martínez**  
[anyelohm117](https://github.com/anyelohm117)

Proyecto académico de Ingeniería en Tecnologías de la Información, Universidad Politécnica Metropolitana de Hidalgo.

