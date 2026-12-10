# Validación del backend de tickets

Pruebas ejecutadas el 9 de diciembre de 2026 (hora de México) sobre el commit `eb078eb` de `feature/anyelo-base-tickets`, con datos ficticios y sin tocar la base compartida.

## Resultados

| Prueba | Resultado |
| --- | --- |
| Suite completa de Flutter | 6 de 6 pruebas aprobadas. Incluye edición, validación de campos, eliminación y actualización de la lista de Provider. También pasaron las pruebas existentes de acceso, catálogo y navegación. |
| Edición desde Firestore | El administrador pudo guardar el asunto, la descripción y la categoría. Se verificó que el estado, el autor y el paquete conservaron su valor. También se pudo editar un ticket anterior sin vínculo a un servicio. |
| Eliminación desde Firestore | El administrador borró el documento de prueba. Se confirmó que una repetición del borrado mantiene el documento ausente. |
| Permisos | El emulador rechazó la edición y el borrado para el técnico asignado, otro técnico, el cliente, el empleado y una petición sin sesión. El técnico asignado conservó la capacidad de registrar y cambiar el estado del ticket. |
| Validaciones y campos protegidos | Firestore rechazó un asunto vacío, una descripción de más de 2000 caracteres, una categoría desconocida y cambios en el cliente, el paquete o la fecha de creación. |

En el emulador se aprobaron 25 comprobaciones de permisos: 9 operaciones permitidas y 16 rechazos esperados. Las lecturas también verificaron los valores guardados. Los mensajes `PERMISSION_DENIED` de esas pruebas corresponden a rechazos esperados.

Se usó Flutter 3.50.2 con Dart 3.14.2 en Linux, Firebase CLI 15.38.1 y el emulador de Firestore. El primer intento de Flutter se detuvo resolviendo dependencias del SDK. Con las dependencias disponibles, la suite terminó con código 0.

## Cómo repetir las pruebas

Desde la raíz del repositorio:

```powershell
flutter pub get
flutter test
```

Para las reglas, usa Node 24.12 o superior, npm, Java 21 y Firebase CLI. Los paquetes de prueba se instalan en una carpeta temporal. Ejecuta el comando de Firebase desde la raíz para que el script lea el `firestore.rules` de la rama.

```powershell
$pruebaTickets = Join-Path ([System.IO.Path]::GetTempPath()) "koline-tickets-$([guid]::NewGuid())"
New-Item -ItemType Directory -Path $pruebaTickets | Out-Null
npm install --prefix $pruebaTickets --no-save --no-package-lock @firebase/rules-unit-testing@6.0.0 firebase@13.4.0
$scriptTickets = Join-Path $pruebaTickets 'probar_reglas_tickets.mjs'
Copy-Item .\tool\probar_reglas_tickets.mjs $scriptTickets
firebase emulators:exec --only firestore --project demo-koline-backend-tickets "node `"$scriptTickets`""
```

## Alcance

La suite de Flutter usa el repositorio local para comprobar Provider y el emulador prueba las reglas con el SDK de Firestore. La prueba manual con los botones **Editar** y **Eliminar** queda para cuando Vielka conecte la interfaz. La publicación de reglas en Firebase se realiza por separado.
