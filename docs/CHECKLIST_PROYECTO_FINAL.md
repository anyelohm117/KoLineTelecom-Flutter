# Checklist del proyecto final · KoLineTelecom

Base de revisión: `main` en `a34149d`. Entrega en Classroom el 10 de diciembre de 2026 a las 17:00 (hora de México). [Consigna y rúbrica](https://classroom.google.com/c/ODc1ODg5NDUzNjI0/a/OTAxNjI1MTAzMTE0/details).

## Anyelo · Firebase, datos e integración

- [ ] Configurar el proyecto Firebase del equipo para Android y el entorno web de desarrollo. Registrar las apps y habilitar Authentication por correo y contraseña y Firestore.
- [ ] Acordar el esquema de usuarios y tickets, los permisos por UID y las firmas para editar y eliminar. Compartir este contrato con Vielka y Deyla antes de integrar sus pantallas.
- [ ] Implementar el repositorio Firestore y conectarlo a Provider. Cubrir alta, lectura, actualización de datos y estado, y eliminación. Mantener los datos de cada sesión aislados al cambiar de cuenta.
- [ ] Probar que un ticket persiste tras reabrir la app y que una cuenta sin permisos no puede consultar ni modificar tickets ajenos.
- [ ] Integrar los PR, ejecutar `flutter analyze`, compilar el APK final e instalarlo y abrirlo en un dispositivo Android compatible. Registrar el dispositivo, la versión y el resultado.

## Vielka · Consulta, edición y seguimiento

- [ ] Adaptar el listado, la búsqueda, los filtros y el detalle al repositorio compartido.
- [ ] Reutilizar el formulario para editar los datos de un ticket. Añadir confirmación antes de eliminar y mostrar el resultado de ambas operaciones.
- [ ] Mostrar conteos por estado en el panel como mejora propia, calculados a partir de los registros accesibles para el usuario.
- [ ] Probar alta → búsqueda → detalle → edición → cambio de estado → eliminación. Capturar evidencias reales con datos de prueba.
- [ ] Abrir su PR y preparar la explicación del CRUD y de la mejora en la demostración.

## Deyla · Acceso, perfil y documentación

- [ ] Conectar las pantallas de registro e inicio de sesión y la acción de cerrar sesión al servicio Firebase Authentication que configure Anyelo.
- [ ] Adaptar el perfil a la cuenta activa y revisar el recorrido de bienvenida. Mostrar mensajes claros para campos inválidos, fallos de acceso y operaciones en curso.
- [ ] Probar registro, inicio y cierre de sesión en Android y preparar capturas de acceso y perfil.
- [ ] Actualizar el README y preparar el documento breve con identificación, problema, objetivo, usuarios, funciones, tecnologías, arquitectura, instalación y evidencias. Si el alcance final sigue siendo solo texto, justificar por qué Storage no aplica.
- [ ] Abrir su PR y preparar su parte de la demostración de acceso y perfil.

## Cierre del equipo

- [ ] Revisar usos en pantalla estrecha, estados de carga, lista vacía y errores de conexión. Registrar los resultados obtenidos y los pendientes.
- [ ] Verificar que la entrega contenga APK instalable, código fuente completo y documento breve con capturas.
- [ ] Ensayar la demo en vivo. Cada integrante explica su contribución y demuestra su flujo con una cuenta y datos de prueba.
- [ ] Revisar los máximos de la rúbrica con evidencia: funcionalidad 30, autenticación y persistencia 20, interfaz 15, arquitectura 10, validaciones 10, mejora 5, APK/código/documentación 5 y presentación 5. Registrar una estimación razonada solo cuando existan pruebas; la rúbrica no fija puntos exactos para cada nivel.

Anyelo publica primero la configuración y el contrato de datos. Vielka y Deyla trabajan en ramas propias y abren PR hacia `main`. Cada integrante registra su contribución y el apoyo que haya usado en `AI_LOG.md`.
