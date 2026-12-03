# Checklist del proyecto final · KoLineTelecom

Base de revisión: `main` en `a34149d`. Entrega en Classroom el 10 de diciembre de 2026 a las 17:00 (hora de México). [Consigna y rúbrica](https://classroom.google.com/c/ODc1ODg5NDUzNjI0/a/OTAxNjI1MTAzMTE0/details).

## Anyelo · Tareas de mayor complejidad

- [ ] Configurar Firebase para Android y para el entorno web de desarrollo. Habilitar Authentication por correo y contraseña y Firestore.
- [ ] Implementar registro, inicio y cierre de sesión. Conectar el perfil a la cuenta activa y coordinar los cambios de navegación de acceso.
- [ ] Definir el esquema de tickets y las reglas de acceso por UID. Probar con dos cuentas que se respeten los permisos.
- [ ] Implementar el repositorio de Firestore y conectarlo a Provider. Exponer operaciones de alta, consulta, edición, cambio de estado y eliminación para que Vielka conecte sus pantallas.
- [ ] Verificar persistencia al cerrar y reabrir la app y aislamiento de datos al cambiar de cuenta.
- [ ] Integrar los PR, actualizar las instrucciones técnicas del README, ejecutar el análisis, generar el APK e instalarlo en Android. Registrar dispositivo, versión y resultado.

## Vielka · Tareas de complejidad intermedia

- [ ] Ajustar listado, búsqueda, filtros y detalle para que utilicen las operaciones que expone Provider.
- [ ] Reutilizar el formulario para editar un ticket y añadir un diálogo de confirmación antes de eliminarlo. Mostrar el resultado de ambas operaciones.
- [ ] Mostrar conteos por estado en el panel a partir de los tickets disponibles para la cuenta activa.
- [ ] Probar el recorrido de tickets, registrar resultados y abrir su PR. Demostrar la edición, la eliminación y los conteos.

## Deyla · Tareas sencillas

### Avance para el 3 de diciembre

- [ ] En su rama `feature/deyla-avance-bienvenida`, ajustar únicamente `lib/features/perfil/onboarding_screen.dart`. Mostrar tres pasos concretos: completar el perfil, registrar un reporte y consultar su estado. Cambiar el texto del botón a «Continuar al perfil» y conservar `onPressed: onContinuar`.
- [ ] Partir de `origin/feature/proyecto-final-base`, ejecutar `flutter analyze` y probar en Edge que se vean los tres pasos y que el botón abra el perfil. Guardar una captura real y subir su commit a la rama. Mantener la rama separada de `main` para la demostración.

### Resto de la entrega

- [ ] Revisar bienvenida y perfil. Ajustar etiquetas, mensajes de campos vacíos y espacios en pantallas pequeñas.
- [ ] Seguir la guía de pruebas de registro, inicio y cierre de sesión cuando Anyelo entregue la versión integrada. Anotar qué pasó y tomar capturas con datos de prueba.
- [ ] Organizar y numerar las capturas. Redactar la identificación del proyecto, el objetivo, los usuarios y el recorrido básico en el documento breve. Anyelo aporta la arquitectura y las instrucciones técnicas.
- [ ] Abrir su PR con los ajustes de interfaz y explicar en la demo el recorrido de bienvenida y perfil.

## Cierre del equipo

- [ ] Revisar usos en pantalla estrecha, estados de carga, lista vacía y errores de conexión. Registrar los resultados obtenidos y los pendientes.
- [ ] Verificar que la entrega contenga APK instalable, código fuente completo y documento breve con capturas.
- [ ] Ensayar la demo en vivo. Cada integrante explica su contribución y demuestra su flujo con una cuenta y datos de prueba.
- [ ] Revisar los máximos de la rúbrica con evidencia: funcionalidad 30, autenticación y persistencia 20, interfaz 15, arquitectura 10, validaciones 10, mejora 5, APK/código/documentación 5 y presentación 5. Registrar una estimación razonada solo cuando existan pruebas; la rúbrica no fija puntos exactos para cada nivel.

Anyelo publica primero la configuración de Firebase y las firmas de Provider. En paralelo, Vielka puede preparar los controles de edición y eliminación, y Deyla puede ajustar bienvenida y perfil y preparar la plantilla de evidencias. Cada integrante trabaja en su rama y abre un PR hacia `main`. Cada integrante registra su contribución y el apoyo que haya usado en `AI_LOG.md`.
