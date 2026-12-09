// Cuentas y catálogo de prueba para el proyecto local de emuladores.
const proyecto = 'demo-koline';
const apiAuth = `http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/projects/${proyecto}`;
const firestore = `http://127.0.0.1:8080/v1/projects/${proyecto}/databases/(default)/documents`;
const contrasena = 'KoLineDemo2026!';

async function enviar(url, datos) {
  const respuesta = await fetch(url, {
    method: 'POST',
    headers: {
      authorization: 'Bearer owner',
      'content-type': 'application/json',
    },
    body: JSON.stringify(datos),
    signal: AbortSignal.timeout(10000),
  });
  return { respuesta, datos: await respuesta.json() };
}

async function crearDocumento(coleccion, id, campos) {
  const url = `${firestore}/${coleccion}?documentId=${encodeURIComponent(id)}`;
  const { respuesta, datos } = await enviar(url, { fields: campos });
  if (respuesta.status !== 409 && !respuesta.ok) {
    throw new Error(datos.error?.message ?? `No se pudo crear ${coleccion}/${id}.`);
  }
}

async function prepararCuenta({ uid, correo, nombre, rol }) {
  const { respuesta, datos } = await enviar(`${apiAuth}/accounts`, {
    localId: uid,
    email: correo,
    password: contrasena,
    displayName: nombre,
    emailVerified: true,
  });
  if (!respuesta.ok) {
    if (!['EMAIL_EXISTS', 'DUPLICATE_LOCAL_ID'].includes(datos.error?.message)) {
      throw new Error(datos.error?.message ?? `No se pudo crear ${correo}.`);
    }
    const consulta = await enviar(`${apiAuth}/accounts:lookup`, { localId: [uid] });
    if (!consulta.respuesta.ok || consulta.datos.users?.[0]?.email !== correo) {
      throw new Error(`La cuenta demo ${correo} ya tiene otro UID.`);
    }
  }

  const fecha = new Date().toISOString();
  await crearDocumento('usuarios', uid, {
    nombre: { stringValue: nombre },
    correo: { stringValue: correo },
    correoContacto: { stringValue: correo },
    rol: { stringValue: rol },
    creadoEn: { timestampValue: fecha },
    actualizadoEn: { timestampValue: fecha },
  });
}

try {
  await prepararCuenta({
    uid: 'admin-demo', correo: 'admin@koline.example',
    nombre: 'Administrador demo', rol: 'admin',
  });
  await prepararCuenta({
    uid: 'tecnico-demo', correo: 'tecnico@koline.example',
    nombre: 'Técnico demo', rol: 'tecnico',
  });
  await crearDocumento('paquetes_internet', 'internet-demo', {
    nombre: { stringValue: 'Internet demo' },
    descripcion: { stringValue: 'Paquete ficticio para pruebas locales.' },
    bajadaMbps: { integerValue: '50' },
    subidaMbps: { integerValue: '20' },
    precioMensualCentavos: { integerValue: '29900' },
    costoInstalacionCentavos: { integerValue: '0' },
    activo: { booleanValue: true },
  });
  console.log('Cuentas locales: admin@koline.example y tecnico@koline.example');
  console.log(`Contraseña de ambas cuentas demo: ${contrasena}`);
  console.log('Paquete activo de prueba: Internet demo.');
} catch (error) {
  console.error('No se pudo preparar la demo. Inicia los emuladores de demo-koline.');
  console.error(error.message);
  process.exitCode = 1;
}
