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

1. Registra cuentas de prueba. Entra con cada una y confirma que tenga un
   nombre guardado en **Mi perfil**.
   Con una cuenta autorizada en Firebase Console, asigna `rol: admin` y
   `rol: tecnico` a las cuentas de personal. Conserva `cliente` en la cuenta
   del titular. El alta también está disponible desde el panel administrativo.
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
| `instalaciones/{id}` | `usuarioUid`, `paqueteId`, `paqueteNombre`, `domicilio`, `telefono`, `estado` y `creadaEn`. |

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

Para probar instalaciones, solicita una desde la cuenta cliente con datos de
prueba y verifica que otra cuenta cliente no pueda consultarla. Una solicitud
de instalación y la activación del servicio son operaciones separadas. El
administrador activa el servicio desde el panel una vez confirmada la instalación.

## Alta de usuarios desde Administración

El panel **Administración → Usuarios → Nuevo usuario** permite crear clientes
y empleados. La función `crearUsuario` verifica el rol del administrador
en Firestore, crea la cuenta en Authentication y guarda el perfil en
`usuarios/{uid}`. La app solicita un correo para definir la contraseña.
Si falla el envío, se puede reintentar desde el formulario sin repetir el alta.

Para el despliegue necesitas Firebase CLI, Node.js 22 y un proyecto en el
plan Blaze. Desde la raíz del repositorio:

```powershell
npm --prefix functions ci
firebase deploy --only "functions:crearUsuario,firestore:rules" --project kolinetelecom
```

En Firebase Authentication debe estar habilitado el acceso por correo y
contraseña. Inicia sesión con una cuenta que ya tenga `rol: admin` en su
perfil. Crea un cliente y un empleado con correos de prueba, define las
contraseñas mediante los enlaces y confirma que cada cuenta ve su rol.
Verifica que el cliente nuevo aparezca en **Asignar paquete a cliente**.

La función conserva el UID reservado cuando se reintenta un alta y rechaza
cuentas con correo previo ajenas a esa alta. Los registros de alta quedan
en `altas_usuarios`, accesible desde el backend o la consola de Firebase.

## Colaboración

Consulta [la guía de colaboración](CONTRIBUTING.md). Cada integrante desarrolla y prueba su función en una rama y abre un pull request hacia `main`. Las tareas están en el [checklist del proyecto final](docs/CHECKLIST_PROYECTO_FINAL.md).

La procedencia de la beta y el apoyo de IA se registran en [AI_LOG.md](AI_LOG.md). El equipo debe revisar con el docente su reutilización y redactar su documentación final conforme a la rúbrica.

Evita subir contraseñas, tokens, archivos `.env`, datos reales de clientes o archivos generados de compilación. Conserva el `.gitignore` del proyecto Flutter.

## Autor

**Alberto Anyelo Hernández Martínez**  
[anyelohm117](https://github.com/anyelohm117)

Proyecto académico de Ingeniería en Tecnologías de la Información, Universidad Politécnica Metropolitana de Hidalgo.

